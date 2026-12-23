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

final class WaitingTransferState extends Equatable {
  const WaitingTransferState({
    this.uid,
    this.orderId,
    this.order,
    this.load = TransferLoad.loading,
    this.end,
    this.isPageShown = false,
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

  /// A copy with the passed fields changed.
  WaitingTransferState copyWith({
    Order? order,
    TransferLoad? load,
    TransferEnd? end,
    bool? isPageShown,
  }) => WaitingTransferState(
    uid: uid,
    orderId: orderId,
    order: order ?? this.order,
    load: load ?? this.load,
    end: end ?? this.end,
    isPageShown: isPageShown ?? this.isPageShown,
  );

  @override
  List<Object?> get props => [uid, orderId, order, load, end, isPageShown];
}
