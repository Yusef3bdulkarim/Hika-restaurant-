part of 'push_prompt_bloc.dart';

sealed class PushPromptEvent extends Equatable {
  const PushPromptEvent();

  @override
  List<Object?> get props => [];
}

/// The page of the order [orderId] is ready for the sheet. Does nothing once
/// the sheet opened.
final class PushPromptDue extends PushPromptEvent {
  const PushPromptDue(this.orderId);

  final String orderId;

  @override
  List<Object?> get props => [orderId];
}

/// «تفعيل الإشعارات». Works once, on an open sheet.
final class PushPromptAccepted extends PushPromptEvent {
  const PushPromptAccepted();
}
