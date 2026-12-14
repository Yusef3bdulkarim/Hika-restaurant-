import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/meal.dart';
import 'similar_item_card.dart';

/// One meal in the «وجبات أخرى» row of a meal out (design `M4-13`): the
/// photo on a warm box, the name and the meal price, green when the meal
/// saves money. The whole card is one button: [onTap] (W5).
class OtherMealCard extends StatelessWidget {
  const OtherMealCard({required this.meal, required this.onTap, super.key});

  final Meal meal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SimilarCardFrame(
      name: meal.name,
      imageUrl: meal.imageUrl,
      priceText: AppLocalizations.of(context).money(meal.price),
      highlightPrice: meal.oldPrice != null,
      onTap: onTap,
    );
  }
}
