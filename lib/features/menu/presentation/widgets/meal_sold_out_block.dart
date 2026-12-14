import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../domain/entities/meal.dart';
import 'other_meal_card.dart';
import 'sold_out_line.dart';

/// What a meal out shows under its info block (design `M4-13` mealout): the
/// line «نفدت اليوم وتعود غدا», then «وجبات أخرى» with one card per meal of
/// [others] (A12, at most 3). No row when [others] is empty.
class MealSoldOutBlock extends StatelessWidget {
  const MealSoldOutBlock({
    required this.others,
    required this.onOtherTap,
    super.key,
  });

  final List<Meal> others;
  final ValueChanged<Meal> onOtherTap;

  /// The row keeps this many slots, so one or two cards keep their width.
  static const _slots = 3;

  // Off the spacing scale, from the design.
  static const _sectionGap = 28.0;
  static const _titleMinHeight = 28.0;
  static const _cardGap = 10.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: HikaSpacing.lg),
          child: SoldOutLine(text: l10n.mealSoldOutLine),
        ),
        if (others.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: _sectionGap),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: HikaSpacing.md,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: _titleMinHeight),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Semantics(
                      header: true,
                      child: Text(
                        l10n.mealOthersTitle,
                        style: t.h3.copyWith(color: c.textPrimary),
                      ),
                    ),
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: _cardGap,
                  children: [
                    for (var i = 0; i < _slots; i++)
                      Expanded(
                        child: i < others.length
                            ? OtherMealCard(
                                meal: others[i],
                                onTap: () => onOtherTap(others[i]),
                              )
                            : const SizedBox.shrink(),
                      ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}
