import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/api_result.dart';
import '../../domain/entities/address.dart';
import '../../domain/entities/delivery_area.dart';
import '../../domain/usecases/new_address_id.dart';
import '../../domain/usecases/watch_addresses.dart';
import '../../domain/usecases/watch_delivery_areas.dart';
import '../../domain/utils/address_rules.dart';

part 'address_form_event.dart';
part 'address_form_state.dart';

/// The form of a new or edited address, with the live areas and addresses.
class AddressFormBloc extends Bloc<AddressFormEvent, AddressFormState> {
  AddressFormBloc(
    this._newAddressId,
    this._watchDeliveryAreas,
    this._watchAddresses,
  ) : super(const AddressFormState()) {
    // The first one listens until the bloc closes.
    on<AddressFormStarted>(_onStarted, transformer: droppable());
    on<AddressAreaPicked>(_onAreaPicked);
    on<AddressDescriptionChanged>(_onDescriptionChanged);
    on<AddressLabelChosen>(_onLabelChosen);
    on<AddressOtherNameChanged>(_onOtherNameChanged);
  }

  final NewAddressId _newAddressId;
  final WatchDeliveryAreas _watchDeliveryAreas;
  final WatchAddresses _watchAddresses;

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
          ApiSuccess(:final data) => state.copyWith(areas: data),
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

  void _onAreaPicked(AddressAreaPicked event, Emitter<AddressFormState> emit) {
    final AddressErrors(:description, :name) = state.errors;
    emit(
      state.copyWith(
        areaId: event.areaId,
        errors: (area: null, description: description, name: name),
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
    final Address(:id, :areaId, :description, :label) = address;
    final (choice, otherName) = switch (label) {
      HomeLabel() => (AddressLabelChoice.home, ''),
      WorkLabel() => (AddressLabelChoice.work, ''),
      OtherLabel(:final name) => (AddressLabelChoice.other, name),
    };
    return AddressFormState(
      addressId: id,
      isEdit: true,
      opened: (areaId: areaId, description: description, label: label),
      areaId: areaId,
      description: description,
      labelChoice: choice,
      otherName: otherName,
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
    final AddressFormValues(:areaId, :description) = chosen.opened;
    return chosen.copyWith(
      opened: (areaId: areaId, description: description, label: chosen.label),
    );
  }

  AddressErrors get _errorsWithoutName => (
    area: state.errors.area,
    description: state.errors.description,
    name: null,
  );
}
