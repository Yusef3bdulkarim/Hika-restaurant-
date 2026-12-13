import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_badge.dart';
import '../../domain/entities/menu_item.dart';
import '../../domain/utils/menu_item_display.dart';
import 'item_badge_labels.dart';

/// The top of the item sheet (design `M4-12`): name with one badge, the
/// description and the price at [now] («يبدأ من» for several sizes, the old
/// price struck through while a discount runs). A sold out item shows the
/// «نفد اليوم» badge in place of its own and a muted price.
class ItemInfoBlock extends StatelessWidget {
  const ItemInfoBlock({
    required this.item,
    required this.now,
    this.soldOut = false,
    super.key,
  });

  final MenuItem item;

  /// Decides the discount and the badge.
  final DateTime now;
  final bool soldOut;

  /// Off the spacing scale, from the design.
  static const _priceTop = 10.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    final badge = soldOut ? null : item.badgeAt(now);
    final price = item.priceAt(now);
    final oldPrice = price.oldPrice;
    final description = item.description;
    final money = l10n.money(price.price);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: HikaSpacing.sm,
          runSpacing: HikaSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              header: true,
              child: Text(
                item.name,
                style: t.h1.copyWith(color: c.textPrimary),
              ),
            ),
            if (soldOut)
              HikaBadge(
                label: l10n.menuSoldOutToday,
                tone: HikaBadgeTone.neutral,
              )
            else if (badge != null)
              HikaBadge(
                label: itemBadgeLabel(l10n, badge),
                tone: itemBadgeTone(badge),
              ),
          ],
        ),
        if (description != null)
          Padding(
            padding: const EdgeInsets.only(top: HikaSpacing.inline),
            child: Text(
              description,
              style: t.body.copyWith(color: c.textSecondary),
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: _priceTop),
          child: Wrap(
            spacing: HikaSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              Text(
                price.startsFrom ? l10n.menuStartsFrom(money) : money,
                style: t.priceLarge.copyWith(
                  color: switch ((soldOut, oldPrice)) {
                    (true, _) => c.textSecondary,
                    (false, null) => c.textPrimary,
                    (false, _) => c.positiveDeep,
                  },
                ),
              ),
              if (oldPrice != null)
                Semantics(
                  label: l10n.menuOldPriceLabel(l10n.money(oldPrice)),
                  child: ExcludeSemantics(
                    child: Text(
                      l10n.money(oldPrice),
                      style: t.body.copyWith(
                        color: c.textSecondary,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
