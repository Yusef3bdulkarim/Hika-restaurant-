import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/usecases/complete_profile.dart';
import '../../domain/usecases/sign_out.dart';

part 'phone_event.dart';
part 'phone_state.dart';

/// Save and back on the Phone page. The session itself still flows through
/// `AuthBloc`; this bloc only tells the page how the action ended.
class PhoneBloc extends Bloc<PhoneEvent, PhoneState> {
  PhoneBloc(this._completeProfile, this._signOut) : super(const PhoneIdle()) {
    on<PhoneEdited>(_onEdited);
    on<_PhoneAction>(_onAction, transformer: droppable());
  }

  final CompleteProfile _completeProfile;
  final SignOut _signOut;

  void _onEdited(PhoneEdited event, Emitter<PhoneState> emit) {
    if (state is PhoneFailed) emit(const PhoneIdle());
  }

  Future<void> _onAction(_PhoneAction event, Emitter<PhoneState> emit) =>
      switch (event) {
        PhoneSubmitted(:final raw) => _save(raw, emit),
        PhoneBackPressed() => _leave(emit),
      };

  Future<void> _save(String raw, Emitter<PhoneState> emit) async {
    emit(const PhoneSaving());
    final result = await _completeProfile(raw);
    emit(switch (result) {
      ApiSuccess() => const PhoneSaved(),
      ApiFailure(:final failure) => PhoneFailed(_saveError(failure)),
    });
  }

  Future<void> _leave(Emitter<PhoneState> emit) async {
    emit(const PhoneSigningOut());
    final result = await _signOut(const NoParams());
    emit(switch (result) {
      ApiSuccess() => const PhoneSignedOut(),
      ApiFailure() => const PhoneFailed(PhoneError.error),
    });
  }

  PhoneError _saveError(Failure failure) => switch (failure) {
    ValidationFailure(fieldErrors: {'phone': 'invalid'}) => PhoneError.invalid,
    ValidationFailure(fieldErrors: {'phone': 'taken'}) => PhoneError.taken,
    NetworkFailure() => PhoneError.offline,
    _ => PhoneError.error,
  };
}
