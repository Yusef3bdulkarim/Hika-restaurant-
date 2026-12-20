part of 'address_form_bloc.dart';

sealed class AddressFormEvent extends Equatable {
  const AddressFormEvent();

  @override
  List<Object?> get props => [];
}

/// Opens the form of [uid] on [address], or on a new one when it is null, and
/// starts following the areas and the addresses. Once is enough: more change
/// nothing.
final class AddressFormStarted extends AddressFormEvent {
  const AddressFormStarted({required this.uid, this.address});

  final String uid;
  final Address? address;

  @override
  List<Object?> get props => [uid, address];
}

/// The customer picked an area from the list.
final class AddressAreaPicked extends AddressFormEvent {
  const AddressAreaPicked(this.areaId);

  final String areaId;

  @override
  List<Object?> get props => [areaId];
}

final class AddressDescriptionChanged extends AddressFormEvent {
  const AddressDescriptionChanged(this.text);

  /// As typed.
  final String text;

  @override
  List<Object?> get props => [text];
}

final class AddressLabelChosen extends AddressFormEvent {
  const AddressLabelChosen(this.choice);

  final AddressLabelChoice choice;

  @override
  List<Object?> get props => [choice];
}

/// The name typed under [AddressLabelChoice.other] changed.
final class AddressOtherNameChanged extends AddressFormEvent {
  const AddressOtherNameChanged(this.text);

  /// As typed.
  final String text;

  @override
  List<Object?> get props => [text];
}
