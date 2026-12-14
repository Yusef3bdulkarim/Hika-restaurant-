import '../entities/meal.dart';

extension MealDisplay on Meal {
  /// The item name of each slot's default option, in slot order: the line
  /// under the meal name on a card (sizes left out).
  List<String> get componentNames => [
    for (final slot in slots) slot.defaultOption.item.name,
  ];

  /// What the meal saves against [oldPrice], or null with no old price.
  int? get saving {
    final old = oldPrice;
    return old == null ? null : old - price;
  }

  /// Out for the day: the [soldOut] flag, or a slot with no free option
  /// left. A slot with only paid options left counts as out, so the meal
  /// never costs more than its shown price by itself.
  bool get isOut =>
      soldOut ||
      slots.any((slot) => !slot.availableOptions.any((o) => o.priceDiff == 0));
}

extension MealSlotDisplay on MealSlot {
  /// The options that are not out, in data order.
  List<MealOption> get availableOptions => [
    for (final option in options)
      if (!option.isOut) option,
  ];
}

extension MealOptionDisplay on MealOption {
  /// Out when its item is sold out, or its size is.
  bool get isOut => item.soldOut || size?.soldOut == true;
}
