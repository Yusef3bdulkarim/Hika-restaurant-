part of 'cart_page_bloc.dart';

enum CartPricing {
  /// Nothing to price: no account, an empty cart, or a stored cart that was
  /// not opened or changed yet.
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

enum CheckoutResult {
  /// The checkout can be opened.
  open,

  /// There is still no connection.
  offline,
}

/// The answer to a checkout tap. [seq] grows with each one, so the same result
/// twice is still a change.
typedef CheckoutOutcome = ({CheckoutResult result, int seq});

final class CartPageState extends Equatable {
  const CartPageState({
    this.cart = Cart.empty,
    this.pricing = CartPricing.idle,
    this.bill,
    this.statuses = const {},
    this.strip = const NoStrip(),
    this.checkoutPending = false,
    this.outcome,
  });

  /// The cart that [pricing], [bill] and [statuses] are about.
  final Cart cart;
  final CartPricing pricing;

  /// Null while there is no bill to show for [cart].
  final CartBill? bill;

  /// Cart line key → its status in [bill], or in the last answer while there
  /// is no bill.
  final Map<String, LineStatus> statuses;

  /// The strip of the last server answer. A new pricing keeps it, also of a
  /// changed cart, so the footer does not move while the server is asked.
  final FooterStrip strip;

  /// A checkout tap waits for the pricing of [cart].
  final bool checkoutPending;

  /// The answer to the last checkout tap. It stays until the next one: react
  /// only when it changes.
  final CheckoutOutcome? outcome;

  /// Whether the cart has lines but none of them is billed, so it cannot be
  /// ordered. A line with no status yet counts as billed.
  bool get nothingToOrder =>
      !cart.isEmpty &&
      cart.lines.every((line) => statuses[line.key]?.isBilled == false);

  CartPageState copyWith({bool? checkoutPending, CheckoutOutcome? outcome}) =>
      CartPageState(
        cart: cart,
        pricing: pricing,
        bill: bill,
        statuses: statuses,
        strip: strip,
        checkoutPending: checkoutPending ?? this.checkoutPending,
        outcome: outcome ?? this.outcome,
      );

  @override
  List<Object?> get props => [
    cart,
    pricing,
    bill,
    statuses,
    strip,
    checkoutPending,
    outcome,
  ];
}
