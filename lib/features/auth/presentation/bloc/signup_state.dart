part of 'signup_bloc.dart';

enum SignupStatus { idle, loading, success, offline, error }

final class SignupState extends Equatable {
  const SignupState({
    this.status = SignupStatus.idle,
    this.fieldErrors = const {},
    this.strength = PasswordStrength.none,
    this.accountCreated = false,
  });

  final SignupStatus status;
  final Map<SignupField, SignupFieldError> fieldErrors;
  final PasswordStrength strength;

  /// The server made the account but sign-in has not succeeded yet:
  /// the next submit only signs in.
  final bool accountCreated;

  SignupState copyWith({
    SignupStatus? status,
    Map<SignupField, SignupFieldError>? fieldErrors,
    PasswordStrength? strength,
    bool? accountCreated,
  }) => SignupState(
    status: status ?? this.status,
    fieldErrors: fieldErrors ?? this.fieldErrors,
    strength: strength ?? this.strength,
    accountCreated: accountCreated ?? this.accountCreated,
  );

  @override
  List<Object?> get props => [status, fieldErrors, strength, accountCreated];
}
