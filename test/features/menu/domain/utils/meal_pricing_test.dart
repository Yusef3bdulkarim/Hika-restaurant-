import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/meal_selection.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/utils/meal_pricing.dart';

void main() {
  MenuItem item(String id, {bool soldOut = false, List<ItemSize>? sizes}) =>
      MenuItem(
        id: id,
        categoryId: 'cat',
        name: id,
        price: sizes == null ? 50 : null,
        sizes: sizes ?? const [],
        isBestSeller: false,
        isNew: false,
        soldOut: soldOut,
      );

  MealOption option(String id, {int priceDiff = 0, bool soldOut = false}) =>
      MealOption(
        item: item(id, soldOut: soldOut),
        priceDiff: priceDiff,
      );

  MealSlot slot(List<MealOption> options) => MealSlot(
    name: 'slot',
    fixed: options.length == 1,
    options: options,
    defaultOption: options.first,
  );

  Meal meal(List<MealSlot> slots, {bool soldOut = false}) => Meal(
    id: 'meal-single',
    name: 'وجبة الفرد',
    price: 160,
    soldOut: soldOut,
    slots: slots,
  );

  const medium = ItemSize(key: SizeKey.medium, price: 149, soldOut: false);
  final pizza = MealOption(
    item: item('pizza', sizes: const [medium]),
    size: medium,
    priceDiff: 0,
  );
  final chicken = option('sarokh-chicken');
  final shrimp = option('sarokh-shrimp', priceDiff: 30);
  final fries = option('fries');
  final wedges = option('wedges', priceDiff: 15);

  // Slot 0 fixed sized pizza · slot 1 rockets · slot 2 sides.
  final single = meal([
    slot([pizza]),
    slot([chicken, shrimp]),
    slot([fries, wedges]),
  ]);
  final defaults = MealSelection.from(picks: [pizza, chicken, fries]);

  group('mealUnitPrice', () {
    test('should be the meal price when every pick is free', () {
      // Act
      final price = mealUnitPrice(single, defaults);

      // Assert
      expect(price, 160);
    });

    test('should add the price difference when a pick is paid', () {
      // Arrange
      final selection = defaults.withPick(single, 1, shrimp);

      // Act
      final price = mealUnitPrice(single, selection);

      // Assert
      expect(price, 190);
    });

    test('should add every price difference when several picks are paid', () {
      // Arrange
      final selection = defaults
          .withPick(single, 1, shrimp)
          .withPick(single, 2, wedges);

      // Act
      final price = mealUnitPrice(single, selection);

      // Assert
      expect(price, 205);
    });

    test('should not change when the qty changes', () {
      // Act
      final price = mealUnitPrice(single, defaults.withQty(3));

      // Assert
      expect(price, 160);
    });
  });

  group('mealTotalPrice', () {
    test('should multiply the unit price when the qty is above 1', () {
      // Arrange
      final selection = defaults.withPick(single, 1, shrimp).withQty(3);

      // Act
      final total = mealTotalPrice(single, selection);

      // Assert
      expect(total, 570);
    });
  });

  group('toMealLine', () {
    test(
      'should carry the meal id name qty and price when the meal is open',
      () {
        // Arrange
        final selection = defaults.withPick(single, 1, shrimp).withQty(2);

        // Act
        final line = toMealLine(single, selection);

        // Assert
        expect(line.mealId, 'meal-single');
        expect(line.name, 'وجبة الفرد');
        expect(line.qty, 2);
        expect(line.unitPrice, 190);
      },
    );

    test('should list the picks in slot order with the size when open', () {
      // Arrange
      final selection = defaults.withPick(single, 2, wedges);

      // Act
      final line = toMealLine(single, selection);

      // Assert
      expect(line.picks, const [
        MealPick(itemId: 'pizza', size: SizeKey.medium),
        MealPick(itemId: 'sarokh-chicken'),
        MealPick(itemId: 'wedges'),
      ]);
    });

    test('should trim the note when it has spaces around it', () {
      // Arrange
      final selection = defaults.withNote('  بدون بصل  ');

      // Act
      final line = toMealLine(single, selection);

      // Assert
      expect(line.note, 'بدون بصل');
    });

    test('should have no note when the note is blank', () {
      // Arrange
      final selection = defaults.withNote('   ');

      // Act
      final line = toMealLine(single, selection);

      // Assert
      expect(line.note, isNull);
    });

    test('should give the same key when two selections are equal', () {
      // Arrange
      final first = defaults.withPick(single, 1, shrimp).withNote('حار');
      final second = MealSelection.from(
        picks: [pizza, shrimp, fries],
        note: 'حار',
        qty: 4,
      );

      // Act
      final firstKey = toMealLine(single, first).key;
      final secondKey = toMealLine(single, second).key;

      // Assert
      expect(firstKey, secondKey);
    });

    test('should give another key when a pick differs', () {
      // Arrange
      final other = defaults.withPick(single, 1, shrimp);

      // Act
      final firstKey = toMealLine(single, defaults).key;
      final otherKey = toMealLine(single, other).key;

      // Assert
      expect(firstKey, isNot(otherKey));
    });

    test('should throw a StateError when the meal is sold out', () {
      // Arrange
      final out = meal(single.slots, soldOut: true);

      // Act
      MealLine act() => toMealLine(out, defaults);

      // Assert
      expect(act, throwsStateError);
    });

    test('should throw a StateError when a fixed option is out', () {
      // Arrange
      final pizzaOut = option('pizza', soldOut: true);
      final out = meal([
        slot([pizzaOut]),
        slot([chicken, shrimp]),
      ]);
      final selection = MealSelection.from(picks: [pizzaOut, chicken]);

      // Act
      MealLine act() => toMealLine(out, selection);

      // Assert
      expect(act, throwsStateError);
    });

    test(
      'should throw a StateError when the picks are fewer than the slots',
      () {
        // Arrange
        final selection = MealSelection.from(picks: [pizza, chicken]);

        // Act
        MealLine act() => toMealLine(single, selection);

        // Assert
        expect(act, throwsStateError);
      },
    );

    test(
      'should throw a StateError when a pick is not an option of its slot',
      () {
        // Arrange
        final selection = MealSelection.from(picks: [pizza, fries, chicken]);

        // Act
        MealLine act() => toMealLine(single, selection);

        // Assert
        expect(act, throwsStateError);
      },
    );

    test('should throw a StateError when a pick is sold out', () {
      // Arrange
      final chickenOut = option('sarokh-chicken', soldOut: true);
      final rockets = meal([
        slot([pizza]),
        slot([chickenOut, option('sarokh-mix')]),
      ]);
      final selection = MealSelection.from(picks: [pizza, chickenOut]);

      // Act
      MealLine act() => toMealLine(rockets, selection);

      // Assert
      expect(act, throwsStateError);
    });
  });
}
