import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/widgets/hika_badge.dart';
import '../../domain/utils/menu_item_display.dart';

/// The text of an item [badge], as the Menu row and the item page show it.
String itemBadgeLabel(AppLocalizations l10n, ItemBadge badge) =>
    switch (badge) {
      DiscountBadge(:final percent) => l10n.menuBadgeDiscount(percent),
      NewBadge() => l10n.menuBadgeNew,
      BestSellerBadge() => l10n.menuBadgeBestSeller,
    };

/// The color tone of an item [badge].
HikaBadgeTone itemBadgeTone(ItemBadge badge) => switch (badge) {
  DiscountBadge() => HikaBadgeTone.positive,
  BestSellerBadge() => HikaBadgeTone.brand,
  NewBadge() => HikaBadgeTone.neutral,
};
