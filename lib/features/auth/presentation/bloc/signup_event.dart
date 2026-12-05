part of 'signup_bloc.dart';

sealed class SignupEvent extends Equatable {
  const SignupEvent();

  @override
  List<Object?> get props => [];
}

/// Updates the strength meter on every keystroke.
final class SignupPasswordChanged extends SignupEvent {
  const SignupPasswordChanged(this.password);

  final String password;

  @override
  List<Object?> get props => [password];
}

/// The user typed in [field]: its error is cleared, the others stay.
final class SignupFieldEdited extends SignupEvent {
  const SignupFieldEdited(this.field);

  final SignupField field;

  @override
  List<Object?> get props => [field];
}

/// Raw form values; the use cases validate and normalize them.
final class SignupSubmitted extends SignupEvent {
  const SignupSubmitted(this.input);

  final SignupInput input;

  @override
  List<Object?> get props => [input];
}
