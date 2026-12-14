import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../domain/entities/meal_selection.dart';
import 'meal_pick_labels.dart';

/// Tells the user a default component was out and another free one was
/// picked in its place (design `M4-13` defaultout, W4, M4). A live region,
/// so a screen reader reads it when it shows.
class MealSwapNotice extends StatelessWidget {
  const MealSwapNotice({required this.swap, super.key});

  final MealSwap swap;

  /// Off the spacing scale, from the design.
  static const _minHeight = 52.0;
  static const _iconSize = 20.0;
  static const _gap = 10.0;
  static const _paddingH = 14.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: _minHeight),
        padding: const EdgeInsets.symmetric(
          horizontal: _paddingH,
          vertical: HikaSpacing.md,
        ),
        decoration: BoxDecoration(
          color: c.surfaceMuted,
          borderRadius: BorderRadius.circular(HikaRadii.md),
        ),
        child: Row(
          spacing: _gap,
          children: [
            HikaIcon(HikaIcons.info, size: _iconSize, color: c.textSecondary),
            Expanded(
              child: Text(
                l10n.mealSwapNotice(
                  mealPickText(l10n, swap.out),
                  mealPickText(l10n, swap.picked),
                ),
                style: context.textStyles.bodyStrong.copyWith(
                  color: c.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
