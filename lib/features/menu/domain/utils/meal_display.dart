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
}
