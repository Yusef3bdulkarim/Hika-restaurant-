import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/usecases/open_push_prompt.dart';
import '../../domain/usecases/turn_on_notifications.dart';

part 'push_prompt_event.dart';
part 'push_prompt_state.dart';

/// The permission sheet of one page: one question, one answer.
///
/// The states only move forward, so a sheet that opened is never opened
/// again by the same bloc.
class PushPromptBloc extends Bloc<PushPromptEvent, PushPromptState> {
  PushPromptBloc(this._openPushPrompt, this._turnOnNotifications)
    : super(const PushPromptIdle()) {
    on<PushPromptDue>(_onDue, transformer: droppable());
    on<PushPromptAccepted>(_onAccepted, transformer: droppable());
  }

  final OpenPushPrompt _openPushPrompt;
  final TurnOnNotifications _turnOnNotifications;

  // A failure opens nothing: better never than three times (F4).
  Future<void> _onDue(
    PushPromptDue event,
    Emitter<PushPromptState> emit,
  ) async {
    if (state is! PushPromptIdle) return;
    final result = await _openPushPrompt(event.orderId);
    if (result case ApiSuccess(data: true)) emit(const PushPromptReady());
  }

  Future<void> _onAccepted(
    PushPromptAccepted event,
    Emitter<PushPromptState> emit,
  ) async {
    if (state is! PushPromptReady) return;
    emit(const PushPromptAsking());
    final result = await _turnOnNotifications(const NoParams());
    emit(switch (result) {
      ApiSuccess() => const PushPromptDone(),
      ApiFailure() => const PushPromptFailed(),
    });
  }
}
