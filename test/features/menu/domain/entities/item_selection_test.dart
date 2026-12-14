import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/menu/domain/entities/item_selection.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

void main() {
  ItemSize size(SizeKey key, {bool soldOut = false}) =>
      ItemSize(key: key, price: 100, soldOut: soldOut);

  MenuItem pizza({List<ItemSize>? sizes, int? price, FlavorGroup? flavors}) =>
      MenuItem(
        id: 'pizza-margherita',
        categoryId: 'pizza',
        name: 'بيتزا مارجريتا',
        isBestSeller: false,
        isNew: false,
        soldOut: false,
        price: price,
        sizes:
            sizes ??
            (price == null
                ? [
                    size(SizeKey.small),
                    size(SizeKey.medium),
                    size(SizeKey.large),
                  ]
                : const []),
        flavors: flavors,
      );

  final sarokh = pizza(
    price: 90,
    flavors: const FlavorGroup(
      count: 2,
      options: [
        FlavorOption(id: 'tuna', name: 'تونة'),
        FlavorOption(id: 'cheese', name: 'جبنة'),
      ],
    ),
  );

  group('initialSelection', () {
    test('should pick medium when the item has it and it is available', () {
      // Act
      final selection = initialSelection(pizza());

      // Assert
      expect(selection.size, SizeKey.medium);
    });

    test('should pick small when medium is sold out', () {
      // Arrange
      final item = pizza(
        sizes: [
          size(SizeKey.small),
          size(SizeKey.medium, soldOut: true),
          size(SizeKey.large),
        ],
      );

      // Act
      final selection = initialSelection(item);

      // Assert
      expect(selection.size, SizeKey.small);
    });

    test('should pick large when it is the only size', () {
      // Act
      final selection = initialSelection(pizza(sizes: [size(SizeKey.large)]));

      // Assert
      expect(selection.size, SizeKey.large);
    });

    test('should have no size when the item has a fixed price', () {
      // Act
      final selection = initialSelection(pizza(price: 60));

      // Assert
      expect(selection.size, isNull);
    });

    test('should have no size when every size is sold out', () {
      // Arrange
      final item = pizza(
        sizes: [
          size(SizeKey.small, soldOut: true),
          size(SizeKey.large, soldOut: true),
        ],
      );

      // Act
      final selection = initialSelection(item);

      // Assert
      expect(selection.size, isNull);
    });

    test('should start with qty 1 and nothing else picked', () {
      // Act
      final selection = initialSelection(pizza());

      // Assert
      expect(selection.qty, 1);
      expect(selection.addonIds, isEmpty);
      expect(selection.flavorCounts, isEmpty);
      expect(selection.note, '');
    });
  });

  group('ItemSelection', () {
    group('constructor', () {
      test('should not let the add-ons be changed from outside', () {
        // Arrange
        final selection = ItemSelection(addonIds: {'cheese'});

        // Act + Assert
        expect(() => selection.addonIds.add('olives'), throwsUnsupportedError);
      });

      test('should not let the flavors be changed from outside', () {
        // Arrange
        final selection = ItemSelection(flavorCounts: {'tuna': 1});

        // Act + Assert
        expect(
          () => selection.flavorCounts['cheese'] = 1,
          throwsUnsupportedError,
        );
      });
    });

    group('withSize', () {
      test('should pick an available size of the item', () {
        // Arrange
        final item = pizza();

        // Act
        final selection = initialSelection(item).withSize(item, SizeKey.large);

        // Assert
        expect(selection.size, SizeKey.large);
      });

      test('should keep the same selection when the size is sold out', () {
        // Arrange
        final item = pizza(
          sizes: [size(SizeKey.medium), size(SizeKey.large, soldOut: true)],
        );
        final selection = initialSelection(item);

        // Act
        final result = selection.withSize(item, SizeKey.large);

        // Assert
        expect(result, same(selection));
      });

      test('should keep the same selection when the item has no such size', () {
        // Arrange
        final item = pizza(sizes: [size(SizeKey.medium)]);
        final selection = initialSelection(item);

        // Act
        final result = selection.withSize(item, SizeKey.small);

        // Assert
        expect(result, same(selection));
      });
    });

    group('toggleAddon', () {
      test('should add the add-on when it is off', () {
        // Act
        final selection = ItemSelection().toggleAddon('cheese');

        // Assert
        expect(selection.addonIds, {'cheese'});
      });

      test('should remove the add-on when it is on', () {
        // Arrange
        final selection = ItemSelection(addonIds: {'cheese', 'olives'});

        // Act
        final result = selection.toggleAddon('cheese');

        // Assert
        expect(result.addonIds, {'olives'});
      });
    });

    group('addFlavor', () {
      test('should count one more of the same flavor', () {
        // Act
        final selection = ItemSelection()
            .addFlavor(sarokh, 'tuna')
            .addFlavor(sarokh, 'tuna');

        // Assert
        expect(selection.flavorCounts, {'tuna': 2});
      });

      test('should keep the same selection when the count is reached', () {
        // Arrange
        final selection = ItemSelection(flavorCounts: {'tuna': 1, 'cheese': 1});

        // Act
        final result = selection.addFlavor(sarokh, 'tuna');

        // Assert
        expect(result, same(selection));
      });

      test('should keep the same selection when the item has no flavors', () {
        // Arrange
        final selection = ItemSelection();

        // Act
        final result = selection.addFlavor(pizza(), 'tuna');

        // Assert
        expect(result, same(selection));
      });
    });

    group('removeFlavor', () {
      test('should count one less of the flavor', () {
        // Arrange
        final selection = ItemSelection(flavorCounts: {'tuna': 2});

        // Act
        final result = selection.removeFlavor('tuna');

        // Assert
        expect(result.flavorCounts, {'tuna': 1});
      });

      test('should drop the flavor when its count reaches 0', () {
        // Arrange
        final selection = ItemSelection(flavorCounts: {'tuna': 1, 'cheese': 1});

        // Act
        final result = selection.removeFlavor('tuna');

        // Assert
        expect(result.flavorCounts, {'cheese': 1});
      });

      test('should keep the same selection when the flavor is not picked', () {
        // Arrange
        final selection = ItemSelection(flavorCounts: {'tuna': 1});

        // Act
        final result = selection.removeFlavor('cheese');

        // Assert
        expect(result, same(selection));
      });
    });

    group('flavorTotal', () {
      test('should sum the counts of every flavor', () {
        // Arrange
        final selection = ItemSelection(flavorCounts: {'tuna': 2, 'cheese': 1});

        // Act + Assert
        expect(selection.flavorTotal, 3);
      });
    });

    group('withNote', () {
      test('should keep a note of 140 characters as is', () {
        // Arrange
        final note = 'ب' * maxNoteLength;

        // Act
        final selection = ItemSelection().withNote(note);

        // Assert
        expect(selection.note, note);
      });

      test('should cut a longer note at 140 characters', () {
        // Act
        final selection = ItemSelection().withNote('ب' * (maxNoteLength + 5));

        // Assert
        expect(selection.note, 'ب' * maxNoteLength);
      });

      test('should not split an emoji when cutting', () {
        // Arrange
        final note = '${'ب' * (maxNoteLength - 1)}🍕🍕';

        // Act
        final selection = ItemSelection().withNote(note);

        // Assert
        expect(selection.note, '${'ب' * (maxNoteLength - 1)}🍕');
      });
    });

    group('withQty', () {
      test('should set the qty within the limits', () {
        // Act
        final selection = ItemSelection().withQty(5);

        // Assert
        expect(selection.qty, 5);
      });

      test('should keep the qty at 1 when it goes below 1', () {
        // Act
        final selection = ItemSelection().withQty(0);

        // Assert
        expect(selection.qty, 1);
      });

      test('should keep the qty at 20 when it goes above 20', () {
        // Act
        final selection = ItemSelection().withQty(maxLineQty + 1);

        // Assert
        expect(selection.qty, maxLineQty);
      });
    });

    group('equality', () {
      test('should be equal when the add-ons were picked in another order', () {
        // Arrange
        final a = ItemSelection().toggleAddon('cheese').toggleAddon('olives');
        final b = ItemSelection().toggleAddon('olives').toggleAddon('cheese');

        // Act + Assert
        expect(a, b);
      });
    });
  });
}
