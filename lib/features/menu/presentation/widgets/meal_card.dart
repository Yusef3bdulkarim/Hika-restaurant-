import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_badge.dart';
import '../../../../core/widgets/hika_network_image.dart';
import '../../domain/entities/meal.dart';
import '../../domain/utils/meal_display.dart';

/// One meal in the Menu «الوجبات» carousel (design `M4-11`): a 280 card with
/// the photo band, «توفير» on it, the name, the components joined with «و»
/// and the price with the struck old price. A meal out (`isOut`, the same
/// rule as the meal page, M3) fades its photo and shows «نفدت اليوم» in
/// place of the price.
///
/// [trailing] (the `+`) sits on the photo's bottom end corner; hidden when
/// the meal is sold out. Screen readers hear the card as one label;
/// [trailing] stays its own node. [onTap] (open the meal page) takes taps on
/// the whole card but [trailing].
class MealCard extends StatelessWidget {
  const MealCard({required this.meal, this.trailing, this.onTap, super.key});

  final Meal meal;
  final Widget? trailing;
  final VoidCallback? onTap;

  static const width = 280.0;
  static const photoHeight = 132.0;
  static const _photoInset = 10.0;
  static const _badgeInset = 10.0;
  static const _trailingInset = 4.0;
  static const _soldOutOpacity = 0.5;
  static const _lineGap = 2.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    final soldOut = meal.isOut;
    final saving = soldOut ? null : meal.saving;
    final oldPrice = meal.oldPrice;
    final price = l10n.money(meal.price);
    final names = meal.componentNames;
    final components = names.isEmpty
        ? null
        : names.reduce(l10n.menuMealComponentsJoin);

    final label = [
      meal.name,
      if (saving != null) l10n.menuMealSaving(l10n.money(saving)),
      ?components,
      if (soldOut) l10n.menuMealSoldOutToday else price,
      if (!soldOut && oldPrice != null)
        l10n.menuOldPriceLabel(l10n.money(oldPrice)),
    ].join('\n');

    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(HikaRadii.lg)),
    );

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
        child: Container(
          width: width,
          clipBehavior: Clip.antiAlias,
          decoration: ShapeDecoration(color: c.surface, shape: shape),
          // The border on top, over the photo's edge.
          foregroundDecoration: ShapeDecoration(
            shape: shape.copyWith(side: BorderSide(color: c.border)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _photo(context, saving: saving),
              ExcludeSemantics(
                child: _details(
                  context,
                  components: components,
                  price: price,
                  oldPrice: oldPrice,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _photo(BuildContext context, {required int? saving}) {
    final l10n = AppLocalizations.of(context);
    final trailing = meal.isOut ? null : this.trailing;

    Widget image = HikaNetworkImage(
      url: meal.imageUrl,
      name: meal.name,
      shape: const HikaImageRounded(0),
      inset: _photoInset,
    );
    if (meal.isOut) image = Opacity(opacity: _soldOutOpacity, child: image);

    return SizedBox(
      height: photoHeight,
      child: Stack(
        children: [
          Positioned.fill(child: ExcludeSemantics(child: image)),
          if (saving != null)
            PositionedDirectional(
              top: _badgeInset,
              end: _badgeInset,
              child: ExcludeSemantics(
                child: HikaBadge(
                  label: l10n.menuMealSaving(l10n.money(saving)),
                  tone: HikaBadgeTone.positive,
                ),
              ),
            ),
          if (trailing != null)
            PositionedDirectional(
              bottom: _trailingInset,
              end: _trailingInset,
              child: trailing,
            ),
        ],
      ),
    );
  }

  Widget _details(
    BuildContext context, {
    required String? components,
    required String price,
    required int? oldPrice,
  }) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    final soldOut = meal.isOut;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        HikaSpacing.md,
        HikaSpacing.sm,
        HikaSpacing.md,
        HikaSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: _lineGap,
        children: [
          Text(
            meal.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.title.copyWith(
              color: soldOut ? c.textSecondary : c.textPrimary,
            ),
          ),
          if (components != null)
            Text(
              components,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.caption.copyWith(color: c.textSecondary),
            ),
          Padding(
            padding: const EdgeInsets.only(top: HikaSpacing.xs),
            child: soldOut
                ? Text(
                    l10n.menuMealSoldOutToday,
                    style: t.labelStrong.copyWith(color: c.textSecondary),
                  )
                : Wrap(
                    spacing: HikaSpacing.inline,
                    crossAxisAlignment: WrapCrossAlignment.end,
                    children: [
                      Text(
                        price,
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
