import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

void main() {
  ItemLine item({
    String itemId = 'pizza-margherita',
    SizeKey? size = SizeKey.medium,
    List<String> addonIds = const ['olives', 'cheese'],
    Map<String, int> flavorCounts = const {},
    String? note,
    int qty = 1,
    int unitPrice = 170,
    String name = 'بيتزا مارجريتا',
  }) => ItemLine(
    itemId: itemId,
    name: name,
    qty: qty,
    unitPrice: unitPrice,
    size: size,
    addonIds: addonIds,
    flavorCounts: flavorCounts,
    note: note,
  );

  MealLine meal({
    String mealId = 'meal-family',
    List<MealPick> picks = const [
      MealPick(itemId: 'pizza-margherita', size: SizeKey.large),
      MealPick(itemId: 'drink-cola'),
    ],
    String? note,
    int qty = 1,
    int unitPrice = 350,
  }) => MealLine(
    mealId: mealId,
    name: 'وجبة العيلة',
    picks: picks,
    qty: qty,
    unitPrice: unitPrice,
    note: note,
  );

  group('ItemLine', () {
    group('key', () {
      test('should be the same when the add-ons come in another order', () {
        // Arrange
        final a = item(addonIds: ['olives', 'cheese']);
        final b = item(addonIds: ['cheese', 'olives']);

        // Assert
        expect(a.key, b.key);
      });

      test('should be the same when only qty or price differ', () {
        // Arrange
        final a = item();
        final b = item(qty: 3, unitPrice: 190);

        // Assert
        expect(a.key, b.key);
      });

      test('should be the same when the flavors come in another order', () {
        // Arrange
        final a = item(flavorCounts: {'nutella': 2, 'lotus': 1});
        final b = item(flavorCounts: {'lotus': 1, 'nutella': 2});

        // Assert
        expect(a.key, b.key);
      });

      test('should differ when the size differs', () {
        // Assert
        expect(item().key, isNot(item(size: SizeKey.large).key));
      });

      test('should differ when an add-on differs', () {
        // Assert
        expect(
          item(addonIds: ['olives']).key,
          isNot(item(addonIds: ['cheese']).key),
        );
      });

      test('should differ when a flavor count differs', () {
        // Arrange
        final a = item(flavorCounts: {'nutella': 2});
        final b = item(flavorCounts: {'nutella': 1});

        // Assert
        expect(a.key, isNot(b.key));
      });

      test('should differ when the note differs', () {
        // Assert
        expect(item(note: 'من غير بصل').key, isNot(item().key));
      });

      test('should not clash when an id holds a separator character', () {
        // Arrange
        final a = item(itemId: 'a|b', addonIds: []);
        final b = item(itemId: 'a', addonIds: ['b']);

        // Assert
        expect(a.key, isNot(b.key));
      });
    });

    group('note', () {
      test('should be null when the note is only spaces', () {
        // Act
        final line = item(note: '   ');

        // Assert
        expect(line.note, isNull);
        expect(line.key, item().key);
      });

      test('should be trimmed when the note has outer spaces', () {
        // Act
        final line = item(note: '  من غير بصل  ');

        // Assert
        expect(line.note, 'من غير بصل');
        expect(line.key, item(note: 'من غير بصل').key);
      });
    });

    group('addonIds', () {
      test('should be sorted when given in any order', () {
        // Act
        final line = item(addonIds: ['olives', 'cheese', 'mushroom']);

        // Assert
        expect(line.addonIds, ['cheese', 'mushroom', 'olives']);
      });
    });

    group('withQty', () {
      test('should keep every choice and change only qty when called', () {
        // Arrange
        final line = item(flavorCounts: {'nutella': 2}, note: 'حار');

        // Act
        final result = line.withQty(5);

        // Assert
        expect(result, item(flavorCounts: {'nutella': 2}, note: 'حار', qty: 5));
      });

      test('should throw ArgumentError when qty is above the max', () {
        // Assert
        expect(() => item().withQty(maxLineQty + 1), throwsArgumentError);
      });
    });

    group('withUnitPrice', () {
      test(
        'should keep every choice and change only the price when called',
        () {
          // Arrange
          final line = item(flavorCounts: {'nutella': 2}, note: 'حار', qty: 3);

          // Act
          final result = line.withUnitPrice(190);

          // Assert
          expect(
            result,
            item(
              flavorCounts: {'nutella': 2},
              note: 'حار',
              qty: 3,
              unitPrice: 190,
            ),
          );
        },
      );

      test('should keep the key when the price changes', () {
        // Arrange
        final line = item(flavorCounts: {'nutella': 2}, note: 'حار');

        // Act
        final result = line.withUnitPrice(190);

        // Assert
        expect(result.key, line.key);
      });

      test('should throw ArgumentError when the price is negative', () {
        // Assert
        expect(() => item().withUnitPrice(-1), throwsArgumentError);
      });
    });

    group('validation', () {
      test('should throw ArgumentError when qty is 0', () {
        // Assert
        expect(() => item(qty: 0), throwsArgumentError);
      });

      test('should throw ArgumentError when qty is above the max', () {
        // Assert
        expect(() => item(qty: maxLineQty + 1), throwsArgumentError);
      });

      test('should accept qty when it is exactly the max', () {
        // Assert
        expect(item(qty: maxLineQty).qty, maxLineQty);
      });

      test('should throw ArgumentError when an add-on id repeats', () {
        // Assert
        expect(() => item(addonIds: ['cheese', 'cheese']), throwsArgumentError);
      });

      test('should throw ArgumentError when a flavor count is below 1', () {
        // Assert
        expect(() => item(flavorCounts: {'nutella': 0}), throwsArgumentError);
      });

      test('should throw ArgumentError when unitPrice is negative', () {
        // Assert
        expect(() => item(unitPrice: -1), throwsArgumentError);
      });

      test('should accept unitPrice when it is 0', () {
        // Assert
        expect(item(unitPrice: 0).unitPrice, 0);
      });

      test('should throw ArgumentError when the name is empty', () {
        // Assert
        expect(() => item(name: '  '), throwsArgumentError);
      });
    });
  });

  group('MealLine', () {
    group('key', () {
      test('should be the same when only qty or price differ', () {
        // Assert
        expect(meal(qty: 2, unitPrice: 300).key, meal().key);
      });

      test('should differ when a pick differs', () {
        // Arrange
        final other = meal(
          picks: const [
            MealPick(itemId: 'pizza-margherita', size: SizeKey.large),
            MealPick(itemId: 'drink-sprite'),
          ],
        );

        // Assert
        expect(other.key, isNot(meal().key));
      });

      test('should differ when a pick size differs', () {
        // Arrange
        final other = meal(
          picks: const [
            MealPick(itemId: 'pizza-margherita', size: SizeKey.medium),
            MealPick(itemId: 'drink-cola'),
          ],
        );

        // Assert
        expect(other.key, isNot(meal().key));
      });

      test('should differ when the picks come in another order', () {
        // Arrange
        final other = meal(
          picks: const [
            MealPick(itemId: 'drink-cola'),
            MealPick(itemId: 'pizza-margherita', size: SizeKey.large),
          ],
        );

        // Assert
        expect(other.key, isNot(meal().key));
      });

      test('should differ when the note differs', () {
        // Assert
        expect(meal(note: 'من غير ثلج').key, isNot(meal().key));
      });

      test('should differ from an item line when both share the same id', () {
        // Arrange
        final asItem = item(itemId: 'shared', size: null, addonIds: []);
        final asMeal = meal(mealId: 'shared', picks: const []);

        // Assert
        expect(asItem.key, isNot(asMeal.key));
      });
    });

    group('withQty', () {
      test('should keep the picks and change only qty when called', () {
        // Act
        final result = meal(note: 'حار').withQty(4);

        // Assert
        expect(result, meal(note: 'حار', qty: 4));
      });
    });

    group('withUnitPrice', () {
      test('should keep the picks and change only the price when called', () {
        // Act
        final result = meal(note: 'حار', qty: 2).withUnitPrice(300);

        // Assert
        expect(result, meal(note: 'حار', qty: 2, unitPrice: 300));
      });

      test('should keep the key when the price changes', () {
        // Arrange
        final line = meal(note: 'حار');

        // Act
        final result = line.withUnitPrice(300);

        // Assert
        expect(result.key, line.key);
      });

      test('should throw ArgumentError when the price is negative', () {
        // Assert
        expect(() => meal().withUnitPrice(-1), throwsArgumentError);
      });
    });

    group('validation', () {
      test('should throw ArgumentError when qty is 0', () {
        // Assert
        expect(() => meal(qty: 0), throwsArgumentError);
      });

      test('should throw ArgumentError when unitPrice is negative', () {
        // Assert
        expect(() => meal(unitPrice: -5), throwsArgumentError);
      });

      test('should be null when the note is only spaces', () {
        // Assert
        expect(meal(note: '  ').note, isNull);
      });
    });
  });
}
