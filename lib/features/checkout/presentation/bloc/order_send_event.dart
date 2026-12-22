part of 'order_send_bloc.dart';

sealed class OrderSendEvent extends Equatable {
  const OrderSendEvent();

  @override
  List<Object?> get props => [];
}

/// The cart was loaded for [uid], or for no account. Another account than
/// the one of the order on its way ends it for the app: its answer is
/// ignored and its id stays on the phone. An account asks once about the
/// order kept for it (Z8, Z11).
///
/// [toString] never shows the account (U23).
final class OrderSendAccountChanged extends OrderSendEvent {
  const OrderSendAccountChanged(this.uid);

  final String? uid;

  @override
  List<Object?> get props => [uid];

  @override
  String toString() => 'OrderSendAccountChanged(hasAccount: ${uid != null})';
}

final class OrderSendOnlineChanged extends OrderSendEvent {
  const OrderSendOnlineChanged(this.online);

  final bool online;

  @override
  List<Object?> get props => [online];
}

/// The checkout confirmed a cash order (Z1): [draft] for [cart] as
/// [preview] billed it, with the [options] of the page.
///
/// [toString] never shows the account (U23).
final class OrderSendRequested extends OrderSendEvent {
  const OrderSendRequested({
    required this.uid,
    required this.cart,
    required this.preview,
    required this.draft,
    required this.options,
  });

  final String uid;
  final Cart cart;
  final CartPreview preview;
  final CheckoutDraft draft;
  final CheckoutOptions options;

  @override
  List<Object?> get props => [uid, cart, preview, draft, options];

  @override
  String toString() =>
      'OrderSendRequested(lines: ${cart.lines.length}, $draft)';
}

/// The page that sent the order closed. A call or a check goes on (P2).
final class OrderSendLeft extends OrderSendEvent {
  const OrderSendLeft();
}

/// A choice on the page changed: the last answer is not about it any more.
final class OrderSendDismissed extends OrderSendEvent {
  const OrderSendDismissed();
}

/// A checkout page opened. An order that arrived for a page that is gone,
/// and whose cart could not be handled (Z10), must not lock it.
final class OrderSendOpened extends OrderSendEvent {
  const OrderSendOpened();
}

/// The shell said that the order [id] arrived (P4).
final class OrderSendArrivalTold extends OrderSendEvent {
  const OrderSendArrivalTold(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}

/// The cart was handled for the arrived order [id]: its id can be forgotten.
final class OrderSendSettled extends OrderSendEvent {
  const OrderSendSettled(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}
