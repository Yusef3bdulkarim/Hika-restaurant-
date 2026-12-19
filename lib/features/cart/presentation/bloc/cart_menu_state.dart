part of 'cart_menu_bloc.dart';

final class CartMenuState extends Equatable {
  const CartMenuState({
    this.menu,
    this.bestSellers = const [],
    this.hasOffers = false,
  });

  /// Null while there is no menu to read: not loaded yet, or it failed.
  final Menu? menu;

  /// The best sellers of [menu] that are not sold out.
  final List<MenuItem> bestSellers;

  /// Whether the Offers page has something to show: a running code or a
  /// discounted item.
  final bool hasOffers;

  @override
  List<Object?> get props => [menu, bestSellers, hasOffers];
}
