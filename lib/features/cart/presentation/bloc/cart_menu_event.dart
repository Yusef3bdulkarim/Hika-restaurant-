part of 'cart_menu_bloc.dart';

sealed class CartMenuEvent extends Equatable {
  const CartMenuEvent();

  @override
  List<Object?> get props => [];
}

/// Starts following the live menu and the live codes.
final class CartMenuStarted extends CartMenuEvent {
  const CartMenuStarted();
}

/// The cart opened with lines: chooses the extras of this visit, the ones not
/// in [cart]. With no menu yet they are chosen when the first one arrives.
final class CartCrossSellRequested extends CartMenuEvent {
  const CartCrossSellRequested(this.cart);

  final Cart cart;

  @override
  List<Object?> get props => [cart];
}
