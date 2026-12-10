part of 'phone_bloc.dart';

enum PhoneError { invalid, taken, offline, error }

sealed class PhoneState extends Equatable {
  const PhoneState();

  @override
  List<Object?> get props => [];
}

/// Default state, also after an edit hides an error.
final class PhoneIdle extends PhoneState {
  const PhoneIdle();
}

final class PhoneSaving extends PhoneState {
  const PhoneSaving();
}

final class PhoneSigningOut extends PhoneState {
  const PhoneSigningOut();
}

final class PhoneFailed extends PhoneState {
  const PhoneFailed(this.error);

  final PhoneError error;

  @override
  List<Object?> get props => [error];
}

final class PhoneSaved extends PhoneState {
  const PhoneSaved();
}

final class PhoneSignedOut extends PhoneState {
  const PhoneSignedOut();
}
