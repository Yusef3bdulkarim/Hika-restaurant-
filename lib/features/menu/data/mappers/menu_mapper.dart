import '../../domain/entities/meal.dart';
import '../../domain/entities/menu.dart';
import '../../domain/entities/menu_item.dart';
import '../models/meal_model.dart';
import '../models/menu_item_model.dart';

/// One Firestore doc: its id and its data map.
typedef MenuDoc = ({String id, Map<String, dynamic> data});

/// Builds the [Menu] from the docs of `menu_categories`, `menu_items` and
/// `combos`.
///
/// A doc that fails parsing is left out and the rest shows. An item whose
/// category is not on the menu is left out, and so is a category with no
/// items. Categories, items and meals sort by `order`, then `id`.
///
/// Meal options resolve against the items on the menu: an option whose item
/// is not there, or whose size does not match the item, is dropped. A meal
/// that loses a slot's default option is left out.
Menu toMenu({
  required List<MenuDoc> categories,
  required List<MenuDoc> items,
  required List<MenuDoc> meals,
}) {
  final categoryRows = _parseAll(categories, categoryFromJson);
  _sortByOrderThenId(categoryRows, (row) => row.order, (row) => row.id);

  final itemRowsByCategory = <String, List<({MenuItem item, int order})>>{};
  for (final row in _parseAll(items, menuItemFromJson)) {
    itemRowsByCategory.putIfAbsent(row.item.categoryId, () => []).add(row);
  }

  final menuCategories = <MenuCategory>[];
  for (final category in categoryRows) {
    final itemRows = itemRowsByCategory[category.id];
    if (itemRows == null) continue;
    _sortByOrderThenId(itemRows, (row) => row.order, (row) => row.item.id);
    menuCategories.add(
      MenuCategory(
        id: category.id,
        name: category.name,
        imageUrl: category.imageUrl,
        items: [for (final row in itemRows) row.item],
      ),
    );
  }

  final itemsById = {
    for (final category in menuCategories)
      for (final item in category.items) item.id: item,
  };

  final mealRows = _parseAll(meals, mealFromJson);
  _sortByOrderThenId(mealRows, (row) => row.order, (row) => row.id);

  return Menu(
    categories: menuCategories,
    meals: mealRows
        .map((row) => _resolveMeal(row, itemsById))
        .nonNulls
        .toList(),
  );
}

/// Parses every doc, leaving out the ones that fail.
List<T> _parseAll<T extends Object>(
  List<MenuDoc> docs,
  T Function(String id, Map<String, dynamic> json) parse,
) {
  final rows = <T>[];
  for (final doc in docs) {
    try {
      rows.add(parse(doc.id, doc.data));
    } on FormatException {
      continue;
    } on TypeError {
      continue;
    } on ArgumentError {
      continue;
    }
  }
  return rows;
}

void _sortByOrderThenId<T>(
  List<T> rows,
  int Function(T row) order,
  String Function(T row) id,
) {
  rows.sort((a, b) {
    final byOrder = order(a).compareTo(order(b));
    return byOrder != 0 ? byOrder : id(a).compareTo(id(b));
  });
}

Meal? _resolveMeal(MealRow row, Map<String, MenuItem> itemsById) {
  final slots = <MealSlot>[];
  for (final slotRow in row.slots) {
    final slot = _resolveSlot(slotRow, itemsById);
    if (slot == null) return null;
    slots.add(slot);
  }
  return Meal(
    id: row.id,
    name: row.name,
    imageUrl: row.imageUrl,
    price: row.price,
    oldPrice: row.oldPrice,
    soldOut: row.soldOut,
    slots: slots,
  );
}

/// Null when the default option is dropped (an emptied slot included).
MealSlot? _resolveSlot(MealSlotRow row, Map<String, MenuItem> itemsById) {
  final options = <MealOption>[];
  MealOption? defaultOption;
  for (final optionRow in row.options) {
    final option = _resolveOption(optionRow, itemsById);
    if (option == null) continue;
    options.add(option);
    if (optionRow.itemId == row.defaultItemId) defaultOption = option;
  }
  if (defaultOption == null) return null;
  return MealSlot(
    name: row.name,
    fixed: row.fixed,
    options: options,
    defaultOption: defaultOption,
  );
}

/// Null when the item is not on the menu, or the size does not match it: a
/// sized item needs one of its sizes, a fixed-price item needs none.
MealOption? _resolveOption(MealOptionRow row, Map<String, MenuItem> itemsById) {
  final item = itemsById[row.itemId];
  if (item == null) return null;

  final sizeKey = row.sizeKey;
  if (item.sizes.isEmpty) {
    if (sizeKey != null) return null;
    return MealOption(item: item, priceDiff: row.priceDiff);
  }
  if (sizeKey == null) return null;
  for (final size in item.sizes) {
    if (size.key == sizeKey) {
      return MealOption(item: item, size: size, priceDiff: row.priceDiff);
    }
  }
  return null;
}
