import '../../../menu/domain/entities/menu.dart';
import '../../../menu/domain/entities/menu_item.dart';
import '../entities/cart_line.dart';

/// What a cart line shows from the live menu: its photo and its choices (S9).
typedef LineDetails = ({
  String? imageUrl,
  SizeKey? size,
  List<({String name, int count})> flavors,
  List<String> addons,
  List<({String name, SizeKey? size})> picks,
});

/// The [LineDetails] of [line] in [menu], which is null until it is loaded.
///
/// A choice the menu does not know is left out. The size is kept without the
/// item, and is null when the item has only one.
LineDetails lineDetails(CartLine line, Menu? menu) => switch (line) {
  ItemLine() => _itemDetails(line, menu?.itemById(line.itemId)),
  MealLine() => _mealDetails(line, menu),
};

LineDetails _itemDetails(ItemLine line, MenuItem? item) => (
  imageUrl: item?.imageUrl,
  size: item == null || item.sizes.length > 1 ? line.size : null,
  flavors: [
    for (final option in item?.flavors?.options ?? const <FlavorOption>[])
      if (line.flavorCounts[option.id] case final count?)
        (name: option.name, count: count),
  ],
  addons: [
    for (final addon in item?.addons ?? const <Addon>[])
      if (line.addonIds.contains(addon.id)) addon.name,
  ],
  picks: const [],
);

LineDetails _mealDetails(MealLine line, Menu? menu) => (
  imageUrl: menu?.mealById(line.mealId)?.imageUrl,
  size: null,
  flavors: const [],
  addons: const [],
  picks: [
    for (final pick in line.picks)
      if (menu?.itemById(pick.itemId) case final item?)
        (name: item.name, size: pick.size),
  ],
);
