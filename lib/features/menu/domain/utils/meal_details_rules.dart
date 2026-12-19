import '../../../cart/domain/entities/cart_line.dart';
import '../entities/meal.dart';
import '../entities/meal_selection.dart';
import '../entities/menu.dart';
import '../entities/menu_item.dart';
import 'meal_display.dart';

/// The most other meals the meal page shows (A12).
const maxOtherMeals = 3;

/// Keeps [selection] valid for [meal] after a live menu change (A6).
///
/// Each pick is found again in its slot by item id and size: found and not
/// out → the live option (a changed price difference is taken from it) ·
/// gone or out → the slot's pick from [initialMealSelection], with a
/// [MealSwap] from the old pick. Picks past the last slot are dropped and a
/// slot with no pick gets its [initialMealSelection] pick and swap. A meal
/// that is out gets every default and no swaps. The note and qty stay.
///
/// The swaps are only the ones this change made. Nothing to change gives the
/// same [selection] back.
({MealSelection selection, List<MealSwap> swaps}) reconcileMeal(
  Meal meal,
  MealSelection selection,
) {
  final initial = initialMealSelection(meal);
  if (meal.isOut) {
    return (
      selection: _keep(selection, initial.selection.picks),
      swaps: const [],
    );
  }
  final picks = <MealOption>[];
  final swaps = <MealSwap>[];
  for (final (index, slot) in meal.slots.indexed) {
    final fallback = initial.selection.picks[index];
    if (index >= selection.picks.length) {
      picks.add(fallback);
      swaps.addAll(initial.swaps.where((s) => s.slotIndex == index));
      continue;
    }
    final old = selection.picks[index];
    final live = _find(slot, old);
    if (live != null && !live.isOut) {
      picks.add(live);
      continue;
    }
    picks.add(fallback);
    swaps.add(MealSwap(slotIndex: index, out: old, picked: fallback));
  }
  return (selection: _keep(selection, picks), swaps: List.unmodifiable(swaps));
}

/// The selection the meal page opens with to edit [line], kept valid for
/// [meal] by [reconcileMeal] (E5, E7).
///
/// A pick that left its slot is named from [menu] for its [MealSwap]. One
/// that left the menu too, by item id and size, gets the slot's pick from
/// [initialMealSelection] with no swap.
({MealSelection selection, List<MealSwap> swaps}) mealSelectionFromLine(
  Menu menu,
  Meal meal,
  MealLine line,
) {
  final initial = initialMealSelection(meal).selection.picks;
  final picks = [
    for (final (index, pick) in line.picks.take(meal.slots.length).indexed)
      switch (_fromMenu(menu, pick)) {
        final option? => _find(meal.slots[index], option) ?? option,
        null => initial[index],
      },
  ];
  return reconcileMeal(
    meal,
    MealSelection.from(picks: picks, note: line.note ?? '', qty: line.qty),
  );
}

/// The slot of [meal] to change when [outItemId], a part of [line], is out
/// (E4): the first of its slots in [swaps], else the first that holds it, as
/// when the live menu does not know yet that the part is out. Null when no slot
/// that can change holds it.
///
/// [swaps] are the ones of [mealSelectionFromLine] for the same [line].
int? outSlotIndex(
  Meal meal,
  MealLine line,
  List<MealSwap> swaps,
  String outItemId,
) {
  final swapped = {for (final swap in swaps) swap.slotIndex};
  final holders = [
    for (final (index, slot) in meal.slots.indexed)
      if (!slot.fixed && line.picks.elementAtOrNull(index)?.itemId == outItemId)
        index,
  ];
  return holders.where(swapped.contains).firstOrNull ?? holders.firstOrNull;
}

/// The parts of a pick's label (M2, A8): the item name, and the size key
/// when the option has a size (the page maps it to its word).
({String name, SizeKey? size}) pickLabel(MealOption option) =>
    (name: option.item.name, size: option.size?.key);

/// Up to [maxOtherMeals] meals of [menu] that are not out, in menu order,
/// without [meal] itself (A12). Empty when there are none.
List<Meal> otherMeals(Menu menu, Meal meal) => menu.meals
    .where((m) => m.id != meal.id && !m.isOut)
    .take(maxOtherMeals)
    .toList();

MealOption? _find(MealSlot slot, MealOption pick) {
  for (final option in slot.options) {
    if (option.item.id == pick.item.id && option.size?.key == pick.size?.key) {
      return option;
    }
  }
  return null;
}

/// [pick] as an option with no price difference. Null when its item is not on
/// [menu], or its size does not match the item.
MealOption? _fromMenu(Menu menu, MealPick pick) {
  final item = menu.itemById(pick.itemId);
  if (item == null) return null;
  final size = item.sizes.where((s) => s.key == pick.size).firstOrNull;
  final fits = item.sizes.isEmpty ? pick.size == null : size != null;
  return fits ? MealOption(item: item, size: size, priceDiff: 0) : null;
}

/// [selection] with [picks], or [selection] itself when nothing changed.
MealSelection _keep(MealSelection selection, List<MealOption> picks) {
  final next = MealSelection.from(
    picks: picks,
    note: selection.note,
    qty: selection.qty,
  );
  return next == selection ? selection : next;
}
