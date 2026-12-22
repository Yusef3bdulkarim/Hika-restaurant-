import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/entities/address.dart';
import '../../domain/entities/delivery_area.dart';
import '../../domain/entities/geo_location.dart';
import '../../domain/entities/location_reading.dart';
import '../../domain/usecases/new_address_id.dart';
import '../../domain/usecases/open_location_settings.dart';
import '../../domain/usecases/read_location.dart';
import '../../domain/usecases/save_address.dart';
import '../../domain/usecases/start_areas_sync.dart';
import '../../domain/usecases/watch_addresses.dart';
import '../../domain/usecases/watch_delivery_areas.dart';
import '../../domain/utils/address_rules.dart';
import '../../domain/utils/area_distance.dart' as area_distance;

part 'address_form_event.dart';
part 'address_form_state.dart';

/// The form of a new or edited address, with the live areas and addresses, the
/// phone's location and the save.
class AddressFormBloc extends Bloc<AddressFormEvent, AddressFormState> {
  AddressFormBloc(
    this._newAddressId,
    this._watchDeliveryAreas,
    this._watchAddresses,
    this._readLocation,
    this._openLocationSettings,
    this._saveAddress,
    this._startAreasSync,
  ) : super(const AddressFormState()) {
    // The first one listens until the bloc closes.
    on<AddressFormStarted>(_onStarted, transformer: droppable());
    on<AddressLocationRequested>(
      _unlessSaving(_onLocationRequested),
      transformer: droppable(),
    );
    on<AddressLocationRemoved>(_unlessSaving(_onLocationRemoved));
    on<AddressSettingsTapped>(
      _unlessSaving(_onSettingsTapped),
      transformer: droppable(),
    );
    on<AddressAreaPicked>(_unlessSaving(_onAreaPicked));
    on<AddressDescriptionChanged>(_unlessSaving(_onDescriptionChanged));
    on<AddressLabelChosen>(_unlessSaving(_onLabelChosen));
    on<AddressOtherNameChanged>(_unlessSaving(_onOtherNameChanged));
    on<AddressSaveTapped>(_onSaveTapped, transformer: droppable());
    on<AddressSaveCancelled>(_onSaveCancelled);
  }

  final NewAddressId _newAddressId;
  final WatchDeliveryAreas _watchDeliveryAreas;
  final WatchAddresses _watchAddresses;
  final ReadLocation _readLocation;
  final OpenLocationSettings _openLocationSettings;
  final SaveAddress _saveAddress;
  final StartAreasSync _startAreasSync;

  /// Why the areas are not here, null when nothing said it.
  Failure? _areasFailure;

  /// Whether the last read found the phone. The state cannot tell: a refusal
  /// has no note (M11), and the old location stays (M17).
  bool _isLocationFound = false;

  /// The form is locked while saving (M5). What started before goes on.
  EventHandler<E, AddressFormState> _unlessSaving<E extends AddressFormEvent>(
    EventHandler<E, AddressFormState> handler,
  ) =>
      (event, emit) => state.isSaving ? null : handler(event, emit);

