import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/view_status.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/entities/address.dart';
import '../../domain/entities/delivery_area.dart';
import '../../domain/usecases/delete_address.dart';
import '../../domain/usecases/save_address.dart';
import '../../domain/usecases/start_areas_sync.dart';
import '../../domain/usecases/watch_addresses.dart';
import '../../domain/usecases/watch_delivery_areas.dart';
import 'delivery_place_bloc.dart';

part 'addresses_event.dart';
part 'addresses_state.dart';

/// The saved addresses of the signed-in account, each with its live area.
///
/// An address leaves [AddressesState.addresses] as soon as its delete is asked
/// for. Events run concurrently, so a call to the server never holds back the
/// live lists, an account change, or the delete of another address.
class AddressesBloc extends Bloc<AddressesEvent, AddressesState> {
  AddressesBloc(
    this._watchAddresses,
    this._watchDeliveryAreas,
    this._startAreasSync,
    this._deleteAddress,
    this._saveAddress,
  ) : super(const AddressesState()) {
    on<AddressesUserChanged>(_onUserChanged);
    on<AddressesRetried>(_onRetried);
    on<AddressDeleteRequested>(_onDeleteRequested);
    on<AddressRestoreRequested>(_onRestoreRequested);
    on<_AddressesReceived>(_onAddressesReceived);
    on<_AreasReceived>(_onAreasReceived);
  }

  final WatchAddresses _watchAddresses;
  final WatchDeliveryAreas _watchDeliveryAreas;
  final StartAreasSync _startAreasSync;
  final DeleteAddress _deleteAddress;
  final SaveAddress _saveAddress;

  StreamSubscription<ApiResult<AddressList>>? _addressesSubscription;
  StreamSubscription<ApiResult<List<DeliveryArea>>>? _areasSubscription;

  /// Grows every time the lists start again. A live list that was already
  /// waiting in the queue then carries an older number, and is left out.
  int _session = 0;

  /// Grows with every account change, not with a retry. A call that ends under
  /// another number says nothing, also when its account came back meanwhile.
  int _account = 0;

  int _seq = 0;

  /// The latest live addresses, also the ones being deleted. Null while there
  /// are none to show. A failed read keeps the last ones.
  List<Address>? _addresses;

  /// The latest live areas, null while they are not here or could not be read.
  List<DeliveryArea>? _areas;

  /// The deletes of this account by address id: the running ones, the done ones
  /// the live list still has, and the failed ones, which can be asked again.
  final Map<String, _Deletion> _deletions = {};

  bool _isClosing = false;

  void _onUserChanged(
    AddressesUserChanged event,
    Emitter<AddressesState> emit,
  ) {
    final uid = event.uid;
    if (uid != null && uid == state.uid) return;
    _account++;
    _deletions.clear();
    _reset();
    if (uid == null) {
      emit(const AddressesState(status: ViewStatus.empty));
      return;
    }
    emit(AddressesState(uid: uid, status: ViewStatus.loading));
    _listen(uid);
  }

  // Shows the skeleton until the next result, so a retry that fails again
  // is still seen as a new attempt.
  void _onRetried(AddressesRetried event, Emitter<AddressesState> emit) {
    final uid = state.uid;
    if (uid == null) return;
    _reset();
    emit(AddressesState(uid: uid, status: ViewStatus.loading));
    _listen(uid);
    _startAreasSync();
  }

  Future<void> _onDeleteRequested(
    AddressDeleteRequested event,
    Emitter<AddressesState> emit,
  ) async {
    final uid = state.uid;
    final deletion = _startDeletion(event.id);
    if (uid == null || deletion == null) return;
    final account = _account;
    emit(_currentState());
    final result = await _deleteAddress(event.id);
    if (account != _account) return;
    switch (result) {
      case ApiFailure(:final failure) when !deletion.isDropped:
        deletion.step = _DeletionStep.failed;
        emit(
          _currentState(
            notice: AddressDeleteFailedNotice(
              ++_seq,
              id: event.id,
              wasCurrent: event.wasCurrent,
              isOffline: failure is NetworkFailure,
            ),
          ),
        );
      // Also a failure after the server's list dropped the address: only the
      // answer was lost.
      case ApiSuccess() || ApiFailure():
        deletion.step = _DeletionStep.done;
        _forgetDropped();
        emit(
          _currentState(
            notice: AddressDeletedNotice(
              ++_seq,
              DeletedAddress(
                uid: uid,
                address: deletion.address,
                wasCurrent: event.wasCurrent,
              ),
            ),
          ),
        );
    }
  }

  /// Null when the address is not in the list, or its delete is already
  /// running or done. A failed delete starts again also when the list dropped
  /// the address since: the server accepts it, and the customer gets an answer.
  _Deletion? _startDeletion(String id) {
    final shown = state.addresses
        .where((saved) => saved.address.id == id)
        .firstOrNull;
    if (shown != null) return _deletions[id] = _Deletion(shown.address);
    final last = _deletions[id];
    if (last == null || last.step != _DeletionStep.failed) return null;
    return last..step = _DeletionStep.running;
  }

