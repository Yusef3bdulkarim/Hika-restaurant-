import 'package:equatable/equatable.dart';

import '../../../menu/domain/entities/meal.dart';
import '../../../menu/domain/entities/menu_item.dart';
import '../../../menu/domain/entities/menu_tile.dart';
import '../../../menu/domain/utils/menu_item_display.dart';
import '../../../offers/domain/entities/offers.dart';
import 'home_banner.dart';

/// The blocks of the Home page in screen order. An empty list = no block.
final class HomeContent extends Equatable {
  const HomeContent({
    required this.banners,
    required this.tiles,
    required this.bestSellers,
    required this.meals,
    required this.newItems,
    required this.offers,
  });

  final List<ShownBanner> banners;
  final List<MenuTile> tiles;
  final List<MenuItem> bestSellers;
  final List<Meal> meals;

  /// «جديد»
  final List<MenuItem> newItems;
  final List<Offer> offers;

  @override
  List<Object> get props => [
    banners,
    tiles,
    bestSellers,
    meals,
    newItems,
    offers,
  ];
}

/// A banner ready for the screen: its target can be ordered now.
final class ShownBanner extends Equatable {
  const ShownBanner({
    required this.id,
    required this.title,
    required this.target,
    this.imageUrl,
    this.badge,
    this.price,
  });

  final String id;
  final String title;
  final BannerTarget target;

  /// The banner's own photo, else its target's. Null = the placeholder.
  final String? imageUrl;

  /// Items only, never a [BestSellerBadge].
  final ItemBadge? badge;

  /// Null for a category and for the Offers page.
  final PriceTag? price;

  @override
  List<Object?> get props => [id, title, target, imageUrl, badge, price];
}
