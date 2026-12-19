import 'package:flutter/widgets.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../domain/entities/meal_selection.dart';
import 'meal_pick_labels.dart';
import 'swap_notice.dart';

/// The [SwapNotice] of a default component that was out, with another free
/// one picked in its place (design `M4-13` defaultout, W4, M4).
class MealSwapNotice extends StatelessWidget {
  const MealSwapNotice({required this.swap, super.key});

  final MealSwap swap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SwapNotice(
      text: l10n.mealSwapNotice(
        mealPickText(l10n, swap.out),
        mealPickText(l10n, swap.picked),
      ),
    );
  }
}
