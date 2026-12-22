part of 'cart_page_bloc.dart';

sealed class CartPageEvent extends Equatable {
  const CartPageEvent();

  @override
  List<Object?> get props => [];
}

/// What can change the bill.
sealed class CartPricingEvent extends CartPageEvent {
  const CartPricingEvent();
}

/// The page is shown, for the first time or again, or it is shown and the
/// account changed. The same cart already being priced is not priced twice.
final class CartPageOpened extends CartPricingEvent {
  const CartPageOpened({
    required this.uid,
    required this.cart,
    required this.online,
  });

  final String? uid;
  final Cart cart;
  final bool online;

  @override
  List<Object?> get props => [uid, cart, online];
}

/// The cart of the same account changed, from any page.
final class CartPageCartChanged extends CartPricingEvent {
  const CartPageCartChanged({required this.uid, required this.cart});

  final String? uid;
  final Cart cart;

  @override
  List<Object?> get props => [uid, cart];
}

/// Another account, or none: its bill must not show the last one's. The new
/// account's cart is not priced until it changes or [CartPageOpened].
final class CartPageAccountChanged extends CartPricingEvent {
  const CartPageAccountChanged({required this.uid});

  final String? uid;

  @override
  List<Object?> get props => [uid];
}

/// The delivery area of the account is known for the first time, is another one,
/// or its fee or state changed. Until the first one the cart is not priced. A
/// null [areaId] is an answer too: no area is chosen.
final class CartPageAreaChanged extends CartPricingEvent {
  const CartPageAreaChanged({required this.uid, required this.areaId});

  final String uid;
  final String? areaId;

  @override
  List<Object?> get props => [uid, areaId];
}

/// The balance switch is moved. It stays so for every cart of the account.
final class CartBalanceToggled extends CartPricingEvent {
  const CartBalanceToggled(this.useBalance);

  final bool useBalance;

  @override
  List<Object?> get props => [useBalance];
}

/// Sent since the first visit of the page, also while it is hidden.
final class CartPageOnlineChanged extends CartPricingEvent {
  const CartPageOnlineChanged({required this.online});

  final bool online;

  @override
  List<Object?> get props => [online];
}

final class CartPageRetried extends CartPricingEvent {
  const CartPageRetried();
}

/// The checkout button, or the retry of its offline message, is tapped.
final class CartCheckoutTapped extends CartPageEvent {
  const CartCheckoutTapped();
}

/// The customer was told about [CartPageState.feeChange]. It is not a
/// [CartPricingEvent], so a running pricing goes on.
final class CartFeeChangeSeen extends CartPageEvent {
  const CartFeeChangeSeen();
}

/// The server answered an order with another bill than the kept one. It is not
/// a [CartPricingEvent], so it asks for nothing and ends no pricing: the next
/// [CartPageOpened] or [CartPageRetried] prices the cart once, also when its
/// bill is `ready`.
final class CartBillOutdated extends CartPageEvent {
  const CartBillOutdated();
}
