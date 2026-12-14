import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/meal_selection.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

void main() {
  MealOption option(String id, {int priceDiff = 0, bool soldOut = false}) =>
      MealOption(
        item: MenuItem(
          id: id,
          categoryId: 'cat',
          name: id,
          price: 50,
          isBestSeller: false,
          isNew: false,
          soldOut: soldOut,
        ),
        priceDiff: priceDiff,
      );

  MealSlot slot(List<MealOption> options, {int defaultAt = 0}) => MealSlot(
    name: 'slot',
    fixed: options.length == 1,
    options: options,
    defaultOption: options[defaultAt],
  );

  Meal meal(List<MealSlot> slots, {bool soldOut = false}) => Meal(
    id: 'meal-single',
    name: 'وجبة الفرد',
    price: 160,
    soldOut: soldOut,
    slots: slots,
  );

  final pizza = option('pizza');
  final chicken = option('sarokh-chicken');
  final mix = option('sarokh-mix');
  final shrimp = option('sarokh-shrimp', priceDiff: 30);
  final fries = option('fries');
  final wedges = option('wedges');

  // Slot 0 fixed pizza · slot 1 rockets · slot 2 sides.
  final single = meal([
    slot([pizza]),
    slot([chicken, mix, shrimp]),
    slot([fries, wedges]),
  ]);

  group('initialMealSelection', () {
    test('should pick every slot default when none is out', () {
      // Act
      final result = initialMealSelection(single);

      // Assert
      expect(result.selection.picks, [pizza, chicken, fries]);
      expect(result.swaps, isEmpty);
    });

    test('should start with qty 1 and no note', () {
      // Act
      final selection = initialMealSelection(single).selection;

      // Assert
      expect(selection.qty, 1);
      expect(selection.note, '');
    });

    test('should pick the first available free option and return the swap when the default is out', () {
      // Arrange
      final chickenOut = option('sarokh-chicken', soldOut: true);
      final mixOut = option('sarokh-mix', soldOut: true);
      final beef = option('sarokh-beef');
      final target = meal([
        slot([pizza]),
        slot([chickenOut, shrimp, mixOut, beef]),
      ]);

      // Act
      final result = initialMealSelection(target);

      // Assert
      expect(result.selection.picks, [pizza, beef]);
      expect(result.swaps, [
        MealSwap(slotIndex: 1, out: chickenOut, picked: beef),
      ]);
    });

    test('should keep the fixed slot option when it is available', () {
      // Act
      final picks = initialMealSelection(single).selection.picks;

      // Assert
      expect(picks.first, pizza);
    });

    test(
      'should keep every default and return no swap when the meal is out',
      () {
        // Arrange
        final chickenOut = option('sarokh-chicken', soldOut: true);
        final target = meal([
          slot([pizza]),
          slot([chickenOut, mix]),
        ], soldOut: true);

        // Act
        final result = initialMealSelection(target);

        // Assert
        expect(result.selection.picks, [pizza, chickenOut]);
        expect(result.swaps, isEmpty);
      },
    );
  });

  group('MealSelection', () {
    final initial = initialMealSelection(single).selection;

    group('from', () {
      test('should not let the picks be changed from outside', () {
        // Arrange
        final selection = MealSelection.from(picks: [pizza, chicken, fries]);

        // Act + Assert
        expect(() => selection.picks[1] = mix, throwsUnsupportedError);
      });

      test('should cut the note when a longer one is given from outside', () {
        // Act
        final selection = MealSelection.from(picks: [pizza], note: 'ا' * 141);

        // Assert
        expect(selection.note, 'ا' * 140);
      });

      test('should clamp the qty when a bigger one is given from outside', () {
        // Act
        final selection = MealSelection.from(picks: [pizza], qty: 21);

        // Assert
        expect(selection.qty, 20);
      });
    });

    group('withPick', () {
      test('should pick another free option of the slot', () {
        // Act
        final selection = initial.withPick(single, 1, mix);

        // Assert
        expect(selection.picks, [pizza, mix, fries]);
      });

      test('should pick a paid option of the slot', () {
        // Act
        final selection = initial.withPick(single, 1, shrimp);

        // Assert
        expect(selection.picks, [pizza, shrimp, fries]);
      });

      test('should keep the same selection when the option is sold out', () {
        // Arrange
        final mixOut = option('sarokh-mix', soldOut: true);
        final target = meal([
          slot([pizza]),
          slot([chicken, mixOut]),
        ]);
        final start = initialMealSelection(target).selection;

        // Act
        final selection = start.withPick(target, 1, mixOut);

        // Assert
        expect(selection, start);
      });

      test('should keep the same selection when the size of the option is sold out', () {
        // Arrange
        const large = ItemSize(key: SizeKey.large, price: 250, soldOut: true);
        const sizedOut = MealOption(
          item: MenuItem(
            id: 'pizza-mix',
            categoryId: 'pizza',
            name: 'pizza-mix',
            isBestSeller: false,
            isNew: false,
            soldOut: false,
            sizes: [large],
          ),
          size: large,
          priceDiff: 0,
        );
        final target = meal([
          slot([chicken, sizedOut]),
        ]);
        final start = initialMealSelection(target).selection;

        // Act
        final selection = start.withPick(target, 0, sizedOut);

        // Assert
        expect(selection, start);
      });

      test('should keep the same selection when the slot is fixed', () {
        // Arrange: a stale pick in the fixed slot, so only the fixed rule
        // can stop the change.
        final start = MealSelection.from(
          picks: [option('pizza-old'), chicken, fries],
        );

        // Act
        final selection = start.withPick(single, 0, pizza);

        // Assert
        expect(selection, start);
      });

      test(
        'should keep the same selection when the option is not in the slot',
        () {
          // Act
          final selection = initial.withPick(single, 2, mix);

          // Assert
          expect(selection, initial);
        },
      );

      test('should keep the same selection when the slot index is below 0', () {
        // Act
        final selection = initial.withPick(single, -1, mix);

        // Assert
        expect(selection, initial);
      });

      test('should keep the same selection when the slot index is past the last slot', () {
        // Act
        final selection = initial.withPick(single, 3, mix);

        // Assert
        expect(selection, initial);
      });

      test('should keep the same selection when it has fewer picks than the meal has slots', () {
        // Arrange
        final short = MealSelection.from(picks: [pizza]);

        // Act
        final selection = short.withPick(single, 1, mix);

        // Assert
        expect(selection, short);
      });

      test('should keep the note and qty when a pick changes', () {
        // Arrange
        final start = initial.withNote('بدون بصل').withQty(3);

        // Act
        final selection = start.withPick(single, 1, mix);

        // Assert
        expect(selection.note, 'بدون بصل');
        expect(selection.qty, 3);
      });
    });

    group('withNote', () {
      test('should keep a note of 140 characters as is', () {
        // Arrange
        final note = 'ا' * 140;

        // Act
        final selection = initial.withNote(note);

        // Assert
        expect(selection.note, note);
      });

      test('should cut a longer note at 140 characters', () {
        // Act
        final selection = initial.withNote('ا' * 141);

        // Assert
        expect(selection.note, 'ا' * 140);
      });

      test('should not split an emoji when cutting', () {
        // Arrange
        final note = '${'ا' * 139}🍕🍕';

        // Act
        final selection = initial.withNote(note);

        // Assert
        expect(selection.note, '${'ا' * 139}🍕');
      });
    });

    group('withQty', () {
      test('should set the qty within the limits', () {
        // Act
        final selection = initial.withQty(5);

        // Assert
        expect(selection.qty, 5);
      });

      test('should keep the qty at 1 when it goes below 1', () {
        // Act
        final selection = initial.withQty(0);

        // Assert
        expect(selection.qty, 1);
      });

      test('should keep the qty at 20 when it goes above 20', () {
        // Act
        final selection = initial.withQty(21);

        // Assert
        expect(selection.qty, 20);
      });
    });

    group('equality', () {
      test('should be equal when the picks, note and qty are the same', () {
        // Act
        final a = initial.withPick(single, 1, mix).withNote('بدون بصل');
        final b = initial.withPick(single, 1, mix).withNote('بدون بصل');

        // Assert
        expect(a, b);
      });
    });
  });
}
