part of 'sign_in_bloc.dart';

sealed class SignInEvent extends Equatable {
  const SignInEvent();

  @override
  List<Object?> get props => [];
}

final class SignInWithGooglePressed extends SignInEvent {
  const SignInWithGooglePressed();
}

/// The page waited too long for `AuthBloc` to know the new user after a
/// succeeded sign-in.
final class SignInHandOffTimedOut extends SignInEvent {
  const SignInHandOffTimedOut();
}
