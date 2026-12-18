import '../../../../core/l10n/generated/app_localizations.dart';
import '../../domain/entities/meal.dart';
import '../../domain/entities/menu_item.dart';
import '../../domain/utils/meal_details_rules.dart';

/// The name of a size: «صغير», «متوسط», «كبير».
String sizeName(AppLocalizations l10n, SizeKey size) => switch (size) {
  SizeKey.small => l10n.itemSizeSmall,
  SizeKey.medium => l10n.itemSizeMedium,
  SizeKey.large => l10n.itemSizeLarge,
};

/// What a meal option reads as (M2, A8): the item name, plus its size name
/// when it has one, «بيتزا ميكس لحوم متوسط».
String mealPickText(AppLocalizations l10n, MealOption option) {
  final (:name, :size) = pickLabel(option);
  if (size == null) return name;
  return l10n.mealPickWithSize(name, sizeName(l10n, size));
}
