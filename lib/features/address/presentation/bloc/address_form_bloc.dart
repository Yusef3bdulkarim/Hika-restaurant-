import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/api_result.dart';
import '../../domain/entities/address.dart';
import '../../domain/entities/delivery_area.dart';
import '../../domain/entities/geo_location.dart';
import '../../domain/entities/location_reading.dart';
import '../../domain/usecases/new_address_id.dart';
import '../../domain/usecases/open_location_settings.dart';
import '../../domain/usecases/read_location.dart';
import '../../domain/usecases/watch_addresses.dart';
import '../../domain/usecases/watch_delivery_areas.dart';
import '../../domain/utils/address_rules.dart';
import '../../domain/utils/area_distance.dart' as area_distance;

part 'address_form_event.dart';
part 'address_form_state.dart';

/// The form of a new or edited address, with the live areas and addresses and
/// the phone's location.
class AddressFormBloc extends Bloc<AddressFormEvent, AddressFormState> {
  AddressFormBloc(
    this._newAddressId,
    this._watchDeliveryAreas,
    this._watchAddresses,
    this._readLocation,
    this._openLocationSettings,
  ) : super(const AddressFormState()) {
    // The first one listens until the bloc closes.
    on<AddressFormStarted>(_onStarted, transformer: droppable());
    on<AddressLocationRequested>(
      _onLocationRequested,
      transformer: droppable(),
    );
    on<AddressLocationRemoved>(_onLocationRemoved);
    on<AddressSettingsTapped>(_onSettingsTapped, transformer: droppable());
    on<AddressAreaPicked>(_onAreaPicked);
    on<AddressDescriptionChanged>(_onDescriptionChanged);
    on<AddressLabelChosen>(_onLabelChosen);
    on<AddressOtherNameChanged>(_onOtherNameChanged);
  }

  final NewAddressId _newAddressId;
  final WatchDeliveryAreas _watchDeliveryAreas;
  final WatchAddresses _watchAddresses;
  final ReadLocation _readLocation;
  final OpenLocationSettings _openLocationSettings;

  Future<void> _onStarted(
    AddressFormStarted event,
    Emitter<AddressFormState> emit,
  ) async {
    final AddressFormStarted(:uid, :address) = event;
    emit(
      address == null
          ? AddressFormState(addressId: _newAddressId(uid))
          : _fromAddress(address),
    );
    // A failed list changes nothing: the form works without it.
    await Future.wait([
      emit.forEach<ApiResult<List<DeliveryArea>>>(
        _watchDeliveryAreas(),
        onData: (result) => switch (result) {
          ApiSuccess(:final data) => _withAreas(data),
          ApiFailure() => state,
        },
      ),
      emit.forEach<ApiResult<AddressList>>(
        _watchAddresses(uid),
        onData: (result) => switch (result) {
          ApiSuccess(:final data) => _withAddresses(data.addresses),
          ApiFailure() => state,
        },
      ),
    ]);
  }

  Future<void> _onLocationRequested(
    AddressLocationRequested event,
    Emitter<AddressFormState> emit,
  ) async {
    final isResume = event is AddressResumed;
    if (isResume && _settingsPage == null) return;
    final wasDenied = state.note == LocationNote.denied;
    emit(state.copyWith(isLocating: true, clearNote: true));
    // «إزالة» ends the wait too, so the next tap is not dropped.
    final result = await Future.any([
      _readLocation((ask: !isResume)),
      stream
          .firstWhere((state) => !state.isLocating, orElse: () => state)
          .then((_) => null),
    ]);
    if (result == null || !state.isLocating) return;
    final answered = state.copyWith(isLocating: false);
    emit(switch (result) {
      ApiSuccess(data: LocationFound(:final location)) => _withLocation(
        answered,
        location,
      ),
      ApiSuccess(data: LocationApproximate()) => answered.copyWith(
        note: LocationNote.approximate,
      ),
      ApiSuccess(data: LocationServiceOff()) => answered.copyWith(
        note: LocationNote.serviceOff,
      ),
      ApiSuccess(data: LocationDeniedForever()) => answered.copyWith(
        note: LocationNote.denied,
      ),
      // Without the alert Android never says «for good»: the note that was
      // here stays (M13).
      ApiSuccess(data: LocationDenied()) when isResume && wasDenied =>
        answered.copyWith(note: LocationNote.denied),
      ApiSuccess(data: LocationDenied()) => answered,
      ApiFailure() => answered.copyWith(note: LocationNote.failed),
    });
  }

  /// The area stays, as if the customer chose it (M16).
  void _onLocationRemoved(
    AddressLocationRemoved event,
    Emitter<AddressFormState> emit,
  ) {
    emit(
      state.copyWith(
        clearLocation: true,
        isLocating: false,
        isAreaFilled: false,
      ),
    );
  }

