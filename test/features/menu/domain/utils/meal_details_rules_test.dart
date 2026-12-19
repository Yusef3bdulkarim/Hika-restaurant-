import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/meal_selection.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/utils/meal_details_rules.dart';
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

  MealSlot slot(List<MealOption> options, {MealOption? byDefault}) => MealSlot(
    name: 'slot',
    fixed: options.length == 1,
    options: options,
    defaultOption: byDefault ?? options.first,
  );

  Meal meal(
    List<MealSlot> slots, {
    String id = 'meal-single',
    bool soldOut = false,
  }) => Meal(id: id, name: 'وجبة', price: 160, soldOut: soldOut, slots: slots);

  const medium = ItemSize(key: SizeKey.medium, price: 149, soldOut: false);
  const large = ItemSize(key: SizeKey.large, price: 189, soldOut: false);
  final pizzaItem = item('pizza', sizes: const [medium, large]);
  final pizzaMedium = MealOption(item: pizzaItem, size: medium, priceDiff: 0);
  final pizzaLarge = MealOption(item: pizzaItem, size: large, priceDiff: 40);
  final chicken = option('sarokh-chicken');
  final mix = option('sarokh-mix');
  final shrimp = option('sarokh-shrimp', priceDiff: 30);
  final fries = option('fries');

  // Slot 0 sized pizzas · slot 1 rockets · slot 2 fixed fries.
  Meal single({
    List<MealOption>? pizzas,
    List<MealOption>? rockets,
    MealOption? rocketDefault,
    bool soldOut = false,
  }) => meal([
    slot(pizzas ?? [pizzaMedium, pizzaLarge]),
    slot(rockets ?? [chicken, mix, shrimp], byDefault: rocketDefault),
    slot([fries]),
  ], soldOut: soldOut);

  group('reconcileMeal', () {
    test('should give the same selection back when nothing changed', () {
      // Arrange
      final selection = MealSelection.from(picks: [pizzaLarge, shrimp, fries]);

      // Act
      final result = reconcileMeal(single(), selection);

      // Assert
      expect(identical(result.selection, selection), isTrue);
      expect(result.swaps, isEmpty);
    });

    test('should pick the default with a swap when the pick is out', () {
      // Arrange
      final selection = MealSelection.from(picks: [pizzaMedium, shrimp, fries]);
      final shrimpOut = option('sarokh-shrimp', priceDiff: 30, soldOut: true);
      final changed = single(rockets: [chicken, mix, shrimpOut]);

      // Act
      final result = reconcileMeal(changed, selection);

      // Assert
      expect(result.selection.picks, [pizzaMedium, chicken, fries]);
      expect(result.swaps, [
        MealSwap(slotIndex: 1, out: shrimp, picked: chicken),
      ]);
    });

    test('should pick the first free option with a swap when the pick and the '
        'default are out', () {
      // Arrange
      final selection = MealSelection.from(picks: [pizzaMedium, shrimp, fries]);
      final chickenOut = option('sarokh-chicken', soldOut: true);
      final shrimpOut = option('sarokh-shrimp', priceDiff: 30, soldOut: true);
      final changed = single(rockets: [chickenOut, mix, shrimpOut]);

      // Act
      final result = reconcileMeal(changed, selection);

      // Assert
      expect(result.selection.picks, [pizzaMedium, mix, fries]);
      expect(result.swaps, [MealSwap(slotIndex: 1, out: shrimp, picked: mix)]);
    });

    test('should pick the default with a swap when the pick is gone', () {
      // Arrange
      final selection = MealSelection.from(picks: [pizzaMedium, shrimp, fries]);
      final changed = single(rockets: [chicken, mix]);

      // Act
      final result = reconcileMeal(changed, selection);

      // Assert
      expect(result.selection.picks, [pizzaMedium, chicken, fries]);
      expect(result.swaps, [
        MealSwap(slotIndex: 1, out: shrimp, picked: chicken),
      ]);
    });

    test(
      'should take the new price difference when a kept pick changed it',
      () {
        // Arrange
        final selection = MealSelection.from(
          picks: [pizzaMedium, shrimp, fries],
        );
        final dearer = option('sarokh-shrimp', priceDiff: 45);
        final changed = single(rockets: [chicken, mix, dearer]);

        // Act
        final result = reconcileMeal(changed, selection);

        // Assert
        expect(result.selection.picks[1].priceDiff, 45);
        expect(result.swaps, isEmpty);
      },
    );

    test('should swap a sized pick when only its size is gone', () {
      // Arrange
      final selection = MealSelection.from(picks: [pizzaLarge, chicken, fries]);
      final changed = single(pizzas: [pizzaMedium]);

      // Act
      final result = reconcileMeal(changed, selection);

      // Assert
      expect(result.selection.picks.first, pizzaMedium);
      expect(result.swaps, [
        MealSwap(slotIndex: 0, out: pizzaLarge, picked: pizzaMedium),
      ]);
    });

    test('should give every default and no swaps when the meal is out', () {
      // Arrange
      final selection = MealSelection.from(picks: [pizzaLarge, shrimp, fries]);

      // Act
      final result = reconcileMeal(single(soldOut: true), selection);

      // Assert
      expect(result.selection.picks, [pizzaMedium, chicken, fries]);
      expect(result.swaps, isEmpty);
    });

    test('should keep the note and qty when a pick changes', () {
      // Arrange
      final selection = MealSelection.from(
        picks: [pizzaMedium, shrimp, fries],
        note: 'من غير بصل',
        qty: 3,
      );
      final changed = single(rockets: [chicken, mix]);

      // Act
      final result = reconcileMeal(changed, selection);

      // Assert
      expect(result.selection.note, 'من غير بصل');
      expect(result.selection.qty, 3);
    });

    test('should give a slot its first pick and swap when it has no pick', () {
      // Arrange
      final selection = MealSelection.from(picks: [pizzaMedium]);
      final chickenOut = option('sarokh-chicken', soldOut: true);
      final changed = single(
        rockets: [chickenOut, mix],
        rocketDefault: chickenOut,
      );

      // Act
      final result = reconcileMeal(changed, selection);

      // Assert
      expect(result.selection.picks, [pizzaMedium, mix, fries]);
      expect(result.swaps, [
        MealSwap(slotIndex: 1, out: chickenOut, picked: mix),
      ]);
    });

    test(
      'should drop the extra picks when there are more picks than slots',
      () {
        // Arrange
        final selection = MealSelection.from(
          picks: [pizzaMedium, chicken, fries, shrimp],
        );

        // Act
        final result = reconcileMeal(single(), selection);

        // Assert
        expect(result.selection.picks, [pizzaMedium, chicken, fries]);
        expect(result.swaps, isEmpty);
      },
    );
  });

  group('outSlotIndex', () {
    const chickenPick = MealPick(itemId: 'sarokh-chicken');
    const friesPick = MealPick(itemId: 'fries');
    final twoRockets = meal([
      slot([chicken, mix]),
      slot([chicken, mix]),
      slot([fries]),
    ]);
    final line = MealLine(
      mealId: 'meal-single',
      name: 'وجبة',
      picks: const [chickenPick, chickenPick, friesPick],
      qty: 1,
      unitPrice: 160,
    );

    test('should return the swapped slot when two slots hold the item', () {
      // Act
      final result = outSlotIndex(twoRockets, line, [
        MealSwap(slotIndex: 1, out: chicken, picked: mix),
      ], 'sarokh-chicken');

      // Assert
      expect(result, 1);
    });

    test('should return the first slot that holds it when none is swapped', () {
      // Act
      final result = outSlotIndex(twoRockets, line, const [], 'sarokh-chicken');

      // Assert
      expect(result, 0);
    });

    test('should return null when only a fixed slot holds it', () {
      // Act
      final result = outSlotIndex(twoRockets, line, const [], 'fries');

      // Assert
      expect(result, isNull);
    });

    test('should return null when no slot holds it', () {
      // Act
      final result = outSlotIndex(twoRockets, line, const [], 'pizza');

      // Assert
      expect(result, isNull);
    });
  });

  group('mealSelectionFromLine', () {
    const pizzaPick = MealPick(itemId: 'pizza', size: SizeKey.medium);
    const chickenPick = MealPick(itemId: 'sarokh-chicken');
    const shrimpPick = MealPick(itemId: 'sarokh-shrimp');
    const friesPick = MealPick(itemId: 'fries');

    Menu menuOf(List<MenuItem> items) => Menu(
      categories: [MenuCategory(id: 'cat', name: 'قسم', items: items)],
      meals: const [],
    );
    final menu = menuOf([
      pizzaItem,
      for (final o in [chicken, mix, shrimp, fries]) o.item,
    ]);
    MealLine line(List<MealPick> picks, {String? note, int qty = 1}) =>
        MealLine(
          mealId: 'meal-single',
          name: 'وجبة',
          picks: picks,
          qty: qty,
          unitPrice: 160,
          note: note,
        );

    test('should take the pick of the same size when the item has sizes', () {
      // Arrange
      const largePick = MealPick(itemId: 'pizza', size: SizeKey.large);

      // Act
      final result = mealSelectionFromLine(
        menu,
        single(),
        line(const [largePick, chickenPick, friesPick]),
      );

      // Assert
      expect(result.selection.picks, [pizzaLarge, chicken, fries]);
      expect(result.swaps, isEmpty);
    });

    test('should keep a paid pick with its price when it is available', () {
      // Act
      final result = mealSelectionFromLine(
        menu,
        single(),
        line(const [pizzaPick, shrimpPick, friesPick]),
      );

      // Assert
      expect(result.selection.picks, [pizzaMedium, shrimp, fries]);
      expect(result.swaps, isEmpty);
    });

    test('should take the note and qty when the line has them', () {
      // Act
      final result = mealSelectionFromLine(
        menu,
        single(),
        line(
          const [pizzaPick, chickenPick, friesPick],
          note: 'من غير بصل',
          qty: 3,
        ),
      );

      // Assert
      expect(result.selection.note, 'من غير بصل');
      expect(result.selection.qty, 3);
    });

    test('should have an empty note when the line has none', () {
      // Act
      final result = mealSelectionFromLine(
        menu,
        single(),
        line(const [pizzaPick, chickenPick, friesPick]),
      );

      // Assert
      expect(result.selection.note, isEmpty);
    });

    test('should pick a free option with a swap when the pick is out', () {
      // Arrange
      final shrimpOut = option('sarokh-shrimp', priceDiff: 30, soldOut: true);
      final changedMenu = menuOf([
        pizzaItem,
        for (final o in [chicken, mix, shrimpOut, fries]) o.item,
      ]);

      // Act
      final result = mealSelectionFromLine(
        changedMenu,
        single(rockets: [chicken, mix, shrimpOut]),
        line(const [pizzaPick, shrimpPick, friesPick]),
      );

      // Assert
      expect(result.selection.picks, [pizzaMedium, chicken, fries]);
      expect(result.swaps, [
        MealSwap(slotIndex: 1, out: shrimpOut, picked: chicken),
      ]);
    });

    test('should name the pick in its swap when it left the slot only', () {
      // Act
      final result = mealSelectionFromLine(
        menu,
        single(rockets: [chicken, mix]),
        line(const [pizzaPick, shrimpPick, friesPick]),
      );

      // Assert
      expect(result.selection.picks, [pizzaMedium, chicken, fries]);
      expect(result.swaps, [
        MealSwap(slotIndex: 1, out: option('sarokh-shrimp'), picked: chicken),
      ]);
    });

    test('should name the size in the swap when only it left the slot', () {
      // Arrange
      const largePick = MealPick(itemId: 'pizza', size: SizeKey.large);

      // Act
      final result = mealSelectionFromLine(
        menu,
        single(pizzas: [pizzaMedium]),
        line(const [largePick, chickenPick, friesPick]),
      );

      // Assert
      expect(pickLabel(result.swaps.single.out), (
        name: 'pizza',
        size: SizeKey.large,
      ));
    });

    test('should pick the first option with no swap when the pick left the '
        'menu', () {
      // Act
      final result = mealSelectionFromLine(
        menu,
        single(),
        line(const [pizzaPick, MealPick(itemId: 'gone'), friesPick]),
      );

      // Assert
      expect(result.selection.picks, [pizzaMedium, chicken, fries]);
      expect(result.swaps, isEmpty);
    });

    test('should pick the first option with no swap when the size left the '
        'menu', () {
      // Arrange
      const smallPick = MealPick(itemId: 'pizza', size: SizeKey.small);

      // Act
      final result = mealSelectionFromLine(
        menu,
        single(),
        line(const [smallPick, chickenPick, friesPick]),
      );

      // Assert
      expect(result.selection.picks, [pizzaMedium, chicken, fries]);
      expect(result.swaps, isEmpty);
    });

    test('should fill the last slots when there are fewer picks', () {
      // Act
      final result = mealSelectionFromLine(
        menu,
        single(),
        line(const [pizzaPick]),
      );

      // Assert
      expect(result.selection.picks, [pizzaMedium, chicken, fries]);
    });

    test('should drop the extra picks when there are more than slots', () {
      // Act
      final result = mealSelectionFromLine(
        menu,
        single(),
        line(const [pizzaPick, shrimpPick, friesPick, chickenPick]),
      );

      // Assert
      expect(result.selection.picks, [pizzaMedium, shrimp, fries]);
    });

    test('should give every default and no swaps when the meal is out', () {
      // Act
      final result = mealSelectionFromLine(
        menu,
        single(soldOut: true),
        line(const [pizzaPick, shrimpPick, friesPick]),
      );

      // Assert
      expect(result.selection.picks, [pizzaMedium, chicken, fries]);
      expect(result.swaps, isEmpty);
    });

    test('should give the same line key when nothing is touched', () {
      // Arrange
      final old = line(
        const [pizzaPick, shrimpPick, friesPick],
        note: 'من غير بصل',
        qty: 2,
      );

      // Act
      final result = mealSelectionFromLine(menu, single(), old);

      // Assert
      expect(toMealLine(single(), result.selection).key, old.key);
    });
  });

  group('pickLabel', () {
    test('should give no size when the option has none', () {
      // Act
      final label = pickLabel(chicken);

      // Assert
      expect(label, (name: 'sarokh-chicken', size: null));
    });

    test('should give the size key when the option has a size', () {
      // Act
      final label = pickLabel(pizzaLarge);

      // Assert
      expect(label, (name: 'pizza', size: SizeKey.large));
    });
  });

  group('otherMeals', () {
    final rockets = [
      slot([chicken]),
    ];
    Meal open(String id) => meal(rockets, id: id);
    final current = open('current');

    test('should keep the menu order when several meals are available', () {
      // Arrange
      final menu = Menu(
        categories: const [],
        meals: [open('b'), current, open('a')],
      );

      // Act
      final result = otherMeals(menu, current);

      // Assert
      expect(result.map((m) => m.id), ['b', 'a']);
    });

    test('should leave out a meal when it is out', () {
      // Arrange
      final flagged = meal(rockets, id: 'flagged', soldOut: true);
      final noFree = meal([
        slot([option('sarokh-chicken', soldOut: true)]),
      ], id: 'no-free');
      final menu = Menu(
        categories: const [],
        meals: [flagged, noFree, open('a')],
      );

      // Act
      final result = otherMeals(menu, current);

      // Assert
      expect(result.map((m) => m.id), ['a']);
    });

    test('should leave out the current meal when it is in the menu', () {
      // Arrange
      final menu = Menu(categories: const [], meals: [current, open('a')]);

      // Act
      final result = otherMeals(menu, current);

      // Assert
      expect(result.map((m) => m.id), ['a']);
    });

    test(
      'should give at most $maxOtherMeals meals when more are available',
      () {
        // Arrange
        final menu = Menu(
          categories: const [],
          meals: [open('a'), open('b'), open('c'), open('d')],
        );

        // Act
        final result = otherMeals(menu, current);

        // Assert
        expect(result.map((m) => m.id), ['a', 'b', 'c']);
      },
    );

    test('should be empty when no other meal is available', () {
      // Arrange
      final menu = Menu(categories: const [], meals: [current]);

      // Act
      final result = otherMeals(menu, current);

      // Assert
      expect(result, isEmpty);
    });
  });
}
