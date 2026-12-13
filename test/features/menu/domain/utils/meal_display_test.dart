import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/utils/meal_display.dart';

MenuItem _item(String id, String name, {bool soldOut = false}) => MenuItem(
  id: id,
  categoryId: 'cat',
  name: name,
  price: 50,
  isBestSeller: false,
  isNew: false,
  soldOut: soldOut,
);

MealOption _sizedOption({required bool sizeSoldOut}) {
  final size = ItemSize(key: SizeKey.medium, price: 200, soldOut: sizeSoldOut);
  return MealOption(
    item: MenuItem(
      id: 'pizza',
      categoryId: 'pizza',
      name: 'بيتزا ميكس لحوم',
      isBestSeller: false,
      isNew: false,
      soldOut: false,
      sizes: [
        size,
        const ItemSize(key: SizeKey.large, price: 250, soldOut: false),
      ],
    ),
    size: size,
    priceDiff: 0,
  );
}

MealSlot _optionsSlot(List<MealOption> options, {bool fixed = false}) =>
    MealSlot(
      name: 'slot',
      fixed: fixed,
      options: options,
      defaultOption: options.first,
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

Meal _meal({
  List<MealSlot> slots = const [],
  int? oldPrice,
  bool soldOut = false,
}) => Meal(
  id: 'meal',
  name: 'وجبة الفرد',
  price: 160,
  oldPrice: oldPrice,
  soldOut: soldOut,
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

    group('isOut', () {
      final rocket = MealOption(item: _item('r1', 'صاروخ فراخ'), priceDiff: 0);
      final rocketOut = MealOption(
        item: _item('r1', 'صاروخ فراخ', soldOut: true),
        priceDiff: 0,
      );
      final otherRocket = MealOption(
        item: _item('r2', 'صاروخ ميكس فراخ'),
        priceDiff: 0,
      );
      final otherRocketOut = MealOption(
        item: _item('r2', 'صاروخ ميكس فراخ', soldOut: true),
        priceDiff: 0,
      );
      final paidRocket = MealOption(
        item: _item('r3', 'صاروخ سي فود'),
        priceDiff: 30,
      );
      final fries = MealOption(item: _item('f', 'باكيت بطاطس'), priceDiff: 0);
      final friesOut = MealOption(
        item: _item('f', 'باكيت بطاطس', soldOut: true),
        priceDiff: 0,
      );

      test('should be false when every slot has a free option available', () {
        // Arrange
        final meal = _meal(
          slots: [
            _optionsSlot([rocket, otherRocket, paidRocket]),
            _optionsSlot([fries], fixed: true),
          ],
        );

        // Act
        final result = meal.isOut;

        // Assert
        expect(result, isFalse);
      });

      test('should be true when the meal is flagged sold out', () {
        // Arrange
        final meal = _meal(
          soldOut: true,
          slots: [
            _optionsSlot([rocket]),
          ],
        );

        // Act
        final result = meal.isOut;

        // Assert
        expect(result, isTrue);
      });

      test('should be true when the fixed slot option is out', () {
        // Arrange
        final meal = _meal(
          slots: [
            _optionsSlot([rocket, otherRocket]),
            _optionsSlot([friesOut], fixed: true),
          ],
        );

        // Act
        final result = meal.isOut;

        // Assert
        expect(result, isTrue);
      });

      test('should be true when every option of a slot is out', () {
        // Arrange
        final paidRocketOut = MealOption(
          item: _item('r3', 'صاروخ سي فود', soldOut: true),
          priceDiff: 30,
        );
        final meal = _meal(
          slots: [
            _optionsSlot([rocketOut, otherRocketOut, paidRocketOut]),
            _optionsSlot([fries], fixed: true),
          ],
        );

        // Act
        final result = meal.isOut;

        // Assert
        expect(result, isTrue);
      });

      test('should be true when only paid options are left in a slot', () {
        // Arrange
        final meal = _meal(
          slots: [
            _optionsSlot([rocketOut, otherRocketOut, paidRocket]),
            _optionsSlot([fries], fixed: true),
          ],
        );

        // Act
        final result = meal.isOut;

        // Assert
        expect(result, isTrue);
      });

      test('should be false when one free option is left in a slot', () {
        // Arrange
        final meal = _meal(
          slots: [
            _optionsSlot([rocketOut, otherRocket, paidRocket]),
            _optionsSlot([fries], fixed: true),
          ],
        );

        // Act
        final result = meal.isOut;

        // Assert
        expect(result, isFalse);
      });
    });
  });

  group('MealSlotDisplay', () {
    group('availableOptions', () {
      test('should keep only the options that are not out in data order when some are out', () {
        // Arrange
        final a = MealOption(item: _item('a', 'صوص رانش'), priceDiff: 0);
        final b = MealOption(
          item: _item('b', 'صوص باربكيو', soldOut: true),
          priceDiff: 0,
        );
        final c = MealOption(item: _item('c', 'صوص جبنة'), priceDiff: 5);
        final slot = _optionsSlot([a, b, c]);

        // Act
        final result = slot.availableOptions;

        // Assert
        expect(result, [a, c]);
      });
    });
  });

  group('MealOptionDisplay', () {
    group('isOut', () {
      test('should be true when the item is sold out', () {
        // Arrange
        final option = MealOption(
          item: _item('r', 'صاروخ فراخ', soldOut: true),
          priceDiff: 0,
        );

        // Act
        final result = option.isOut;

        // Assert
        expect(result, isTrue);
      });

      test('should be false when the item is available and has no size', () {
        // Arrange
        final option = MealOption(item: _item('r', 'صاروخ فراخ'), priceDiff: 0);

        // Act
        final result = option.isOut;

        // Assert
        expect(result, isFalse);
      });

      test('should be true when the option size is sold out', () {
        // Arrange
        final option = _sizedOption(sizeSoldOut: true);

        // Act
        final result = option.isOut;

        // Assert
        expect(result, isTrue);
      });

      test('should be false when the option size is open', () {
        // Arrange
        final option = _sizedOption(sizeSoldOut: false);

        // Act
        final result = option.isOut;

        // Assert
        expect(result, isFalse);
      });
    });
  });
}
