import 'package:equatable/equatable.dart';

import '../../../../core/utils/search_text.dart';
import 'meal.dart';
import 'menu.dart';
import 'menu_item.dart';

/// A category whose name matches: shown as one «كل أصناف X» row.
/// [nameRanges] are in the original name.
final class CategoryHit extends Equatable {
  const CategoryHit({required this.category, required this.nameRanges});

  final MenuCategory category;
  final List<MatchRange> nameRanges;

  @override
  List<Object> get props => [category, nameRanges];
}

/// An item or meal that matches. Both kinds share the sold-out tail.
sealed class SearchHit extends Equatable {
  const SearchHit();
}

/// An item whose name matches. [nameRanges] are in the original name.
final class ItemHit extends SearchHit {
  const ItemHit({required this.item, required this.nameRanges});

  final MenuItem item;
  final List<MatchRange> nameRanges;

  @override
  List<Object> get props => [item, nameRanges];
}

/// A meal that matches in its name or its components. [componentRanges] has
/// one entry per `componentNames` entry, in the same order; empty where
/// that text has no match.
final class MealHit extends SearchHit {
  const MealHit({
    required this.meal,
    required this.nameRanges,
    required this.componentRanges,
  });

  final Meal meal;
  final List<MatchRange> nameRanges;
  final List<List<MatchRange>> componentRanges;

  @override
  List<Object> get props => [meal, nameRanges, componentRanges];
}

/// What a search found, in screen order (V6): [categories], available
/// [items], available [meals], then [soldOut] items and meals.
final class SearchResults extends Equatable {
  const SearchResults({
    required this.categories,
    required this.items,
    required this.meals,
    required this.soldOut,
  });

  static const empty = SearchResults(
    categories: [],
    items: [],
    meals: [],
    soldOut: [],
  );

  final List<CategoryHit> categories;
  final List<ItemHit> items;
  final List<MealHit> meals;
  final List<SearchHit> soldOut;

  bool get isEmpty =>
      categories.isEmpty && items.isEmpty && meals.isEmpty && soldOut.isEmpty;

  @override
  List<Object> get props => [categories, items, meals, soldOut];
}
