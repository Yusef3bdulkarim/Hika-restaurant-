part of 'cart_bloc.dart';

sealed class CartEvent extends Equatable {
  const CartEvent();

  @override
  List<Object?> get props => [];
}

/// The signed-in account changed. Null for a guest or an account that still
/// needs a phone: they have no cart.
final class CartUserChanged extends CartEvent {
  const CartUserChanged(this.uid);

  final String? uid;

  @override
  List<Object?> get props => [uid];
}

final class CartLineAdded extends CartEvent {
  const CartLineAdded(this.line);

  final CartLine line;

  @override
  List<Object?> get props => [line];
}

/// Below 1 removes the line, above the max is cut down.
final class CartLineQtyChanged extends CartEvent {
  const CartLineQtyChanged(this.key, this.qty);

  final String key;
  final int qty;

  @override
  List<Object?> get props => [key, qty];
}

/// Stored as given, not validated. Null or blank clears it.
final class CartPromoCodeSet extends CartEvent {
  const CartPromoCodeSet(this.code);

  final String? code;

  @override
  List<Object?> get props => [code];
}
