part of 'cart_page_bloc.dart';

enum CartPricing {
  /// Nothing to price: no account, or an empty cart.
  idle,

  /// The server is asked, or will be after the debounce.
  pricing,

  /// The bill is the server's answer.
  ready,

  /// No connection: the bill is the last one known.
  offline,

  /// The server could not price the cart: the bill is the last one known.
  failed,
}

final class CartPageState extends Equatable {
  const CartPageState({
    this.cart = Cart.empty,
    this.pricing = CartPricing.idle,
    this.bill,
    this.statuses = const {},
  });

  /// The cart that [pricing], [bill] and [statuses] are about.
  final Cart cart;
  final CartPricing pricing;

  /// Null while there is no bill to show for [cart].
  final CartBill? bill;

  /// Cart line key → its status in [bill], or in the last answer while there
  /// is no bill.
  final Map<String, LineStatus> statuses;

  @override
  List<Object?> get props => [cart, pricing, bill, statuses];
}
