part of 'waiting_transfer_bloc.dart';

sealed class WaitingTransferEvent extends Equatable {
  const WaitingTransferEvent();

  @override
  List<Object?> get props => [];
}

/// The account is [uid], null when there is none.
final class TransferAccountChanged extends WaitingTransferEvent {
  const TransferAccountChanged(this.uid);

  final String? uid;

  @override
  List<Object?> get props => [uid];
}

/// The order [orderId] waits, or may wait, for its transfer: it is followed
/// in place of any other (X3). One that may not be a transfer does not take
/// the place of a transfer that still waits.
final class TransferFollowed extends WaitingTransferEvent {
  const TransferFollowed(this.orderId, {this.isTransfer = true});

  final String orderId;

  /// Whether the order was sent to be paid by a transfer. Null when it is not
  /// known: an order found by a check after a restart. The transfer page and
  /// the checkout follow an order known to wait for its transfer.
  final bool? isTransfer;

  @override
  List<Object?> get props => [orderId, isTransfer];
}

/// A call of the page about the followed order succeeded.
final class TransferAnswered extends WaitingTransferEvent {
  const TransferAnswered();
}

/// The transfer page came on the screen, or left it.
final class TransferPageShown extends WaitingTransferEvent {
  const TransferPageShown(this.isShown);

  final bool isShown;

  @override
  List<Object?> get props => [isShown];
}

/// The items of the order [orderId], whose hold ended, were handled as
/// [result] says. [HoldOverItems.pending] is not an answer and is ignored.
final class TransferItemsHandled extends WaitingTransferEvent {
  const TransferItemsHandled(this.orderId, this.result);

  final String orderId;
  final HoldOverItems result;

  @override
  List<Object?> get props => [orderId, result];
}

/// The phone has a connection, or lost it.
final class TransferOnlineChanged extends WaitingTransferEvent {
  const TransferOnlineChanged(this.online);

  final bool online;

  @override
  List<Object?> get props => [online];
}

/// The customer asked for a receipt picture from [source].
final class TransferPictureAsked extends WaitingTransferEvent {
  const TransferPictureAsked(this.source);

  final ReceiptSource source;

  @override
  List<Object?> get props => [source];
}

/// The customer tapped to try the failed upload again.
final class TransferUploadRetried extends WaitingTransferEvent {
  const TransferUploadRetried();
}

/// The server said that the uploaded picture is not there.
final class TransferPictureMissing extends WaitingTransferEvent {
  const TransferPictureMissing();
}

/// The customer typed [text] as the sender.
///
/// [toString] never shows the [text].
final class TransferSenderChanged extends WaitingTransferEvent {
  const TransferSenderChanged(this.text);

  final String text;

  @override
  List<Object?> get props => [text];

  @override
  String toString() => 'TransferSenderChanged(isEmpty: ${text.isEmpty})';
}

/// [result] came from the upload numbered [upload].
final class _TransferUploadStepped extends WaitingTransferEvent {
  const _TransferUploadStepped(this.upload, this.result);

  final int upload;
  final ApiResult<UploadStep> result;

  @override
  List<Object?> get props => [upload, result];
}

/// Half a second passed since the last letter of the sender: the sender
/// typed for the follow numbered [follow] is kept.
final class _TransferSenderDue extends WaitingTransferEvent {
  const _TransferSenderDue(this.follow);

  final int follow;

  @override
  List<Object?> get props => [follow];
}

/// [result] came from the listener numbered [listener].
final class _TransferOrderReceived extends WaitingTransferEvent {
  const _TransferOrderReceived(this.listener, this.result);

  final int listener;
  final ApiResult<Order> result;

  @override
  List<Object?> get props => [listener, result];
}

/// The time after an answer is up: the listener numbered [listener] had
/// given [order] when the answer came.
final class _TransferAnswerChecked extends WaitingTransferEvent {
  const _TransferAnswerChecked(this.listener, this.order);

  final int listener;
  final Order? order;

  @override
  List<Object?> get props => [listener, order];
}
