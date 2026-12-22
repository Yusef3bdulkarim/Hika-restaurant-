import 'package:equatable/equatable.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';

/// The order the app sent, or tried to send, kept on the phone until it is
/// surely there and the cart was emptied (U1, U2).
final class SentOrder extends Equatable {
  const SentOrder({required this.id, required this.cart});

  /// The id chosen before the order was sent. The next try uses it again.
  final String id;

  /// The cart as it was when the order was sent.
  final Cart cart;

  /// Whether the given [cart] still holds the same food: the same line keys
  /// with the same quantities, in any order. Prices and the promo code do not
  /// count (P3).
  bool isStillIn(Cart cart) {
    if (cart.lines.length != this.cart.lines.length) return false;
    for (final line in this.cart.lines) {
      if (cart.qtyOf(line.key) != line.qty) return false;
    }
    return true;
  }

  @override
  List<Object?> get props => [id, cart];

  @override
  String toString() => 'SentOrder($id, lines: ${cart.lines.length})';
}

/// What the app found about the order it sent last, when it asks again (U3).
sealed class SentOrderCheck extends Equatable {
  const SentOrderCheck();
}

/// Nothing is kept on the phone: no order is waiting for an answer.
final class NothingSent extends SentOrderCheck {
  const NothingSent();

  @override
  List<Object?> get props => [];
}

/// The order is on the server; [cart] is what was sent with it.
final class SentOrderArrived extends SentOrderCheck {
  const SentOrderArrived({required this.id, required this.cart});

  final String id;
  final Cart cart;

  @override
  List<Object?> get props => [id, cart];

  @override
  String toString() => 'SentOrderArrived($id, lines: ${cart.lines.length})';
}

/// The server says there is no such order: the id can be used again.
final class SentOrderNotThere extends SentOrderCheck {
  const SentOrderNotThere({required this.id});

  final String id;

  @override
  List<Object?> get props => [id];
}
