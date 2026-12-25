part of 'push_prompt_bloc.dart';

sealed class PushPromptState extends Equatable {
  const PushPromptState();

  @override
  List<Object?> get props => [];
}

/// No sheet: not due yet, not allowed, or the count or the permission could
/// not be read.
final class PushPromptIdle extends PushPromptState {
  const PushPromptIdle();
}

/// The sheet opens. This time is already counted.
final class PushPromptReady extends PushPromptState {
  const PushPromptReady();
}

/// The system dialog, or the phone settings, is opening or open.
final class PushPromptAsking extends PushPromptState {
  const PushPromptAsking();
}

/// The customer answered, whatever the answer, or the phone settings opened:
/// the sheet closes with no message (F14).
final class PushPromptDone extends PushPromptState {
  const PushPromptDone();
}

/// Neither the dialog nor the settings could be opened: the sheet closes
/// with a message.
final class PushPromptFailed extends PushPromptState {
  const PushPromptFailed();
}
