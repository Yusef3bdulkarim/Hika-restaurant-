part of 'cart_page_bloc.dart';

sealed class CartPageEvent extends Equatable {
  const CartPageEvent();

  @override
  List<Object?> get props => [];
}

/// What can change the bill on the page. The page sends these only while it
/// is the visible one.
sealed class CartPricingEvent extends CartPageEvent {
  const CartPricingEvent();
}

/// The page is shown, for the first time or again.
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

/// The cart or its account changed while the page is shown.
final class CartPageCartChanged extends CartPricingEvent {
  const CartPageCartChanged({required this.uid, required this.cart});

  final String? uid;
  final Cart cart;

  @override
  List<Object?> get props => [uid, cart];
}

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
