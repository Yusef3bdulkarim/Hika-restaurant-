part of 'cart_page_bloc.dart';

/// Where the check of the promo code on the server stands (P3).
enum CodeCheck {
  /// There is no code, or what the server says about it is known. Also a code
  /// it was not asked about yet: the next visit of the page does.
  none,

  /// The server is asked, or will be once the area of the account is known.
  checking,

  /// The server could not be asked: the bill has no discount.
  failed,
}

/// A delivery fee that is not the one the customer knows.
typedef CartFeeChange = ({int from, int to});

final class CartPageState extends Equatable {
  const CartPageState({
    this.cart = Cart.empty,
    this.bill,
    this.pickupBill,
    this.codeCheck = CodeCheck.none,
    this.isChecking = false,
    this.hasRules = false,
    this.useBalance = false,
    this.feeChange,
  });

  /// The cart that the bills are about.
  final Cart cart;

  /// The bill with the delivery. Null with nothing to price, and while the
  /// area of the account is not here: a total never misses its fee (B4).
  final CartPreview? bill;

  /// The bill of an order that is picked up. Null only with nothing to price.
  final CartPreview? pickupBill;

  final CodeCheck codeCheck;

  /// The server is asked, or will be once the area of the account is known.
  /// The bills do not wait for it.
  final bool isChecking;

  /// Whether the server answered this account once, in this run of the app or
  /// before. The balance and the points are not known until then.
  final bool hasRules;

  /// Whether the customer wants to pay with the balance. Off again for another
  /// account.
  final bool useBalance;

  /// The change the customer was not told about yet. It stays until
  /// [CartFeeChangeSeen], a bill that has no changed fee to pay, an empty cart
  /// or another account.
  final CartFeeChange? feeChange;

  /// The bill for what does not depend on the delivery: the lines, the code,
  /// the balance and the points. It is there also before the area is.
  CartPreview? get itemsBill => bill ?? pickupBill;

  /// Cart line key → its status.
  Map<String, LineStatus> get statuses => itemsBill?.lines ?? const {};

  FooterStrip get strip => bill?.footerStrip ?? const NoStrip();

  /// What is known about the code of [cart]. Null when there is no code, or
  /// when the server has not checked this one yet.
  CodeState? codeOf(Cart cart) => switch (itemsBill?.code) {
    final state? when state.code == cart.promoCode => state,
    _ => null,
  };

  /// Whether the cart has lines but none of them is billed, so it cannot be
  /// ordered. A line with no status yet counts as billed.
  bool get nothingToOrder =>
      !cart.isEmpty &&
      cart.lines.every((line) => statuses[line.key]?.isBilled == false);

  CartPageState _withoutFeeChange() => CartPageState(
    cart: cart,
    bill: bill,
    pickupBill: pickupBill,
    codeCheck: codeCheck,
    isChecking: isChecking,
    hasRules: hasRules,
    useBalance: useBalance,
  );

  @override
  List<Object?> get props => [
    cart,
    bill,
    pickupBill,
    codeCheck,
    isChecking,
    hasRules,
    useBalance,
    feeChange,
  ];
}
