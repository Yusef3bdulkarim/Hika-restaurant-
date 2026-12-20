import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/view_status.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/entities/address.dart';
import '../../domain/entities/delivery_area.dart';
import '../../domain/usecases/start_areas_sync.dart';
import '../../domain/usecases/watch_addresses.dart';
import '../../domain/usecases/watch_delivery_areas.dart';
import 'delivery_place_bloc.dart';

part 'addresses_event.dart';
part 'addresses_state.dart';

/// The saved addresses of the signed-in account, each with its live area.
class AddressesBloc extends Bloc<AddressesEvent, AddressesState> {
  AddressesBloc(
    this._watchAddresses,
    this._watchDeliveryAreas,
    this._startAreasSync,
  ) : super(const AddressesState()) {
    on<AddressesUserChanged>(_onUserChanged);
    on<AddressesRetried>(_onRetried);
    on<_AddressesReceived>(_onAddressesReceived);
    on<_AreasReceived>(_onAreasReceived);
  }

  final WatchAddresses _watchAddresses;
  final WatchDeliveryAreas _watchDeliveryAreas;
  final StartAreasSync _startAreasSync;

  StreamSubscription<ApiResult<AddressList>>? _addressesSubscription;
  StreamSubscription<ApiResult<List<DeliveryArea>>>? _areasSubscription;

  /// Grows every time the lists start again. A live list that was already
  /// waiting in the queue then carries an older number, and is left out.
  int _session = 0;

  /// The latest live addresses, null while there are none to show. A failed
  /// read keeps the last ones.
  List<Address>? _addresses;

  /// The latest live areas, null while they are not here or could not be read.
  List<DeliveryArea>? _areas;

  bool _isClosing = false;

  void _onUserChanged(
    AddressesUserChanged event,
    Emitter<AddressesState> emit,
  ) {
    final uid = event.uid;
    if (uid != null && uid == state.uid) return;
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

  void _onAddressesReceived(
    _AddressesReceived event,
    Emitter<AddressesState> emit,
  ) {
    if (event.session != _session) return;
    switch (event.result) {
      case ApiSuccess(:final data):
        _addresses = data.addresses;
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

  AddressesState _stateFor(List<Address> addresses) => AddressesState(
    uid: state.uid,
    status: addresses.isEmpty ? ViewStatus.empty : ViewStatus.success,
    addresses: [
      for (final address in addresses)
        SavedAddress(address: address, area: _areaOf(address)),
    ],
  );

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
