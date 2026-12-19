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
