part of 'cart_page_bloc.dart';

enum CartPricing {
  /// Nothing to price: no account, an empty cart, or a stored cart that was
  /// not opened or changed yet.
  idle,

  /// The server is asked, or will be after the debounce or once the area of
  /// the account is known.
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

/// A delivery fee that is not the one the customer knows.
typedef CartFeeChange = ({int from, int to});

/// What the last full bill says about the code, the balance and the delivery,
/// with the cart and the switch position it priced.
typedef CartAnswer = ({
  Cart cart,
  bool useBalance,
  CodeState? code,
  BalanceState? balance,
  CartDelivery? delivery,
});

final class CartPageState extends Equatable {
  const CartPageState({
    this.cart = Cart.empty,
    this.pricing = CartPricing.idle,
    this.bill,
    this.statuses = const {},
    this.strip = const NoStrip(),
    this.checkoutPending = false,
    this.outcome,
    this.useBalance = false,
    this.answer,
    this.feeChange,
  });

  /// The cart that [pricing], [bill] and [statuses] are about.
  final Cart cart;
  final CartPricing pricing;

  /// Null while there is no bill to show for [cart], [useBalance] and the area
  /// of the account.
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

  /// Whether the customer wants to pay with the balance. Off again for another
  /// account.
  final bool useBalance;

  /// Null until the first full bill of the account, and for an empty cart. It
  /// can be about an older cart, switch position or area than the state: a
  /// new pricing keeps it, also when that pricing fails. Not in [props]: two
  /// states that differ only here are equal.
  final CartAnswer? answer;

  /// The change the customer was not told about yet. It stays until
  /// [CartFeeChangeSeen], a full bill that has no changed fee to pay, an empty
  /// cart or another account.
  final CartFeeChange? feeChange;

  /// What [answer] says about the code of [cart]. Null when there is no code,
  /// or when the server has not checked this one yet.
  CodeState? codeOf(Cart cart) {
    final promoCode = cart.promoCode;
    if (promoCode == null || promoCode != answer?.cart.promoCode) return null;
    return answer?.code;
  }

  /// Whether the cart has lines but none of them is billed, so it cannot be
  /// ordered. A line with no status yet counts as billed.
  bool get nothingToOrder =>
      !cart.isEmpty &&
      cart.lines.every((line) => statuses[line.key]?.isBilled == false);

  CartPageState copyWith({
    bool? checkoutPending,
    CheckoutOutcome? outcome,
    bool clearFeeChange = false,
  }) => CartPageState(
    cart: cart,
    pricing: pricing,
    bill: bill,
    statuses: statuses,
    strip: strip,
    checkoutPending: checkoutPending ?? this.checkoutPending,
    outcome: outcome ?? this.outcome,
    useBalance: useBalance,
    answer: answer,
    feeChange: clearFeeChange ? null : feeChange,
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
    useBalance,
    feeChange,
  ];
}