  Future<void> _onRestoreRequested(
    AddressRestoreRequested event,
    Emitter<AddressesState> emit,
  ) async {
    final deleted = event.deleted;
    // The server would save it to the account that is signed in now.
    if (deleted.uid != state.uid) return;
    final address = deleted.address;
    final account = _account;
    final result = await _saveAddress((
      draft: AddressDraft(
        id: address.id,
        label: address.label,
        areaId: address.areaId,
        description: address.description,
        location: address.location,
      ),
      restoreCreatedAt: address.createdAt,
    ));
    if (account != _account) return;
    switch (result) {
      case ApiSuccess():
        // Not a new delete, which the customer can ask for before this answer.
        if (_deletions[address.id]?.step == _DeletionStep.done) {
          _deletions.remove(address.id);
        }
        emit(_currentState(notice: AddressRestoredNotice(++_seq, deleted)));
      case ApiFailure(:final failure):
        emit(
          _currentState(
            notice: AddressRestoreFailedNotice(
              ++_seq,
              deleted,
              reason: _restoreFailure(failure),
            ),
          ),
        );
    }
  }

  RestoreFailure _restoreFailure(Failure failure) => switch (failure) {
    NetworkFailure() => RestoreFailure.offline,
    ValidationFailure(fieldErrors: {'addresses': 'limit'}) =>
      RestoreFailure.limit,
    ValidationFailure(fieldErrors: {'name': 'taken'}) =>
      RestoreFailure.nameTaken,
    _ => RestoreFailure.other,
  };

  void _onAddressesReceived(
    _AddressesReceived event,
    Emitter<AddressesState> emit,
  ) {
    if (event.session != _session) return;
    switch (event.result) {
      case ApiSuccess(:final data):
        _addresses = data.addresses;
        if (data.isFromServer) _followDeletions(data.addresses);
        emit(_stateFor(data.addresses));
      case ApiFailure(:final failure):
        if (_addresses != null) return;
        emit(
          AddressesState(
            uid: state.uid,
            status: failure is NetworkFailure
                ? ViewStatus.offlineEmpty
                : ViewStatus.error,
          ),
        );
    }
  }

  void _onAreasReceived(_AreasReceived event, Emitter<AddressesState> emit) {
    if (event.session != _session) return;
    _areas = switch (event.result) {
      ApiSuccess(:final data) => data,
      ApiFailure() => null,
    };
    if (_addresses case final addresses?) emit(_stateFor(addresses));
  }

  /// Only the server's list can tell that an address is really gone.
  void _followDeletions(List<Address> addresses) {
    final ids = {for (final address in addresses) address.id};
    _deletions.forEach(
      (id, deletion) => deletion.isDropped = !ids.contains(id),
    );
    _forgetDropped();
  }

  /// A done delete has nothing left to hide once the list dropped its address.
  void _forgetDropped() => _deletions.removeWhere(
    (_, deletion) => deletion.step == _DeletionStep.done && deletion.isDropped,
  );

  /// The state as it is now, with [notice]. While there is no list, as after a
  /// retry, it keeps its status.
  AddressesState _currentState({AddressesNotice? notice}) =>
      switch (_addresses) {
        final addresses? => _stateFor(addresses, notice: notice),
        null => AddressesState(
          uid: state.uid,
          status: state.status,
          notice: notice,
        ),
      };

  /// The state with [addresses], without the ones being deleted.
  AddressesState _stateFor(List<Address> addresses, {AddressesNotice? notice}) {
    final shown = [
      for (final address in addresses)
        if (!_isHidden(address.id))
          SavedAddress(address: address, area: _areaOf(address)),
    ];
    return AddressesState(
      uid: state.uid,
      status: shown.isEmpty ? ViewStatus.empty : ViewStatus.success,
      addresses: shown,
      notice: notice,
    );
  }

  bool _isHidden(String id) => switch (_deletions[id]?.step) {
    _DeletionStep.running || _DeletionStep.done => true,
    _DeletionStep.failed || null => false,
  };

  PlaceArea _areaOf(Address address) {
    final areas = _areas;
    if (areas == null) return const AreaPending();
    final area = areas.where((area) => area.id == address.areaId).firstOrNull;
    return area == null ? const AreaMissing() : AreaFound(area);
  }

  void _reset() {
    _session++;
    unawaited(_stopListening());
    _addresses = null;
    _areas = null;
  }

  void _listen(String uid) {
    // Nothing would cancel listeners that start now.
    if (_isClosing) return;
    final session = _session;
    _addressesSubscription = _watchAddresses(uid)
        .listen((result) => add(_AddressesReceived(session, result)));
    _areasSubscription = _watchDeliveryAreas().listen(
      (result) => add(_AreasReceived(session, result)),
    );
  }

  Future<void> _stopListening() async {
    await Future.wait([
      ?_addressesSubscription?.cancel(),
      ?_areasSubscription?.cancel(),
    ]);
  }

  @override
  Future<void> close() async {
    _isClosing = true;
    await _stopListening();
    return super.close();
  }
}

enum _DeletionStep { running, done, failed }

/// The delete of one [address], as it was at the tap.
class _Deletion {
  _Deletion(this.address);

  final Address address;
  _DeletionStep step = _DeletionStep.running;

  /// Whether the server's latest list no longer has the address.
  bool isDropped = false;
}
