part of 'cart_menu_bloc.dart';

final class CartMenuState extends Equatable {
  const CartMenuState({
    this.menu,
    this.bestSellers = const [],
    this.tiles = const [],
    this.offer,
    this.crossSell = const [],
  });

  /// Null while there is no menu to read: not loaded yet, or it failed.
  final Menu? menu;

  /// The best sellers of [menu] that are not sold out.
  final List<MenuItem> bestSellers;

  /// The category grid of [menu], the one Home shows.
  final List<MenuTile> tiles;

  /// The offer of the empty cart, null when there is none to show.
  final Offer? offer;

  /// The extras chosen for this visit that can still be offered, as they are
  /// in [menu] now.
  final List<MenuItem> crossSell;

  @override
  List<Object?> get props => [menu, bestSellers, tiles, offer, crossSell];
}
