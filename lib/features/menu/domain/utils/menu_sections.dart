import 'package:equatable/equatable.dart';

import '../entities/meal.dart';
import '../entities/menu.dart';
import '../entities/menu_item.dart';
import 'menu_item_display.dart';

/// One block of the Menu screen, with its own tab.
sealed class MenuSection extends Equatable {
  const MenuSection();
}

/// Every meal, sold out last, then the best sellers shown under the meals
/// with no tab of their own. [bestSellers] may be empty.
final class MealsSection extends MenuSection {
  const MealsSection(this.meals, this.bestSellers);

  final List<Meal> meals;

  /// Best seller items that are not sold out, in category order.
  final List<MenuItem> bestSellers;

  @override
  List<Object> get props => [meals, bestSellers];
}

/// Best seller items that are not sold out, in category order. Has its own
/// tab only when there are no meals; otherwise they sit in [MealsSection].
final class BestSellersSection extends MenuSection {
  const BestSellersSection(this.items);

  final List<MenuItem> items;

  @override
  List<Object> get props => [items];
}

/// One category with its items, sold out last. [items] is never empty.
final class CategorySection extends MenuSection {
  const CategorySection({required this.category, required this.items});

  final MenuCategory category;
  final List<MenuItem> items;

  bool get allSoldOut => items.every((i) => i.isSoldOut);

  @override
  List<Object> get props => [category, items];
}

/// Best seller items that are not sold out, in category order.
List<MenuItem> bestSellersOf(Menu menu) => [
  for (final category in menu.categories)
    ...category.items.where((i) => i.isBestSeller && !i.isSoldOut),
];

/// The sections in screen order: meals (with the best sellers under them),
/// then each category. With no meals the best sellers get their own section.
/// A section with nothing to show is left out.
List<MenuSection> menuSections(Menu menu) {
  final meals = [
    ...menu.meals.where((m) => !m.soldOut),
    ...menu.meals.where((m) => m.soldOut),
  ];
  final bestSellers = bestSellersOf(menu);
  return [
    if (meals.isNotEmpty)
      MealsSection(meals, bestSellers)
    else if (bestSellers.isNotEmpty)
      BestSellersSection(bestSellers),
    for (final category in menu.categories)
      if (category.items.isNotEmpty)
        CategorySection(category: category, items: soldOutLast(category.items)),
  ];
}
