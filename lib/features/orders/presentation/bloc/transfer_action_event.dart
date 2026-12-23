part of 'transfer_action_bloc.dart';

/// [toString] of every event never shows the order id or the sender.
sealed class TransferActionEvent extends Equatable {
  const TransferActionEvent();

  @override
  List<Object?> get props => [];
}

/// The phone has a connection, or lost it. The page sends the connection it
/// knows as soon as it makes the bloc, then each change.
final class TransferActionOnlineChanged extends TransferActionEvent {
  const TransferActionOnlineChanged(this.online);

  final bool online;

  @override
  List<Object?> get props => [online];
}

/// A tap that makes a call. One runs at a time, whatever its kind: any tap
/// while one runs is dropped (X22).
sealed class _TransferActionAsked extends TransferActionEvent {
  const _TransferActionAsked();
}

/// «إرسال الإيصال»: the receipt of [orderId], uploaded to [file], is sent
/// with the [sender] the customer typed.
///
/// [method] is the transfer method of the order: cash has no sender and
/// throws an [ArgumentError].
final class TransferSubmitted extends _TransferActionAsked {
  const TransferSubmitted({
    required this.orderId,
    required this.method,
    required this.file,
    required this.sender,
  });

  final String orderId;
  final PaymentMethod method;
  final String file;

  /// As typed, not cleaned.
  final String sender;

  @override
  List<Object?> get props => [orderId, method, file, sender];

  @override
  String toString() => 'TransferSubmitted(method: ${method.name})';
}

/// «تأكيد التغيير»: the payment of [orderId] changes to [method].
final class TransferMethodChanged extends _TransferActionAsked {
  const TransferMethodChanged({required this.orderId, required this.method});

  final String orderId;
  final PaymentMethod method;

  @override
  List<Object?> get props => [orderId, method];

  @override
  String toString() => 'TransferMethodChanged(method: ${method.name})';
}

/// «إلغاء الطلب السابق»: the waiting order [orderId] is cancelled.
final class TransferCancelled extends _TransferActionAsked {
  const TransferCancelled(this.orderId);

  final String orderId;

  @override
  List<Object?> get props => [orderId];

  @override
  String toString() => 'TransferCancelled()';
}
