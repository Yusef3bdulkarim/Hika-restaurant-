import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_badge.dart';
import '../../../../core/widgets/hika_network_image.dart';
import '../../domain/entities/menu_item.dart';
import '../../domain/utils/menu_item_display.dart';

/// One item in a Menu category (design `M4-11`): 96 thumb, name, one badge,
/// one line description and the price at [now]. A sold out item fades its
/// thumb and shows «نفد اليوم» in place of the price.
///
/// [trailing] (the `+` or the stepper) sits on the thumb's bottom end corner,
/// up to [HikaSpacing.md] past it; hidden when the item is sold out.
/// Screen readers hear the row as one label; [trailing] stays its own node.
/// [onTap] (open the item page) takes taps on the whole row but [trailing].
class MenuItemRow extends StatelessWidget {
  const MenuItemRow({
    required this.item,
    required this.now,
    this.trailing,
    this.onTap,
    super.key,
  });

  final MenuItem item;

  /// Decides the discount and the badge.
  final DateTime now;
  final Widget? trailing;
  final VoidCallback? onTap;

  static const thumbSize = 96.0;
  static const _thumbInset = 6.0;

  /// How far [trailing] may reach past the thumb; also the thumb to text gap.
  static const _overhang = HikaSpacing.md;
  static const _soldOutOpacity = 0.5;
  static const _lineGap = 2.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    final soldOut = item.isSoldOut;
    final price = item.priceAt(now);
    final badge = soldOut ? null : item.badgeAt(now);
    final trailing = soldOut ? null : this.trailing;

    final money = l10n.money(price.price);
    final priceText = price.startsFrom ? l10n.menuStartsFrom(money) : money;
    final oldPrice = price.oldPrice;
    final description = item.description;

    final label = [
      item.name,
      if (badge != null) _badgeLabel(l10n, badge),
      ?description,
      if (soldOut) l10n.menuSoldOutToday else priceText,
      if (!soldOut && oldPrice != null)
        l10n.menuOldPriceLabel(l10n.money(oldPrice)),
    ].join('\n');

    return Semantics(
      container: true,
      // Keeps [trailing] out of the label, as its own node.
      explicitChildNodes: true,
      label: label,
      button: onTap != null,
      onTap: onTap,
      child: GestureDetector(
        // The tap action comes from the Semantics above.
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            border: Border(bottom: BorderSide(color: c.border)),
          ),
          child: Padding(
            // The bottom padding gives way to the overhang under the thumb.
            padding: const EdgeInsetsDirectional.fromSTEB(
              HikaSpacing.lg,
              HikaSpacing.lg,
              HikaSpacing.lg,
              HikaSpacing.lg - _overhang,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _thumb(trailing),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: _overhang),
                    child: ExcludeSemantics(
                      child: _details(
                        context,
                        badge: badge,
                        priceText: priceText,
                        oldPrice: oldPrice,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The thumb in a box [_overhang] bigger on the end and bottom sides, so
  /// [trailing] can reach past the thumb and still get taps.
  Widget _thumb(Widget? trailing) {
    Widget image = HikaNetworkImage(
      url: item.imageUrl,
      name: item.name,
      inset: _thumbInset,
    );
    if (item.isSoldOut) image = Opacity(opacity: _soldOutOpacity, child: image);

    return SizedBox.square(
      dimension: thumbSize + _overhang,
      child: Stack(
        children: [
          PositionedDirectional(
            start: 0,
            top: 0,
            width: thumbSize,
            height: thumbSize,
            child: ExcludeSemantics(child: image),
          ),
          if (trailing != null)
            Align(alignment: AlignmentDirectional.bottomEnd, child: trailing),
        ],
      ),
    );
  }

  Widget _details(
    BuildContext context, {
    required ItemBadge? badge,
    required String priceText,
    required int? oldPrice,
  }) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    final soldOut = item.isSoldOut;
    final description = item.description;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: thumbSize),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: _lineGap,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: HikaSpacing.sm,
                children: [
                  Flexible(
                    child: Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.title.copyWith(
                        color: soldOut ? c.textSecondary : c.textPrimary,
                      ),
                    ),
                  ),
                  if (badge != null)
                    HikaBadge(
                      label: _badgeLabel(l10n, badge),
                      tone: _badgeTone(badge),
                    ),
                ],
              ),
              if (description != null)
                Text(
                  description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.caption.copyWith(color: c.textSecondary),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: HikaSpacing.xs),
            child: soldOut
                ? Text(
                    l10n.menuSoldOutToday,
                    style: t.labelStrong.copyWith(color: c.textSecondary),
                  )
                : Wrap(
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
                          l10n.money(oldPrice),
                          style: t.caption.copyWith(
                            color: c.textSecondary,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

String _badgeLabel(AppLocalizations l10n, ItemBadge badge) => switch (badge) {
  DiscountBadge(:final percent) => l10n.menuBadgeDiscount(percent),
  NewBadge() => l10n.menuBadgeNew,
  BestSellerBadge() => l10n.menuBadgeBestSeller,
};

HikaBadgeTone _badgeTone(ItemBadge badge) => switch (badge) {
  DiscountBadge() => HikaBadgeTone.positive,
  BestSellerBadge() => HikaBadgeTone.brand,
  NewBadge() => HikaBadgeTone.neutral,
};
