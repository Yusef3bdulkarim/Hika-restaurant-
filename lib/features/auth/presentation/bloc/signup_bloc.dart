import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/signup/signup_rules.dart';
import '../../domain/usecases/create_account.dart';
import '../../domain/usecases/sign_in_with_email.dart';

part 'signup_event.dart';
part 'signup_state.dart';

class SignupBloc extends Bloc<SignupEvent, SignupState> {
  SignupBloc(this._createAccount, this._signInWithEmail)
    : super(const SignupState()) {
    on<SignupPasswordChanged>(_onPasswordChanged);
    on<SignupFieldEdited>(_onFieldEdited);
    on<SignupSubmitted>(_onSubmitted, transformer: droppable());
  }

  final CreateAccount _createAccount;
  final SignInWithEmail _signInWithEmail;

  void _onPasswordChanged(
    SignupPasswordChanged event,
    Emitter<SignupState> emit,
  ) => emit(state.copyWith(strength: passwordStrength(event.password)));

  void _onFieldEdited(SignupFieldEdited event, Emitter<SignupState> emit) {
    if (!state.fieldErrors.containsKey(event.field)) return;
    emit(
      state.copyWith(
        fieldErrors: Map.of(state.fieldErrors)..remove(event.field),
      ),
    );
  }

  Future<void> _onSubmitted(
    SignupSubmitted event,
    Emitter<SignupState> emit,
  ) async {
    emit(state.copyWith(status: SignupStatus.loading, fieldErrors: const {}));

    if (!state.accountCreated) {
      final created = await _createAccount(event.input);
      if (created case ApiFailure(:final failure)) {
        emit(_failed(failure));
        return;
      }
      emit(state.copyWith(accountCreated: true));
    }

    final signedIn = await _signInWithEmail((
      email: event.input.email,
      password: event.input.password,
    ));
    emit(switch (signedIn) {
      ApiSuccess() => state.copyWith(status: SignupStatus.success),
      ApiFailure(:final failure) => _failed(failure),
    });
  }

  SignupState _failed(Failure failure) => switch (failure) {
    ValidationFailure(:final fieldErrors) => switch (_toFieldErrors(
      fieldErrors,
    )) {
      final errors? => state.copyWith(
        status: SignupStatus.idle,
        fieldErrors: errors,
      ),
      null => state.copyWith(status: SignupStatus.error),
    },
    NetworkFailure() => state.copyWith(status: SignupStatus.offline),
    _ => state.copyWith(status: SignupStatus.error),
  };

  /// `null` when a key or code is unknown (or there are none): the page
  /// could not show it on a field, so it is treated as a general error.
  static Map<SignupField, SignupFieldError>? _toFieldErrors(
    Map<String, String> raw,
  ) {
    if (raw.isEmpty) return null;
    final errors = <SignupField, SignupFieldError>{};
    for (final MapEntry(:key, :value) in raw.entries) {
      final field = SignupField.values.asNameMap()[key];
      final error = SignupFieldError.values.asNameMap()[value];
      if (field == null || error == null) return null;
      errors[field] = error;
    }
    return errors;
  }
}
