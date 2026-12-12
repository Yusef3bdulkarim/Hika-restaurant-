import 'package:equatable/equatable.dart';

import '../entities/meal.dart';
import '../entities/menu.dart';
import '../entities/menu_item.dart';
import 'menu_item_display.dart';

/// One block of the Menu screen, with its own tab.
sealed class MenuSection extends Equatable {
  const MenuSection();
}

/// Every meal, sold out last.
final class MealsSection extends MenuSection {
  const MealsSection(this.meals);

  final List<Meal> meals;

  @override
  List<Object> get props => [meals];
}

/// Best seller items that are not sold out, in category order.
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

/// The sections in screen order: meals, best sellers, then each category.
/// A section with nothing to show is left out.
List<MenuSection> menuSections(Menu menu) {
  final meals = [
    ...menu.meals.where((m) => !m.soldOut),
    ...menu.meals.where((m) => m.soldOut),
  ];
  final bestSellers = [
    for (final category in menu.categories)
      ...category.items.where((i) => i.isBestSeller && !i.isSoldOut),
  ];
  return [
    if (meals.isNotEmpty) MealsSection(meals),
    if (bestSellers.isNotEmpty) BestSellersSection(bestSellers),
    for (final category in menu.categories)
      if (category.items.isNotEmpty)
        CategorySection(category: category, items: soldOutLast(category.items)),
  ];
}
