part of 'auth_bloc.dart';

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Before the first session value arrives.
final class AuthUnknown extends AuthState {
  const AuthUnknown();
}

final class AuthGuest extends AuthState {
  const AuthGuest();
}

final class AuthSignedIn extends AuthState {
  const AuthSignedIn(this.user);

  final AppUser user;

  @override
  List<Object?> get props => [user];
}

/// Signed in, but no profile yet (`users/{uid}` missing): the phone step is
/// not done.
final class AuthNeedsPhone extends AuthState {
  const AuthNeedsPhone(this.user);

  final AppUser user;

  @override
  List<Object?> get props => [user];
}
