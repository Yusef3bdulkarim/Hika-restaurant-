import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_badge.dart';
import '../../domain/entities/meal.dart';
import '../../domain/utils/meal_display.dart';
import 'meal_pick_labels.dart';

/// The top of the meal sheet (design `M4-13`): the name, the current picks
/// joined by « + » (M2), then the meal price with the struck old price and
/// «توفير N ج.م» when it has one. A meal out shows the neutral «نفدت اليوم»
/// badge next to its name and a muted price.
class MealInfoBlock extends StatelessWidget {
  const MealInfoBlock({
    required this.meal,
    required this.picks,
    this.isOut = false,
    super.key,
  });

  final Meal meal;

  /// The option picked in each slot, in slot order.
  final List<MealOption> picks;
  final bool isOut;

  /// Off the spacing scale, from the design.
  static const _priceTop = 10.0;
  static const _priceRunSpacing = 6.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    final oldPrice = meal.oldPrice;
    final saving = meal.saving;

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
                meal.name,
                style: t.h1.copyWith(color: c.textPrimary),
              ),
            ),
            if (isOut)
              HikaBadge(
                label: l10n.menuMealSoldOutToday,
                tone: HikaBadgeTone.neutral,
              ),
          ],
        ),
        if (picks.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: HikaSpacing.inline),
            child: Text(
              picks
                  .map((option) => mealPickText(l10n, option))
                  .reduce(l10n.mealPicksJoin),
              style: t.body.copyWith(color: c.textSecondary),
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: _priceTop),
          child: Wrap(
            spacing: HikaSpacing.md,
            runSpacing: _priceRunSpacing,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                l10n.money(meal.price),
                style: t.priceLarge.copyWith(
                  color: switch ((isOut, oldPrice)) {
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
              if (saving != null)
                HikaBadge(
                  label: l10n.menuMealSaving(l10n.money(saving)),
                  tone: HikaBadgeTone.positive,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
