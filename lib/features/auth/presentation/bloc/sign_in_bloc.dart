import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/usecases/sign_in_with_google.dart';

part 'sign_in_event.dart';
part 'sign_in_state.dart';

/// One sign-in attempt on the Auth page. The session itself still flows
/// through `AuthBloc`; this bloc only tells the page how the attempt ended.
class SignInBloc extends Bloc<SignInEvent, SignInState> {
  SignInBloc(this._signInWithGoogle) : super(const SignInIdle()) {
    on<SignInWithGooglePressed>(_onGooglePressed, transformer: droppable());
    on<SignInHandOffTimedOut>(_onHandOffTimedOut);
  }

  final SignInWithGoogle _signInWithGoogle;

  Future<void> _onGooglePressed(
    SignInWithGooglePressed event,
    Emitter<SignInState> emit,
  ) async {
    emit(const SignInLoading());
    final result = await _signInWithGoogle(const NoParams());
    emit(switch (result) {
      ApiSuccess(:final data) => SignInSucceeded(data),
      ApiFailure(:final failure) => _stateFor(failure),
    });
  }

  /// Only a succeeded attempt can time out: it turns into the error state, so
  /// the page is no longer busy and the user can close it or try again. In
  /// any other state the attempt already ended, so it changes nothing.
  void _onHandOffTimedOut(
    SignInHandOffTimedOut event,
    Emitter<SignInState> emit,
  ) {
    if (state is SignInSucceeded) emit(const SignInFailed(SignInError.error));
  }

  SignInState _stateFor(Failure failure) => switch (failure) {
    // The user closed the account chooser on purpose: back to the
    // default state with no message.
    CancelledFailure() => const SignInIdle(),
    NetworkFailure() => const SignInFailed(SignInError.offline),
    _ => const SignInFailed(SignInError.error),
  };
}
