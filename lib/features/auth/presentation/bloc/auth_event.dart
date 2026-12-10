part of 'auth_bloc.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

/// The phone step finished (`users/{uid}` saved). The session stream does not
/// change on its own, so the page tells the bloc.
final class AuthProfileCompleted extends AuthEvent {
  const AuthProfileCompleted();
}

/// The lost session was shown to the user, so it is shown only once.
final class AuthSessionLostSeen extends AuthEvent {
  const AuthSessionLostSeen();
}
