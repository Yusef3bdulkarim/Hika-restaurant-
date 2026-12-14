import 'package:equatable/equatable.dart';

import '../../../cart/domain/entities/cart_line.dart';
import '../utils/meal_display.dart';
import 'item_selection.dart';
import 'meal.dart';

/// What the user picked on the meal page. Every change gives a new value.
final class MealSelection extends Equatable {
  /// A selection from outside, such as a cart line to edit (E5). [picks] are
  /// kept as given, one per slot in slot order: the caller makes them valid
  /// for the live meal. [note] is cut to [maxNoteLength] and [qty] is kept
  /// within 1 to [maxLineQty].
  factory MealSelection.from({
    required List<MealOption> picks,
    String note = '',
    int qty = 1,
  }) => MealSelection._(
    picks: List.unmodifiable(picks),
    note: _cut(note),
    qty: qty.clamp(1, maxLineQty),
  );

  const MealSelection._({
    required this.picks,
    required this.note,
    required this.qty,
  });

  /// The option picked in each slot, in slot order.
  final List<MealOption> picks;
  final String note;
  final int qty;

  /// Picks [option] in slot [slotIndex] of [meal] when the slot is not fixed
  /// and [option] is one of its available options, else the same selection.
  MealSelection withPick(Meal meal, int slotIndex, MealOption option) {
    if (slotIndex < 0 ||
        slotIndex >= meal.slots.length ||
        slotIndex >= picks.length) {
      return this;
    }
    final slot = meal.slots[slotIndex];
    if (slot.fixed || !slot.availableOptions.contains(option)) return this;
    return _copy(picks: [...picks]..[slotIndex] = option);
  }

  /// A copy with [note], cut to [maxNoteLength].
  MealSelection withNote(String note) => _copy(note: note);

  /// A copy with [qty], kept within 1 to [maxLineQty].
  MealSelection withQty(int qty) => _copy(qty: qty);

  MealSelection _copy({List<MealOption>? picks, String? note, int? qty}) =>
      MealSelection.from(
        picks: picks ?? this.picks,
        note: note ?? this.note,
        qty: qty ?? this.qty,
      );

  /// Cuts by code points, so an emoji is never split in half.
  static String _cut(String note) {
    final runes = note.runes;
    return runes.length <= maxNoteLength
        ? note
        : String.fromCharCodes(runes.take(maxNoteLength));
  }

  @override
  List<Object> get props => [picks, note, qty];
}

/// A slot whose default was out, so another option was picked for it.
final class MealSwap extends Equatable {
  const MealSwap({
    required this.slotIndex,
    required this.out,
    required this.picked,
  });

  final int slotIndex;
  final MealOption out;
  final MealOption picked;

  @override
  List<Object> get props => [slotIndex, out, picked];
}

/// The selection the meal page opens with: each slot's default, or, when the
/// default is out, the first available free option in data order, with a
/// [MealSwap] for it. A meal that is out keeps every default and has no
/// swaps (its page shows the defaults, read only). Qty 1, no note.
({MealSelection selection, List<MealSwap> swaps}) initialMealSelection(
  Meal meal,
) {
  final defaults = [for (final slot in meal.slots) slot.defaultOption];
  if (meal.isOut) {
    return (selection: MealSelection.from(picks: defaults), swaps: const []);
  }
  final picks = <MealOption>[];
  final swaps = <MealSwap>[];
  for (final (index, slot) in meal.slots.indexed) {
    final byDefault = slot.defaultOption;
    if (!byDefault.isOut) {
      picks.add(byDefault);
      continue;
    }
    // Not out, so every slot has an available free option (MealDisplay.isOut).
    final picked = slot.availableOptions.firstWhere((o) => o.priceDiff == 0);
    picks.add(picked);
    swaps.add(MealSwap(slotIndex: index, out: byDefault, picked: picked));
  }
  return (
    selection: MealSelection.from(picks: picks),
    swaps: List.unmodifiable(swaps),
  );
}
