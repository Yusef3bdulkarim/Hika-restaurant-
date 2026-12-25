import 'package:equatable/equatable.dart';

import 'notification_permission.dart';

/// The most times the sheet opens on one phone (F3).
const _maxTimes = 2;

/// What the phone keeps about the sheet that asks to turn the notifications
/// on. It belongs to the phone, not to the account (F5).
final class PushPrompt extends Equatable {
  const PushPrompt({required this.times, required this.lastOrderId});

  /// How many times the sheet opened, 1 or more.
  final int times;

  /// The order it opened for the last time.
  final String lastOrderId;

  /// Whether the count allows the sheet once more for [orderId]: another
  /// order, and not opened twice yet (F3).
  bool canOpenAgainFor(String orderId) =>
      times < _maxTimes && lastOrderId != orderId;

  @override
  List<Object?> get props => [times, lastOrderId];
}

/// Whether the sheet can open for [orderId]. A null [prompt] means it never
/// opened on this phone.
///
/// The first time only when the phone was never asked: off without the sheet
/// means the customer switched them off in the phone settings. The second
/// time after a refusal too (F6, P1).
bool canOpenPushPrompt({
  required PushPrompt? prompt,
  required String orderId,
  required NotificationPermission permission,
}) {
  if (prompt == null) return permission == NotificationPermission.notAsked;
  return prompt.canOpenAgainFor(orderId) &&
      permission != NotificationPermission.granted;
}
