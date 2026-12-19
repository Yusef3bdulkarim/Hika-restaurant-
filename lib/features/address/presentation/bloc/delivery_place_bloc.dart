import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/api_result.dart';
import '../../domain/entities/address.dart';
import '../../domain/entities/delivery_area.dart';
import '../../domain/entities/delivery_place.dart';
import '../../domain/usecases/load_delivery_place.dart';
import '../../domain/usecases/save_delivery_place.dart';
import '../../domain/usecases/watch_addresses.dart';
import '../../domain/usecases/watch_delivery_areas.dart';

part 'delivery_place_event.dart';
part 'delivery_place_state.dart';

/// The global delivery place of the signed-in account, with its live area and
/// address. Every event runs in order, so a choice waits for the stored place
/// to load, and a live list waits for a running save.
class DeliveryPlaceBloc extends Bloc<DeliveryPlaceEvent, DeliveryPlaceState> {
  DeliveryPlaceBloc(
    this._loadDeliveryPlace,
    this._saveDeliveryPlace,
    this._watchDeliveryAreas,
    this._watchAddresses,
  ) : super(const DeliveryPlaceState()) {
    on<DeliveryPlaceEvent>(_onEvent, transformer: sequential());
  }

  final LoadDeliveryPlace _loadDeliveryPlace;
  final SaveDeliveryPlace _saveDeliveryPlace;
  final WatchDeliveryAreas _watchDeliveryAreas;
  final WatchAddresses _watchAddresses;

  StreamSubscription<ApiResult<List<DeliveryArea>>>? _areasSubscription;
  StreamSubscription<ApiResult<AddressList>>? _addressesSubscription;

  /// Grows with every account change. A live list that was already waiting in
  /// the queue then carries an older number, and is left out.
  int _session = 0;

  int _seq = 0;

  /// The latest live areas, null while they are not here or could not be read.
  List<DeliveryArea>? _areas;

  /// The latest live addresses. A failed read keeps the last ones.
  List<Address> _addresses = const [];

  /// Whether a list had the current address at least once. Before that, it was
  /// just saved and the list is behind, so its absence does not mean deleted.
  bool _isAddressSeen = false;

  bool _isClosing = false;

  Future<void> _onEvent(
    DeliveryPlaceEvent event,
    Emitter<DeliveryPlaceState> emit,
  ) async {
    switch (event) {
      case DeliveryPlaceUserChanged(:final uid):
        await _changeUser(uid, emit);
      case DeliveryPlaceChosen(:final place):
        await _choose(place, emit);
      case _AreasReceived(:final session, :final result):
        if (session == _session) _updateAreas(result, emit);
      case _AddressesReceived(:final session, :final result):
        if (session == _session) await _updateAddresses(result, emit);
    }
  }

  Future<void> _changeUser(
    String? uid,
    Emitter<DeliveryPlaceState> emit,
  ) async {
    if (uid == state.uid) return;
    _session++;
    unawaited(_stopListening());
    _areas = null;
    _addresses = const [];
    // The old place goes at once, also while the new one is being read.
    emit(DeliveryPlaceState(uid: uid));
    if (uid == null) return;
    final place = switch (await _loadDeliveryPlace(uid)) {
      ApiSuccess(:final data) => data,
      // Never saved over the unread one: only a new choice replaces it.
      ApiFailure() => const NoPlace(),
    };
    // Nothing would cancel listeners that start now.
    if (_isClosing) return;
    // A stored address was in a list before, or was saved in an earlier run.
    _isAddressSeen = true;
    emit(_stateFor(place));
    _listen(uid);
  }

  void _listen(String uid) {
    final session = _session;
    _areasSubscription = _watchDeliveryAreas().listen(
      (result) => add(_AreasReceived(session, result)),
    );
    _addressesSubscription = _watchAddresses(uid)
        .listen((result) => add(_AddressesReceived(session, result)));
  }

  /// [place] is applied as given, even when the latest list has the address in
  /// another area: after an edit the list can be behind.
  Future<void> _choose(
    DeliveryPlace place,
    Emitter<DeliveryPlaceState> emit,
  ) async {
    final uid = state.uid;
    if (uid == null) return;
    final result = await _saveDeliveryPlace((uid: uid, place: place));
    _isAddressSeen = _addressOf(place) != null;
    emit(
      _stateFor(
        place,
        notice: switch (result) {
          ApiSuccess() => null,
          ApiFailure() => DeliveryPlaceSaveFailedNotice(++_seq),
        },
      ),
    );
  }

  void _updateAreas(
    ApiResult<List<DeliveryArea>> result,
    Emitter<DeliveryPlaceState> emit,
  ) {
    _areas = switch (result) {
      ApiSuccess(:final data) => data,
      ApiFailure() => null,
    };
    emit(_stateFor(state.place));
  }

  Future<void> _updateAddresses(
    ApiResult<AddressList> result,
    Emitter<DeliveryPlaceState> emit,
  ) async {
    final uid = state.uid;
    // A failed read says nothing about the current address.
    if (uid == null || result is! ApiSuccess<AddressList>) return;
    final AddressList(:addresses, :isFromServer) = result.data;
    _addresses = addresses;
    final place = _followAddress(state.place, isFromServer: isFromServer);
    if (place != state.place) {
      // No notice when this fails: the lists give the same change again at the
      // next start.
      await _saveDeliveryPlace((uid: uid, place: place));
    }
    emit(_stateFor(place));
  }

  /// [place] after a new address list: in the area its address has now, or no
  /// place when the address was deleted. Only the server's list can tell that.
  DeliveryPlace _followAddress(
    DeliveryPlace place, {
    required bool isFromServer,
  }) {
    if (place is! AddressPlace) return place;
    final address = _addressOf(place);
    if (address == null) {
      return isFromServer && _isAddressSeen ? const NoPlace() : place;
    }
    _isAddressSeen = true;
    return AddressPlace(addressId: address.id, areaId: address.areaId);
  }

  DeliveryPlaceState _stateFor(
    DeliveryPlace place, {
    DeliveryPlaceNotice? notice,
  }) => DeliveryPlaceState(
    uid: state.uid,
    isReady: true,
    place: place,
    address: _addressOf(place),
    area: _areaOf(place),
    notice: notice,
  );

  Address? _addressOf(DeliveryPlace place) => switch (place) {
    AddressPlace(:final addressId) =>
      _addresses.where((address) => address.id == addressId).firstOrNull,
    AreaPlace() || NoPlace() => null,
  };

  PlaceArea _areaOf(DeliveryPlace place) {
    final areaId = place.areaId;
    if (areaId == null) return const NoArea();
    final areas = _areas;
    if (areas == null) return const AreaPending();
    final area = areas.where((area) => area.id == areaId).firstOrNull;
    return area == null ? const AreaMissing() : AreaFound(area);
  }

  Future<void> _stopListening() async {
    await Future.wait([
      ?_areasSubscription?.cancel(),
      ?_addressesSubscription?.cancel(),
    ]);
  }

  @override
  Future<void> close() async {
    _isClosing = true;
    await _stopListening();
    return super.close();
  }
}
