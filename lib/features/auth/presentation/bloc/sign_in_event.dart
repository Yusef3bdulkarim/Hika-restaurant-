part of 'sign_in_bloc.dart';

sealed class SignInEvent extends Equatable {
  const SignInEvent();

  @override
  List<Object?> get props => [];
}

final class SignInWithGooglePressed extends SignInEvent {
  const SignInWithGooglePressed();
}
