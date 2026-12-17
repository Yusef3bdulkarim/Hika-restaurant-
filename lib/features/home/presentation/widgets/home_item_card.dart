import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_badge.dart';
import '../../../../core/widgets/hika_network_image.dart';
import '../../../menu/domain/entities/menu_item.dart';
import '../../../menu/domain/utils/menu_item_display.dart';
import '../../../menu/presentation/widgets/item_badge_labels.dart';

/// One item in a Home row, «الأكثر طلبا» or «جديدنا» (design `M3-08`): a 156
/// photo edge to edge, its badge on it but [rowBadge], [trailing] (the `+`) on
/// its bottom end corner, the name and the price at [now], with the old price
/// struck while a discount runs. The rows hold available items only, so there
/// is no sold out look.
///
/// Screen readers hear the card as one label; [trailing] stays its own node.
/// [onTap] (open the item page) takes taps on the whole card but [trailing].
class HomeItemCard extends StatelessWidget {
  const HomeItemCard({
    required this.item,
    required this.now,
    required this.rowBadge,
    this.trailing,
    this.onTap,
    @visibleForTesting this.cacheManager,
    super.key,
  });

  final MenuItem item;

  /// Decides the discounted price and the badge.
  final DateTime now;

  /// The badge the row title already says, left out of the card.
  final ItemBadge rowBadge;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Null = the package's default disk cache.
  final BaseCacheManager? cacheManager;

  static const size = 156.0;

  /// Off the radii scale, from the design.
  static const _photoRadius = 16.0;
  static const _badgeInset = HikaSpacing.sm;
  static const _photoGap = HikaSpacing.sm;
  static const _lineGap = 2.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    final price = item.priceAt(now);
    final money = l10n.money(price.price);
    final priceText = price.startsFrom ? l10n.menuStartsFrom(money) : money;
    final oldPrice = switch (price.oldPrice) {
      final old? => l10n.money(old),
      null => null,
    };
    final shown = item.badgeAt(now);
    final badge = shown == rowBadge ? null : shown;
    final badgeText = badge == null ? null : itemBadgeLabel(l10n, badge);
    final trailing = this.trailing;

    return Semantics(
      container: true,
      // Keeps [trailing] out of the label, as its own node.
      explicitChildNodes: true,
      label: [
        item.name,
        ?badgeText,
        priceText,
        if (oldPrice != null) l10n.menuOldPriceLabel(oldPrice),
      ].join('\n'),
      button: onTap != null,
      onTap: onTap,
      child: GestureDetector(
        // The tap action comes from the Semantics above.
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: size,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: _photoGap,
            children: [
              SizedBox.square(
                dimension: size,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ExcludeSemantics(
                        child: HikaNetworkImage.cover(
                          url: item.imageUrl,
                          name: item.name,
                          shape: const HikaImageRounded(_photoRadius),
                          cacheManager: cacheManager,
                        ),
                      ),
                    ),
                    if (badge != null && badgeText != null)
                      PositionedDirectional(
                        top: _badgeInset,
                        start: _badgeInset,
                        child: ExcludeSemantics(
                          child: HikaBadge(
                            label: badgeText,
                            tone: itemBadgeTone(badge),
                          ),
                        ),
                      ),
                    if (trailing != null)
                      PositionedDirectional(bottom: 0, end: 0, child: trailing),
                  ],
                ),
              ),
              ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: _lineGap,
                  children: [
                    Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodySemibold.copyWith(color: c.textPrimary),
                    ),
                    Wrap(
                      spacing: HikaSpacing.inline,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      children: [
                        Text(
                          priceText,
                          style: t.price.copyWith(
                            color: oldPrice == null
                                ? c.textPrimary
                                : c.positiveDeep,
                          ),
                        ),
                        if (oldPrice != null)
                          Text(
                            oldPrice,
                            style: t.caption.copyWith(
                              color: c.textSecondary,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