  Future<void> _onStarted(
    AddressFormStarted event,
    Emitter<AddressFormState> emit,
  ) async {
    final AddressFormStarted(:uid, :address, :areaId) = event;
    emit(switch (address) {
      null => AddressFormState(
        addressId: _newAddressId(uid),
        opened: (location: null, areaId: areaId, description: '', label: null),
        areaId: areaId,
      ),
      _ => _fromAddress(address),
    });
    // A failed list changes nothing: only the save needs the areas.
    await Future.wait([
      emit.forEach<ApiResult<List<DeliveryArea>>>(
        _watchDeliveryAreas(),
        onData: (result) => switch (result) {
          ApiSuccess(:final data) => _withAreas(data),
          ApiFailure(:final failure) => _withAreasFailure(failure),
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
    _isLocationFound = switch (result) {
      ApiSuccess(data: LocationFound()) => true,
      _ => false,
    };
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
    emit(state.copyWith(outcome: _outcome(AddressFormOutcome.settingsFailed)));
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

  Future<void> _onSaveTapped(
    AddressSaveTapped event,
    Emitter<AddressFormState> emit,
  ) async {
    // The areas listener may have ended with an error: only starting it again
    // gives the next try its areas.
    if (state.areas == null) _startAreasSync();

    if (state.isLocating) {
      final errors = _check();
      final early = state._areaFollowsLocation ? _withoutArea(errors) : errors;
      if (early != _noErrors) {
        emit(_saveEnded(AddressFormOutcome.invalid, errors: early));
        return;
      }
      emit(state.copyWith(isSaving: true, errors: early));
      await stream.firstWhere(
        (state) => !state.isLocating || !state.isSaving,
        orElse: () => state,
      );
      // Closed or cancelled while waiting: nothing is sent.
      if (emit.isDone || !state.isSaving) return;
      if (!_isLocationFound) {
        emit(_saveEnded(AddressFormOutcome.notLocated));
        return;
      }
    }

    final errors = _check();
    if (errors != _noErrors) {
      emit(_saveEnded(AddressFormOutcome.invalid, errors: errors));
      return;
    }
    if (state.areas == null) {
      emit(_saveFailed(_areasFailure));
      return;
    }
    emit(state.copyWith(isSaving: true, errors: errors));
    final result = await _saveAddress((
      draft: AddressDraft(
        id: state.addressId,
        // The check above refuses a form without them.
        label: state.label!,
        areaId: state.areaId!,
        description: state.description,
        location: state.location,
      ),
      restoreCreatedAt: null,
    ));
    emit(switch (result) {
      ApiSuccess() => _saveEnded(AddressFormOutcome.saved),
      ApiFailure(:final failure) => _saveFailed(failure),
    });
  }

  /// Once the request is on its way the save goes on (M5).
  void _onSaveCancelled(
    AddressSaveCancelled event,
    Emitter<AddressFormState> emit,
  ) {
    if (state.isLocating) emit(state.copyWith(isSaving: false));
  }

  /// The mistakes of the form, without the ones that only the server can tell:
  /// a chosen area is not missing before the areas are here (M21), and an edit
  /// can stay in a closed area, also before the addresses are here (M8).
  AddressErrors _check() {
    final errors = checkAddress(
      areaId: state.areaId,
      description: state.description,
      label: state.label,
      addressId: state.addressId,
      addresses: state.addresses,
      areas: state.areas ?? const [],
    );
    final isForServer = switch (errors.area) {
      AreaError.missing => state.areas == null,
      AreaError.closed => state.isEdit && state.areaId == state.opened.areaId,
      AreaError.notChosen || null => false,
    };
    return isForServer ? _withoutArea(errors) : errors;
  }

  AddressFormState _saveEnded(
    AddressFormOutcome kind, {
    AddressErrors errors = _noErrors,
  }) =>
      state.copyWith(isSaving: false, errors: errors, outcome: _outcome(kind));

  AddressFormState _saveFailed(Failure? failure) => switch (failure) {
    NetworkFailure() => _saveEnded(AddressFormOutcome.offline),
    ValidationFailure(:final fieldErrors) => _saveRefused(fieldErrors),
    _ => _saveEnded(AddressFormOutcome.failed),
  };

  AddressFormState _saveRefused(Map<String, String> fieldErrors) {
    final AddressErrors errors = (
      area: switch (fieldErrors['area']) {
        'missing' => AreaError.missing,
        'closed' => AreaError.closed,
        _ => null,
      },
      description: fieldErrors['description'] == 'invalid'
          ? DescriptionError.short
          : null,
      name: switch (fieldErrors['name']) {
        'invalid' => NameError.empty,
        'taken' => NameError.taken,
        _ => null,
      },
    );
    if (errors != _noErrors) {
      return _saveEnded(AddressFormOutcome.invalid, errors: errors);
    }
    return _saveEnded(
      fieldErrors['addresses'] == 'limit'
          ? AddressFormOutcome.limit
          : AddressFormOutcome.failed,
    );
  }

  ({AddressFormOutcome kind, int seq}) _outcome(AddressFormOutcome kind) =>
      (kind: kind, seq: (state.outcome?.seq ?? 0) + 1);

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

  AddressFormState _withAreasFailure(Failure failure) {
    _areasFailure = failure;
    return state;
  }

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
    if (areas == null || !next._areaFollowsLocation) return next;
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

  AddressErrors get _errorsWithoutArea => _withoutArea(state.errors);

  AddressErrors _withoutArea(AddressErrors errors) =>
      (area: null, description: errors.description, name: errors.name);

  AddressErrors get _errorsWithoutName => (
    area: state.errors.area,
    description: state.errors.description,
    name: null,
  );
}
