import '../../../../core/utils/search_text.dart';
import '../entities/meal.dart';
import '../entities/menu.dart';
import '../entities/search_results.dart';
import 'meal_display.dart';
import 'menu_item_display.dart';

/// The shortest normalized query that searches (assumption 2).
const minSearchLength = 2;

/// Searches [menu] for [query] (assumptions 2-4, S2 S3). Under
/// [minSearchLength] normalized chars → [SearchResults.empty].
///
/// Every query word must appear (S2). A category matches on its name only
/// and only when it has items. An item matches on its name. A meal matches
/// when each word is in its name or in one of its component names.
/// Names where a query word starts a name word come first (S3), menu order
/// inside each group. Sold-out items, then out meals, go to the tail.
SearchResults searchMenu(Menu menu, String query) {
  final normalized = normalizeSearch(query).text;
  if (normalized.length < minSearchLength) return SearchResults.empty;
  final words = normalized.split(' ');

  final categories = <CategoryHit>[];
  final items = <_Ranked<ItemHit>>[];
  final soldOutItems = <_Ranked<ItemHit>>[];
  for (final category in menu.categories) {
    if (category.items.isEmpty) continue;
    final nameMatch = matchWords(category.name, words);
    if (nameMatch != null) {
      categories.add(
        CategoryHit(category: category, nameRanges: nameMatch.ranges),
      );
    }
    for (final item in category.items) {
      final match = matchWords(item.name, words);
      if (match == null) continue;
      final hit = (
        hit: ItemHit(item: item, nameRanges: match.ranges),
        startsWord: match.startsWord,
      );
      (item.isSoldOut ? soldOutItems : items).add(hit);
    }
  }

  final meals = <_Ranked<MealHit>>[];
  final outMeals = <_Ranked<MealHit>>[];
  for (final meal in menu.meals) {
    final hit = _mealHit(meal, words);
    if (hit == null) continue;
    (meal.isOut ? outMeals : meals).add(hit);
  }

  return SearchResults(
    categories: categories,
    items: _startsFirst(items),
    meals: _startsFirst(meals),
    soldOut: [..._startsFirst(soldOutItems), ..._startsFirst(outMeals)],
  );
}

typedef _Ranked<T> = ({T hit, bool startsWord});

/// Each text (name, then components) matches the words it holds; the meal
/// matches when every word is held by at least one text.
_Ranked<MealHit>? _mealHit(Meal meal, List<String> words) {
  final texts = [meal.name, ...meal.componentNames];
  final ranges = <List<MatchRange>>[];
  final found = <String>{};
  var startsWord = false;
  for (final text in texts) {
    final normalized = normalizeSearch(text).text;
    final held = [
      for (final word in words)
        if (normalized.contains(word)) word,
    ];
    final match = held.isEmpty ? null : matchWords(text, held);
    ranges.add(match?.ranges ?? const []);
    if (match == null) continue;
    found.addAll(held);
    startsWord = startsWord || match.startsWord;
  }
  if (!words.every(found.contains)) return null;
  return (
    hit: MealHit(
      meal: meal,
      nameRanges: ranges.first,
      componentRanges: ranges.sublist(1),
    ),
    startsWord: startsWord,
  );
}

List<T> _startsFirst<T>(List<_Ranked<T>> ranked) => [
  for (final r in ranked)
    if (r.startsWord) r.hit,
  for (final r in ranked)
    if (!r.startsWord) r.hit,
];
