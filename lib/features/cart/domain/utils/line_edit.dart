import 'package:equatable/equatable.dart';

import '../../../menu/domain/entities/meal.dart';
import '../../../menu/domain/entities/menu.dart';
import '../../../menu/domain/entities/menu_item.dart';
import '../../../menu/domain/utils/meal_details_rules.dart';
import '../../../menu/domain/utils/menu_item_display.dart';
import '../entities/cart_line.dart';
import '../entities/cart_preview.dart';

/// What the customer can change so a line that is not billed can be ordered
/// (E2).
sealed class LineFix extends Equatable {
  const LineFix();
}

/// Only the size [out] is sold out: another size can be picked (P1).
final class ChangeSize extends LineFix {
  const ChangeSize(this.out);

  final SizeKey out;

  @override
  List<Object?> get props => [out];
}

/// The item [outItemId] picked for one slot of the meal is out.
final class ChangePart extends LineFix {
  const ChangePart(this.outItemId, this.slotName);

  final String outItemId;

  /// Null when the slot is not known, as when the menu is not loaded (E3).
  final String? slotName;

  @override
  List<Object?> get props => [outItemId, slotName];
}

/// Whether [line] can be opened to edit (P2, E2).
///
/// [menu] is null until it is loaded, then what the line holds decides (E3).
/// [status] is null until the server answers.
bool canEditLine(CartLine line, Menu? menu, LineStatus? status) =>
    switch (status) {
      null || LineOk() || LinePriceChanged() => switch (line) {
        ItemLine() => _itemHasEdit(line, menu),
        MealLine() => _mealHasEdit(line, menu),
      },
      LineSoldOut() || LineMealPartOut() => lineFix(line, menu, status) != null,
      LineRemoved() => false,
    };

/// The [LineFix] of [line], null when it needs none or can only be removed.
///
/// The server does not say that only the size is out: [menu] does (P1).
LineFix? lineFix(CartLine line, Menu? menu, LineStatus? status) =>
    switch ((status, line)) {
      (LineSoldOut(), final ItemLine line) => _sizeFix(line, menu),
      (LineMealPartOut(:final outItemId), final MealLine line) => _partFix(
        line,
        menu,
        outItemId,
      ),
      (LineSoldOut(), MealLine()) || (LineMealPartOut(), ItemLine()) => null,
      (null || LineOk() || LinePriceChanged() || LineRemoved(), _) => null,
    };

bool _itemHasEdit(ItemLine line, Menu? menu) {
  if (menu == null) {
    return line.size != null ||
        line.addonIds.isNotEmpty ||
        line.flavorCounts.isNotEmpty ||
        line.note != null;
  }
  final item = menu.itemById(line.itemId);
  if (item == null) return false;
  return item.sizes.length > 1 ||
      item.addons.isNotEmpty ||
      item.flavors != null ||
      line.note != null;
}

bool _mealHasEdit(MealLine line, Menu? menu) {
  if (menu == null) return true;
  final meal = menu.mealById(line.mealId);
  if (meal == null) return false;
  return line.note != null || meal.slots.any((slot) => !slot.fixed);
}

ChangeSize? _sizeFix(ItemLine line, Menu? menu) {
  final item = menu?.itemById(line.itemId);
  if (item == null || item.isSoldOut) return null;
  for (final size in item.sizes) {
    if (size.key == line.size && size.soldOut) return ChangeSize(size.key);
  }
  return null;
}

ChangePart? _partFix(MealLine line, Menu? menu, String outItemId) {
  if (menu == null) return ChangePart(outItemId, null);
  final meal = menu.mealById(line.mealId);
  if (meal == null) return null;
  return ChangePart(outItemId, _outSlot(line, menu, meal, outItemId)?.name);
}

/// The slot the meal page opens for [outItemId] (E4): the first one it was
/// swapped out of, else the first that holds it. Never a fixed slot.
MealSlot? _outSlot(MealLine line, Menu menu, Meal meal, String outItemId) {
  final swapped = {
    for (final swap in mealSelectionFromLine(menu, meal, line).swaps)
      swap.slotIndex,
  };
  final holders = [
    for (final (index, slot) in meal.slots.indexed)
      if (!slot.fixed && line.picks.elementAtOrNull(index)?.itemId == outItemId)
        (index: index, slot: slot),
  ];
  final out = holders.where((h) => swapped.contains(h.index)).firstOrNull;
  return (out ?? holders.firstOrNull)?.slot;
}