  Future<void> _onSettingsTapped(
    AddressSettingsTapped event,
    Emitter<AddressFormState> emit,
  ) async {
    final page = _settingsPage;
    if (page == null) return;
    final result = await _openLocationSettings(page);
    if (result is ApiSuccess) return;
    final seq = (state.outcome?.seq ?? 0) + 1;
    emit(
      state.copyWith(
        outcome: (kind: AddressFormOutcome.settingsFailed, seq: seq),
      ),
    );
  }

  void _onAreaPicked(AddressAreaPicked event, Emitter<AddressFormState> emit) {
    emit(
      state.copyWith(
        areaId: event.areaId,
        isAreaFilled: false,
        errors: _errorsWithoutArea,
      ),
    );
  }

  void _onDescriptionChanged(
    AddressDescriptionChanged event,
    Emitter<AddressFormState> emit,
  ) {
    final AddressErrors(:area, :name) = state.errors;
    emit(
      state.copyWith(
        description: event.text,
        errors: (area: area, description: null, name: name),
      ),
    );
  }

  void _onLabelChosen(
    AddressLabelChosen event,
    Emitter<AddressFormState> emit,
  ) {
    emit(state.copyWith(labelChoice: event.choice, errors: _errorsWithoutName));
  }

  void _onOtherNameChanged(
    AddressOtherNameChanged event,
    Emitter<AddressFormState> emit,
  ) {
    emit(state.copyWith(otherName: event.text, errors: _errorsWithoutName));
  }

  AddressFormState _fromAddress(Address address) {
    final Address(:id, :location, :areaId, :description, :label) = address;
    final (choice, otherName) = switch (label) {
      HomeLabel() => (AddressLabelChoice.home, ''),
      WorkLabel() => (AddressLabelChoice.work, ''),
      OtherLabel(:final name) => (AddressLabelChoice.other, name),
    };
    return AddressFormState(
      addressId: id,
      isEdit: true,
      opened: (
        location: location,
        areaId: areaId,
        description: description,
        label: label,
      ),
      location: location,
      areaId: areaId,
      description: description,
      labelChoice: choice,
      otherName: otherName,
    );
  }

  /// Where the note is fixed, null when there is nothing to fix there.
  LocationSettingsPage? get _settingsPage => switch (state.note) {
    LocationNote.denied || LocationNote.approximate => LocationSettingsPage.app,
    LocationNote.serviceOff => LocationSettingsPage.service,
    LocationNote.failed || null => null,
  };

  /// Areas that come after the location still fill the empty field.
  AddressFormState _withAreas(List<DeliveryArea> areas) {
    final next = state.copyWith(areas: areas);
    final location = next.location;
    if (location == null || next.areaId != null) return next;
    return _withNearestArea(next, location, areas);
  }

  /// An area the customer chose never moves, unless the restaurant removed it:
  /// the field is empty then (M15).
  AddressFormState _withLocation(AddressFormState from, GeoLocation location) {
    final next = from.copyWith(location: location);
    final areas = next.areas;
    if (areas == null || (next.area != null && !next.isAreaFilled)) return next;
    return _withNearestArea(next, location, areas);
  }

  /// The field is empty when no area is near enough.
  AddressFormState _withNearestArea(
    AddressFormState from,
    GeoLocation location,
    List<DeliveryArea> areas,
  ) {
    final areaId = area_distance.nearestArea(location, areas)?.id;
    return from.copyWith(
      areaId: areaId,
      clearArea: areaId == null,
      isAreaFilled: areaId != null,
      errors: areaId == from.areaId ? null : _errorsWithoutArea,
    );
  }

  /// When only «آخر» is left to choose, it is chosen here (M2). The customer
  /// did nothing, so that is not a change of the form.
  AddressFormState _withAddresses(List<Address> addresses) {
    final next = state.copyWith(addresses: addresses);
    if (next.labelChoice != null || next.offeredLabels.length > 1) return next;
    final chosen = next.copyWith(
      labelChoice: AddressLabelChoice.other,
      errors: _errorsWithoutName,
    );
    final AddressFormValues(:location, :areaId, :description) = chosen.opened;
    return chosen.copyWith(
      opened: (
        location: location,
        areaId: areaId,
        description: description,
        label: chosen.label,
      ),
    );
  }

  AddressErrors get _errorsWithoutArea => (
    area: null,
    description: state.errors.description,
    name: state.errors.name,
  );

  AddressErrors get _errorsWithoutName => (
    area: state.errors.area,
    description: state.errors.description,
    name: null,
  );
}
