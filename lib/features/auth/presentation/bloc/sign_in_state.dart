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

final class SignInSucceeded extends SignInState {
  const SignInSucceeded();
}
