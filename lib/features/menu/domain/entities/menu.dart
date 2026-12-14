import 'package:equatable/equatable.dart';

import 'meal.dart';
import 'menu_item.dart';

final class MenuCategory extends Equatable {
  const MenuCategory({
    required this.id,
    required this.name,
    required this.items,
    this.imageUrl,
  });

  final String id;
  final String name;
  final String? imageUrl;
  final List<MenuItem> items;

  @override
  List<Object?> get props => [id, name, imageUrl, items];
}

/// The whole live menu: categories (each with its items) and meals,
/// both already sorted for display.
final class Menu extends Equatable {
  const Menu({required this.categories, required this.meals});

  final List<MenuCategory> categories;
  final List<Meal> meals;

  bool get isEmpty => categories.isEmpty && meals.isEmpty;

  MenuItem? itemById(String id) {
    for (final category in categories) {
      for (final item in category.items) {
        if (item.id == id) return item;
      }
    }
    return null;
  }

  Meal? mealById(String id) {
    for (final meal in meals) {
      if (meal.id == id) return meal;
    }
    return null;
  }

  @override
  List<Object> get props => [categories, meals];
}
