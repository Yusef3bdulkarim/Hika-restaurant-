import '../../../menu/domain/entities/item_selection.dart';
import '../../../menu/domain/entities/meal.dart';
import '../../../menu/domain/entities/meal_selection.dart';
import '../../../menu/domain/entities/menu.dart';
import '../../../menu/domain/entities/menu_item.dart';
import '../../../menu/domain/utils/item_pricing.dart';
import '../../../menu/domain/utils/meal_display.dart';
import '../../../menu/domain/utils/meal_pricing.dart';
import '../entities/cart.dart';
import '../entities/cart_line.dart';
import '../entities/cart_preview.dart';

/// One cart line at its live price. `offerSaving` is what the active discount
/// takes off one piece, also of a line that is not billed. Always 0 for a meal.
typedef PricedLine = ({
  String key,
  int qty,
  LineStatus status,
  int offerSaving,
});

/// The lines of [cart] priced from the live [menu] at [now], in cart order,
/// with the rules of the server (`functions/src/cart/price-item.ts` and
/// `price-meal.ts`).
///
/// [menu] is null until it is loaded: every line is then [LineOk] at the price
/// it has in the cart (B3).
List<PricedLine> priceLines(Cart cart, Menu? menu, DateTime now) => [
  for (final line in cart.lines) _priceLine(line, menu, now),
];

PricedLine _priceLine(CartLine line, Menu? menu, DateTime now) {
  final (status, offerSaving) = switch (line) {
    _ when menu == null => (LineOk(unitPrice: line.unitPrice), 0),
    ItemLine() => _priceItem(line, menu.itemById(line.itemId), now),
    MealLine() => (_mealStatus(line, menu.mealById(line.mealId)), 0),
  };
  return (
    key: line.key,
    qty: line.qty,
    status: status,
    offerSaving: offerSaving,
  );
}

/// The first match wins: removed, sold out, price changed, ok.
(LineStatus, int offerSaving) _priceItem(
  ItemLine line,
  MenuItem? item,
  DateTime now,
) {
  if (item == null || !_choicesFit(line, item)) return (const LineRemoved(), 0);

  final selection = ItemSelection(
    size: line.size,
    addonIds: line.addonIds.toSet(),
    flavorCounts: line.flavorCounts,
  );
  final live = unitPrice(item, selection, now);
  final isOut =
      item.soldOut ||
      item.sizes.any((size) => size.key == line.size && size.soldOut);
  return (
    isOut ? LineSoldOut(unitPrice: live) : _billedStatus(line, live),
    fullUnitPrice(item, selection) - live,
  );
}

/// Whether [item] still has every choice of [line], sold out or not, and the
/// flavors add up to its count exactly.
bool _choicesFit(ItemLine line, MenuItem item) {
  final sizeFits = item.sizes.isEmpty
      ? line.size == null
      : item.sizes.any((size) => size.key == line.size);
  final addonIds = {for (final addon in item.addons) addon.id};
  final flavorIds = {...?item.flavors?.options.map((flavor) => flavor.id)};
  final flavorTotal = line.flavorCounts.values.fold(0, (sum, n) => sum + n);
  return sizeFits &&
      line.addonIds.every(addonIds.contains) &&
      line.flavorCounts.keys.every(flavorIds.contains) &&
      flavorTotal == (item.flavors?.count ?? 0);
}

/// The first match wins: removed, sold out, part out, price changed, ok.
LineStatus _mealStatus(MealLine line, Meal? meal) {
  final picks = meal == null ? null : _pickedOptions(line, meal);
  if (meal == null || picks == null) return const LineRemoved();

  final live = mealUnitPrice(meal, MealSelection.from(picks: picks));
  if (meal.isOut) return LineSoldOut(unitPrice: live);
  for (final pick in picks) {
    if (pick.isOut) {
      return LineMealPartOut(unitPrice: live, outItemId: pick.item.id);
    }
  }
  return _billedStatus(line, live);
}

/// The live option of each pick, in slot order. Null when the picks do not fit
/// [meal]: not one per slot, or one that is not an option of its slot.
List<MealOption>? _pickedOptions(MealLine line, Meal meal) {
  if (line.picks.length != meal.slots.length) return null;
  final picked = <MealOption>[];
  for (final (index, slot) in meal.slots.indexed) {
    final MealPick(:itemId, :size) = line.picks[index];
    final option = slot.options
        .where((o) => o.item.id == itemId && o.size?.key == size)
        .firstOrNull;
    if (option == null) return null;
    picked.add(option);
  }
  return picked;
}

LineStatus _billedStatus(CartLine line, int live) => live == line.unitPrice
    ? LineOk(unitPrice: live)
    : LinePriceChanged(unitPrice: live, oldUnitPrice: line.unitPrice);
