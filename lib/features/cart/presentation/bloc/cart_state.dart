part of 'cart_bloc.dart';

/// One-time message from the last cart action. Each notice carries a growing
/// [seq], so the same notice twice in a row is still a new state.
sealed class CartNotice extends Equatable {
  const CartNotice(this.seq);

  final int seq;

  @override
  List<Object?> get props => [seq];
}

/// The add or the edit went past the max per line, the line was cut down to it.
final class CartCappedNotice extends CartNotice {
  const CartCappedNotice(super.seq);
}

/// The edited line joined another line of the cart.
final class CartMergedNotice extends CartNotice {
  const CartMergedNotice(super.seq);
}

/// Every line was removed, and can still be put back.
final class CartClearedNotice extends CartNotice {
  const CartClearedNotice(super.seq);
}

/// The promo code was saved in place of another one.
final class CartPromoReplacedNotice extends CartNotice {
  const CartPromoReplacedNotice(super.seq);
}

/// The cart of the order [orderId] was emptied and saved so. It shows no
/// message: it tells that the cart is done with this order.
final class CartOrderedNotice extends CartNotice {
  const CartOrderedNotice(super.seq, this.orderId);

  final String orderId;

  @override
  List<Object?> get props => [seq, orderId];
}

/// The change was not saved, or the cart could not be read again. The cart
/// stayed as it was.
final class CartSaveFailedNotice extends CartNotice {
  const CartSaveFailedNotice(super.seq);
}

final class CartState extends Equatable {
  const CartState({
    this.uid,
    this.cart = Cart.empty,
    this.loadFailed = false,
    this.notice,
  });

  /// The account the cart belongs to. Null means no cart can be saved.
  final String? uid;
  final Cart cart;

  /// The stored cart of [uid] could not be read, so [cart] is not it. The
  /// next change reads it again first and never saves over it unread.
  final bool loadFailed;

  /// Set by the action that produced this state, null otherwise.
  final CartNotice? notice;

  @override
  List<Object?> get props => [uid, cart, loadFailed, notice];
}
