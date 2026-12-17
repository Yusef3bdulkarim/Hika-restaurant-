import '../../../menu/domain/entities/menu.dart';
import '../../../menu/domain/utils/meal_display.dart';
import '../../../menu/domain/utils/menu_item_display.dart';
import '../entities/home_banner.dart';
import '../entities/home_content.dart';

/// The most banners Home shows (H8).
const _maxBanners = 5;

/// The banners to show at [now], in the given order. A banner is left out
/// when its target is missing or sold out, or when it opens the Offers page
/// and there is nothing on offer ([hasOffers] is false).
List<ShownBanner> buildBanners({
  required List<HomeBanner> banners,
  required Menu menu,
  required bool hasOffers,
  required DateTime now,
}) => banners
    .map(
      (banner) => switch (banner.target) {
        ItemBannerTarget(:final itemId) => _item(banner, menu, itemId, now),
        MealBannerTarget(:final mealId) => _meal(banner, menu, mealId),
        CategoryBannerTarget(:final categoryId) => _category(
          banner,
          menu,
          categoryId,
        ),
        OffersBannerTarget() => hasOffers ? _shown(banner) : null,
      },
    )
    .nonNulls
    .take(_maxBanners)
    .toList();

ShownBanner? _item(HomeBanner banner, Menu menu, String id, DateTime now) {
  final item = menu.itemById(id);
  if (item == null || item.isSoldOut) return null;
  return _shown(
    banner,
    targetImageUrl: item.imageUrl,
    badge: switch (item.badgeAt(now)) {
      BestSellerBadge() || null => null,
      final badge => badge,
    },
    price: item.priceAt(now),
  );
}

ShownBanner? _meal(HomeBanner banner, Menu menu, String id) {
  final meal = menu.mealById(id);
  if (meal == null || meal.isOut) return null;
  return _shown(
    banner,
    targetImageUrl: meal.imageUrl,
    price: (price: meal.price, oldPrice: meal.oldPrice, startsFrom: false),
  );
}

ShownBanner? _category(HomeBanner banner, Menu menu, String id) {
  final category = menu.categories.where((c) => c.id == id).firstOrNull;
  if (category == null || category.items.every((i) => i.isSoldOut)) return null;
  return _shown(banner, targetImageUrl: category.imageUrl);
}

ShownBanner _shown(
  HomeBanner banner, {
  String? targetImageUrl,
  ItemBadge? badge,
  PriceTag? price,
}) {
  final own = banner.imageUrl;
  return ShownBanner(
    id: banner.id,
    title: banner.title,
    target: banner.target,
    // A cleared field may be saved as blank, which is no photo either.
    imageUrl: own == null || own.trim().isEmpty ? targetImageUrl : own,
    badge: badge,
    price: price,
  );
}
