part of 'waiting_transfer_bloc.dart';

/// Where the read of the followed order stands.
enum TransferLoad {
  /// The order is asked for.
  loading,

  /// The order is the server's.
  ready,

  /// No connection and no order yet: it is still awaited.
  offline,

  /// The order could not be read, or is not on the server. The listener
  /// ended: following the same order again reads it again.
  failed,
}

/// What became of the items of an order whose hold ended.
enum HoldOverItems {
  /// Not handled yet: they are to go back to the cart.
  pending,

  /// Back in the cart.
  returned,

  /// The cart had other items and was not touched.
  cartBusy,

  /// They could not be put back: they can be handled again.
  failed,
}

/// How the followed order stopped waiting for its transfer.
sealed class TransferEnd extends Equatable {
  const TransferEnd();
}

/// The receipt was sent, or the payment changed to cash.
final class TransferSettled extends TransferEnd {
  const TransferSettled(this.orderId);

  final String orderId;

  @override
  List<Object?> get props => [orderId];
}

/// The order was cancelled, not by the hold.
final class TransferDropped extends TransferEnd {
  const TransferDropped(this.orderId);

  final String orderId;

  @override
  List<Object?> get props => [orderId];
}

/// The hold ended with no receipt and the server cancelled [order].
final class TransferHoldOver extends TransferEnd {
  const TransferHoldOver(this.order, this.items);

  final Order order;
  final HoldOverItems items;

  @override
  List<Object?> get props => [order, items];
}

/// Why the box of the picture is empty with a message.
enum ReceiptProblem {
  /// The chosen file is not a JPEG or PNG the server takes (X10).
  badFile,

  /// The camera is not allowed.
  cameraDenied,
}

/// The box of the receipt picture.
sealed class ReceiptState extends Equatable {
  const ReceiptState();
}

/// No picture, with the [problem] of the last choice when it had one.
final class ReceiptEmpty extends ReceiptState {
  const ReceiptEmpty({this.problem});

  final ReceiptProblem? problem;

  @override
  List<Object?> get props => [problem];
}

/// [picture] is uploading: [fraction] of it was sent, from 0 to 1.
final class ReceiptUploading extends ReceiptState {
  const ReceiptUploading(this.picture, this.fraction);

  final ReceiptPicture picture;
  final double fraction;

  @override
  List<Object?> get props => [picture, fraction];
}

/// [picture] was uploaded to [file], ready to be sent.
final class ReceiptUploaded extends ReceiptState {
  const ReceiptUploaded(this.picture, this.file);

  final ReceiptPicture picture;
  final String file;

  @override
  List<Object?> get props => [picture, file];
}

/// The upload of [picture] did not end: it can be tried again (X14).
final class ReceiptFailed extends ReceiptState {
  const ReceiptFailed(this.picture);

  final ReceiptPicture picture;

  @override
  List<Object?> get props => [picture];
}

/// What a [ReceiptNotice] tells.
enum ReceiptNoticeKind {
  /// The chosen file cannot be used: the picture in the box stays.
  badFile,

  /// The camera is not allowed: the picture in the box stays.
  cameraDenied,

  /// The camera did not open.
  cameraFailed,

  /// The gallery did not open.
  galleryFailed,
}

/// A one-time message about the picture, for the page (X13). It carries a
/// growing [seq], so the same notice twice in a row is still a new state.
final class ReceiptNotice extends Equatable {
  const ReceiptNotice(this.seq, this.kind);

  final int seq;
  final ReceiptNoticeKind kind;

  @override
  List<Object?> get props => [seq, kind];
}

/// [toString] never shows the account, the order id or the sender: a printed
/// state in a debug build must not leak them.
final class WaitingTransferState extends Equatable {
  const WaitingTransferState({
    this.uid,
    this.orderId,
    this.order,
    this.load = TransferLoad.loading,
    this.end,
    this.isPageShown = false,
    this.receipt = const ReceiptEmpty(),
    this.sender = '',
    this.notice,
  });

  /// The account, null when there is none.
  final String? uid;

  /// The followed order, null when no order is followed.
  final String? orderId;

  /// The last order the server gave, null before it came.
  final Order? order;
  final TransferLoad load;

  /// Set once the order does not wait any more.
  final TransferEnd? end;

  /// Whether the transfer page is on the screen.
  final bool isPageShown;

  /// The box of the receipt picture of the followed order.
  final ReceiptState receipt;

  /// The sender as the customer typed it, empty when nothing was typed.
  final String sender;

  /// Set by the action that produced this state, null otherwise.
  final ReceiptNotice? notice;

  /// A copy with the passed fields changed. The [notice] is not carried over.
  WaitingTransferState copyWith({
    Order? order,
    TransferLoad? load,
    TransferEnd? end,
    bool? isPageShown,
    ReceiptState? receipt,
    String? sender,
    ReceiptNotice? notice,
  }) => WaitingTransferState(
    uid: uid,
    orderId: orderId,
    order: order ?? this.order,
    load: load ?? this.load,
    end: end ?? this.end,
    isPageShown: isPageShown ?? this.isPageShown,
    receipt: receipt ?? this.receipt,
    sender: sender ?? this.sender,
    notice: notice,
  );

  @override
  List<Object?> get props => [
    uid,
    orderId,
    order,
    load,
    end,
    isPageShown,
    receipt,
    sender,
    notice,
  ];

  @override
  String toString() =>
      'WaitingTransferState(hasAccount: ${uid != null}, '
      'hasOrder: ${orderId != null}, load: ${load.name}, end: ${end?.runtimeType}, '
      'isPageShown: $isPageShown, receipt: $receipt, '
      'hasSender: ${sender.isNotEmpty}, notice: $notice)';
}
