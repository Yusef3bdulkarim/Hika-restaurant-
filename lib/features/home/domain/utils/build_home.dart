import '../../../menu/domain/entities/menu.dart';
import '../../../menu/domain/utils/build_tiles.dart';
import '../../../menu/domain/utils/meal_display.dart';
import '../../../menu/domain/utils/menu_item_display.dart';
import '../../../menu/domain/utils/menu_sections.dart';
import '../../../offers/domain/entities/offers.dart';
import '../../../offers/domain/entities/promo_code.dart';
import '../../../offers/domain/utils/build_offers.dart';
import '../entities/home_banner.dart';
import '../entities/home_content.dart';
import 'build_banners.dart';

const _maxOffers = 5;

/// The whole Home page at [now]. Sold out items and meals are left out of
/// the rows; only a tile may be sold out.
HomeContent buildHome({
  required Menu menu,
  required List<HomeBanner> banners,
  required List<PromoCode> codes,
  required DateTime now,
}) {
  final offers = _availableOffers(menu, codes, now);
  return HomeContent(
    banners: buildBanners(
      banners: banners,
      menu: menu,
      hasOffers: offers.isNotEmpty,
      now: now,
    ),
    tiles: buildTiles(menu),
    bestSellers: bestSellersOf(menu),
    meals: [
      for (final meal in menu.meals)
        if (!meal.isOut) meal,
    ],
    newItems: [
      for (final category in menu.categories)
        ...category.items.where((i) => i.isNew && !i.isSoldOut),
    ],
    offers: offers.take(_maxOffers).toList(),
  );
}

/// The running offers that can be used now, soonest end first. `buildOffers`
/// sorts each group by end, and «ending soon» ends before the rest.
List<Offer> _availableOffers(Menu menu, List<PromoCode> codes, DateTime now) {
  final running = buildOffers(
    codes: codes,
    items: [for (final category in menu.categories) ...category.items],
    now: now,
    filter: OfferFilter.all,
  );
  return [
    for (final offer in [...running.endingSoon, ...running.all])
      if (switch (offer) {
        CodeOffer() => true,
        ItemOffer(:final item) => !item.isSoldOut,
      })
        offer,
  ];
}
