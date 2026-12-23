part of 'cart_bloc.dart';

sealed class CartEvent extends Equatable {
  const CartEvent();

  @override
  List<Object?> get props => [];
}

/// The signed-in account changed. Null for a guest or an account that still
/// needs a phone: they have no cart.
final class CartUserChanged extends CartEvent {
  const CartUserChanged(this.uid);

  final String? uid;

  @override
  List<Object?> get props => [uid];
}

/// Reads the stored cart again after a failed load. Does nothing when the last
/// load worked or there is no account.
final class CartReloaded extends CartEvent {
  const CartReloaded();
}

final class CartLineAdded extends CartEvent {
  const CartLineAdded(this.line);

  final CartLine line;

  @override
  List<Object?> get props => [line];
}

/// Below 1 removes the line, above the max is cut down.
final class CartLineQtyChanged extends CartEvent {
  const CartLineQtyChanged(this.key, this.qty);

  final String key;
  final int qty;

  @override
  List<Object?> get props => [key, qty];
}

/// An edited line takes the place of the one with [oldKey], or joins the line
/// that already has its key.
final class CartLineReplaced extends CartEvent {
  const CartLineReplaced(this.oldKey, this.line);

  final String oldKey;
  final CartLine line;

  @override
  List<Object?> get props => [oldKey, line];
}

/// The customer saw the new unit prices: [prices] are by line key.
final class CartPricesAccepted extends CartEvent {
  const CartPricesAccepted(this.prices);

  final Map<String, int> prices;

  @override
  List<Object?> get props => [prices];
}

/// Removes every line, the promo code stays. [CartRestoreRequested] undoes it.
final class CartCleared extends CartEvent {
  const CartCleared();
}

/// Puts the lines of the last [CartCleared] back. Does nothing when the cart
/// or the account changed since.
final class CartRestoreRequested extends CartEvent {
  const CartRestoreRequested();
}

/// Stored as given, not validated. Null or blank clears it.
final class CartPromoCodeSet extends CartEvent {
  const CartPromoCodeSet(this.code, {this.announceReplaced = true});

  final String? code;

  /// False shows no [CartPromoReplacedNotice]. A failed save is still told.
  final bool announceReplaced;

  @override
  List<Object?> get props => [code, announceReplaced];
}

/// The order [orderId] was sent from this cart: every line and the code go,
/// with no undo. Does nothing when there is no account.
final class CartOrdered extends CartEvent {
  const CartOrdered(this.orderId);

  final String orderId;

  @override
  List<Object?> get props => [orderId];
}

/// The order [orderId] was cancelled: its [lines] go back to the cart, and
/// [promoCode] too when the cart has no lines and no code. With [onlyIfEmpty]
/// a cart with lines is left as it is. Ends with a [CartReturnedNotice], or
/// does nothing when there is no account.
final class CartOrderReturned extends CartEvent {
  const CartOrderReturned({
    required this.orderId,
    required this.lines,
    required this.promoCode,
    required this.onlyIfEmpty,
  });

  final String orderId;
  final List<CartLine> lines;
  final String? promoCode;
  final bool onlyIfEmpty;

  @override
  List<Object?> get props => [orderId, lines, promoCode, onlyIfEmpty];
}
