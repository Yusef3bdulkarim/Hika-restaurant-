part of 'order_send_bloc.dart';

/// Why nothing was sent, or nothing was made.
enum OrderRejection {
  /// Known offline at the tap: nothing was written or sent (Z2).
  offline,

  /// The order was surely not made (Z2).
  failed,
}

sealed class OrderSendState extends Equatable {
  const OrderSendState();

  @override
  List<Object?> get props => [];
}

/// No order on its way, and no answer to tell.
///
/// [untold] is an order that arrived while no page watched it, and whose
/// cart was handled before the shell could say it: at app start, under the
/// splash (Z8). The shell says it when it is built, then sends
/// [OrderSendArrivalTold].
final class OrderSendIdle extends OrderSendState {
  const OrderSendIdle({this.untold});

  final OrderSendArrived? untold;

  @override
  List<Object?> get props => [untold];
}

/// The order is on its way (Z1).
final class OrderSending extends OrderSendState {
  const OrderSending();
}

/// The answer is late or lost: the app asks whether the order arrived (P1).
final class OrderSendChecking extends OrderSendState {
  const OrderSendChecking();
}

/// The order may be there, and nobody knows yet: no connection (P3). The app
/// asks again by itself when the connection is back. A tap asks first, and
/// sends the same id again only if the order is not there (Z4).
final class OrderSendUnknown extends OrderSendState {
  const OrderSendUnknown();
}

/// The server says the order is not there (Z3, 06).
final class OrderSendMissing extends OrderSendState {
  const OrderSendMissing({required this.isWatched});

  /// The page that sent it is still open.
  final bool isWatched;

  @override
  List<Object?> get props => [isWatched];
}

/// The same [reason] twice is two states: [seq] grows with each answer.
final class OrderSendRejected extends OrderSendState {
  const OrderSendRejected({required this.reason, required this.seq});

  final OrderRejection reason;
  final int seq;

  @override
  List<Object?> get props => [reason, seq];
}

/// Nothing was made: something moved since the customer saw the bill.
/// [request] is what was sent, [answer] what the server says now.
final class OrderSendChanged extends OrderSendState {
  const OrderSendChanged({
    required this.request,
    required this.answer,
    required this.seq,
  });

  final OrderRequest request;
  final OrderChanged answer;
  final int seq;

  @override
  List<Object?> get props => [request, answer, seq];
}

/// Nothing was made, for a reason the page tells.
final class OrderSendRefused extends OrderSendState {
  const OrderSendRefused({required this.refusal, required this.seq});

  final OrderRefusal refusal;
  final int seq;

  @override
  List<Object?> get props => [refusal, seq];
}

/// The order is made. It stays until the cart was handled
/// ([OrderSendSettled]).
final class OrderSendArrived extends OrderSendState {
  const OrderSendArrived({
    required this.sent,
    required this.number,
    required this.isWatched,
    this.isTransfer,
  });

  /// The id and the cart that was sent with it.
  final SentOrder sent;

  /// Null when it is not known: the order was found by a check.
  final int? number;

  /// The page that sent it is still open.
  final bool isWatched;

  /// Whether it was sent to be paid by a transfer. Null when the app does not
  /// know: the order was sent by an earlier run, and found by a check (08).
  final bool? isTransfer;

  @override
  List<Object?> get props => [sent, number, isWatched, isTransfer];
}
