import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/utils/meal_display.dart';

MenuItem _item(String id, String name) => MenuItem(
  id: id,
  categoryId: 'cat',
  name: name,
  price: 50,
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

MealSlot _slot(List<MenuItem> items, {int defaultAt = 0}) {
  final options = [
    for (final item in items) MealOption(item: item, priceDiff: 0),
  ];
  return MealSlot(
    name: 'slot',
    fixed: options.length == 1,
    options: options,
    defaultOption: options[defaultAt],
  );
}

Meal _meal({List<MealSlot> slots = const [], int? oldPrice}) => Meal(
  id: 'meal',
  name: 'وجبة الفرد',
  price: 160,
  oldPrice: oldPrice,
  soldOut: false,
  slots: slots,
);

void main() {
  group('MealDisplay', () {
    group('componentNames', () {
      test('should list each slot default item name in slot order when the meal has slots', () {
        // Arrange
        final meal = _meal(
          slots: [
            _slot([_item('r', 'صاروخ فراخ')]),
            _slot([_item('f', 'باكيت بطاطس')]),
            _slot([_item('s', 'صوص رانش')]),
          ],
        );

        // Act
        final names = meal.componentNames;

        // Assert
        expect(names, ['صاروخ فراخ', 'باكيت بطاطس', 'صوص رانش']);
      });

      test('should use the default option when a slot has other options', () {
        // Arrange
        final meal = _meal(
          slots: [
            _slot([
              _item('a', 'صوص رانش'),
              _item('b', 'صوص باربكيو'),
            ], defaultAt: 1),
          ],
        );

        // Act
        final names = meal.componentNames;

        // Assert
        expect(names, ['صوص باربكيو']);
      });
    });

    group('saving', () {
      test('should return old price minus price when the meal has an old price', () {
        // Arrange
        final meal = _meal(oldPrice: 180);

        // Act
        final saving = meal.saving;

        // Assert
        expect(saving, 20);
      });

      test('should return null when the meal has no old price', () {
        // Arrange
        final meal = _meal();

        // Act
        final saving = meal.saving;

        // Assert
        expect(saving, isNull);
      });
    });
  });
}
