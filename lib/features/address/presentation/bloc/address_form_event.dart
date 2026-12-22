part of 'address_form_bloc.dart';

sealed class AddressFormEvent extends Equatable {
  const AddressFormEvent();

  @override
  List<Object?> get props => [];
}

/// Opens the form of [uid] on [address], or on a new one when it is null, and
/// starts following the areas and the addresses. Once is enough: more change
/// nothing.
///
/// A new one can start on [areaId], as if the customer chose it: the form is
/// not dirty, and the location never moves it (M15). An edit ignores it.
final class AddressFormStarted extends AddressFormEvent {
  const AddressFormStarted({required this.uid, this.address, this.areaId});

  final String uid;
  final Address? address;
  final String? areaId;

  @override
  List<Object?> get props => [uid, address, areaId];
}

/// The phone's location is wanted. One at a time: another one while the phone
/// is read is dropped, whichever of the two it is.
sealed class AddressLocationRequested extends AddressFormEvent {
  const AddressLocationRequested();
}

/// «أنا في هذا العنوان الآن», «تحديث» or a retry: the system alert can show.
final class AddressLocateTapped extends AddressLocationRequested {
  const AddressLocateTapped();
}

/// The app is in front again, maybe from the phone settings. Reads only when
/// the note is about something that can change there, with no permission alert.
final class AddressResumed extends AddressLocationRequested {
  const AddressResumed();
}

/// «إزالة». Also ends a reading: its answer is not used.
final class AddressLocationRemoved extends AddressFormEvent {
  const AddressLocationRemoved();
}

/// The button of the note: opens the settings page that the note is about.
final class AddressSettingsTapped extends AddressFormEvent {
  const AddressSettingsTapped();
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

/// «حفظ العنوان», «حفظ التعديل» or a retry. Dropped while one is running.
final class AddressSaveTapped extends AddressFormEvent {
  const AddressSaveTapped();
}

/// Back while saving. Ends a save that still waits for the location: nothing is
/// sent, and the reading goes on. A sent one is not stopped.
final class AddressSaveCancelled extends AddressFormEvent {
  const AddressSaveCancelled();
}
