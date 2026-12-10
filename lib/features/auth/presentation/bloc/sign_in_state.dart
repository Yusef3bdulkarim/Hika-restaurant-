part of 'sign_in_bloc.dart';

enum SignInError { offline, error }

sealed class SignInState extends Equatable {
  const SignInState();

  @override
  List<Object?> get props => [];
}

/// Default state, also after the user cancels the account chooser.
final class SignInIdle extends SignInState {
  const SignInIdle();
}

final class SignInLoading extends SignInState {
  const SignInLoading();
}

final class SignInFailed extends SignInState {
  const SignInFailed(this.error);

  final SignInError error;

  @override
  List<Object?> get props => [error];
}

/// [uid] is the user this attempt signed in, so the page can tell it apart
/// from an older session `AuthBloc` may still hold.
final class SignInSucceeded extends SignInState {
  const SignInSucceeded(this.uid);

  final String uid;

  @override
  List<Object?> get props => [uid];
}
