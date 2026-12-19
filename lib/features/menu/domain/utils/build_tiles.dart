import '../entities/meal.dart';
import '../entities/menu.dart';
import '../entities/menu_tile.dart';
import 'meal_display.dart';
import 'menu_item_display.dart';

/// The full grid, 4 × 2 (N4).
const _maxTiles = 8;

/// The category grid: the meals, the first categories that have items, then
/// the whole menu. With no meals one more category takes their place.
List<MenuTile> buildTiles(Menu menu) {
  final first = [
    if (menu.meals.isNotEmpty) _mealsTile(menu.meals),
    for (final category in menu.categories)
      if (category.items.isNotEmpty)
        CategoryTile(
          categoryId: category.id,
          name: category.name,
          imageUrl: category.imageUrl,
          soldOut: category.items.every((i) => i.isSoldOut),
        ),
  ];
  return [...first.take(_maxTiles - 1), const AllMenuTile()];
}

/// The photo of the first available meal, or of the first one when every
/// meal is out.
MealsTile _mealsTile(List<Meal> meals) {
  final available = meals.where((m) => !m.isOut).firstOrNull;
  return MealsTile(
    imageUrl: (available ?? meals.first).imageUrl,
    soldOut: available == null,
  );
}
