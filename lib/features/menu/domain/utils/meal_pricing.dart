import '../../../cart/domain/entities/cart_line.dart';
import '../entities/meal.dart';
import '../entities/meal_selection.dart';
import 'meal_display.dart';

/// Price of one meal: the meal price plus the price difference of every
/// pick. No item discount applies inside a meal.
int mealUnitPrice(Meal meal, MealSelection selection) =>
    selection.picks.fold(meal.price, (sum, pick) => sum + pick.priceDiff);

/// [mealUnitPrice] times the selection's qty.
int mealTotalPrice(Meal meal, MealSelection selection) =>
    mealUnitPrice(meal, selection) * selection.qty;

/// The cart line for [selection]: the meal name, one pick per slot in slot
/// order, the note, the qty and [mealUnitPrice].
///
/// Throws [StateError] when the meal is out, or when the picks do not fit
/// it: not one per slot, or a pick that is not an available option of its
/// slot.
MealLine toMealLine(Meal meal, MealSelection selection) {
  if (meal.isOut) {
    throw StateError('meal ${meal.id} is out');
  }
  if (!_picksFit(meal, selection)) {
    throw StateError('picks do not fit meal ${meal.id}');
  }
  return MealLine(
    mealId: meal.id,
    name: meal.name,
    picks: [
      for (final pick in selection.picks)
        MealPick(itemId: pick.item.id, size: pick.size?.key),
    ],
    qty: selection.qty,
    unitPrice: mealUnitPrice(meal, selection),
    note: selection.note,
  );
}

bool _picksFit(Meal meal, MealSelection selection) {
  final picks = selection.picks;
  if (picks.length != meal.slots.length) return false;
  for (final (index, slot) in meal.slots.indexed) {
    if (!slot.availableOptions.contains(picks[index])) return false;
  }
  return true;
}
