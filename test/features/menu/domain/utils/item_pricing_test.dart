import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/menu/domain/entities/item_selection.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/utils/item_pricing.dart';

void main() {
  final now = DateTime(2026, 12, 13, 12);

  MenuItem item({
    int? price,
    List<ItemSize> sizes = const [],
    List<Addon> addons = const [],
    FlavorGroup? flavors,
    ItemDiscount? discount,
    bool soldOut = false,
  }) => MenuItem(
    id: 'pizza-margherita',
    categoryId: 'pizza',
    name: 'بيتزا مارجريتا',
    isBestSeller: false,
    isNew: false,
    soldOut: soldOut,
    price: price,
    sizes: sizes,
    addons: addons,
    flavors: flavors,
    discount: discount,
  );

  const small = ItemSize(key: SizeKey.small, price: 99, soldOut: false);
  const medium = ItemSize(key: SizeKey.medium, price: 149, soldOut: false);
  const large = ItemSize(key: SizeKey.large, price: 199, soldOut: false);
  final sized = item(sizes: const [small, medium, large]);

  const cheese = Addon(id: 'cheese', name: 'جبنة زيادة', price: 25);
  const olives = Addon(id: 'olives', name: 'زيتون', price: 10);

  final sarokh = item(
    price: 90,
    flavors: const FlavorGroup(
      count: 3,
      options: [
        FlavorOption(id: 'tuna', name: 'تونة'),
        FlavorOption(id: 'sausage', name: 'سجق'),
      ],
    ),
  );

  ItemDiscount discountEnding(DateTime endsAt, {int percent = 15}) =>
      ItemDiscount(percent: percent, endsAt: endsAt);

  group('unitPrice', () {
    test('should be the fixed price when the item has no sizes', () {
      // Act
      final price = unitPrice(item(price: 90), ItemSelection(), now);

      // Assert
      expect(price, 90);
    });

    test('should be the chosen size price when the item is sized', () {
      // Act
      final price = unitPrice(sized, ItemSelection(size: SizeKey.large), now);

      // Assert
      expect(price, 199);
    });

    test(
      'should add every add-on price to the base when add-ons are chosen',
      () {
        // Arrange
        final withAddons = item(
          sizes: const [small, medium],
          addons: const [cheese, olives],
        );

        // Act
        final price = unitPrice(
          withAddons,
          ItemSelection(size: SizeKey.medium, addonIds: {'cheese', 'olives'}),
          now,
        );

        // Assert
        expect(price, 149 + 25 + 10);
      },
    );

    test('should take the discount off the base only rounded down when it is active', () {
      // Arrange
      final discounted = item(
        sizes: const [medium],
        addons: const [cheese],
        discount: discountEnding(now.add(const Duration(hours: 1))),
      );

      // Act
      final price = unitPrice(
        discounted,
        ItemSelection(size: SizeKey.medium, addonIds: {'cheese'}),
        now,
      );

      // Assert: 149 × 85 / 100 = 126.65 → 126, add-on at full price
      expect(price, 126 + 25);
    });

    test('should ignore the discount when it has ended', () {
      // Arrange
      final expired = item(price: 90, discount: discountEnding(now));

      // Act
      final price = unitPrice(expired, ItemSelection(), now);

      // Assert
      expect(price, 90);
    });

    test('should throw StateError when a sized item has no size chosen', () {
      // Act
      int act() => unitPrice(sized, ItemSelection(), now);

      // Assert
      expect(act, throwsStateError);
    });

    test('should throw StateError when the chosen size is not on the item', () {
      // Arrange
      final noLarge = item(sizes: const [small, medium]);

      // Act
      int act() => unitPrice(noLarge, ItemSelection(size: SizeKey.large), now);

      // Assert
      expect(act, throwsStateError);
    });

    test('should throw StateError when an add-on is not on the item', () {
      // Act
      int act() => unitPrice(
        item(price: 90, addons: const [cheese]),
        ItemSelection(addonIds: {'olives'}),
        now,
      );

      // Assert
      expect(act, throwsStateError);
    });
  });

  group('fullUnitPrice', () {
    test('should be the size price plus the add-ons when a discount runs', () {
      // Arrange
      final discounted = item(
        sizes: const [small, medium],
        addons: const [cheese, olives],
        discount: discountEnding(now.add(const Duration(hours: 1))),
      );

      // Act
      final price = fullUnitPrice(
        discounted,
        ItemSelection(size: SizeKey.medium, addonIds: {'cheese'}),
      );

      // Assert
      expect(price, 149 + 25);
    });

    test('should be the fixed price when the item has no sizes', () {
      // Act
      final price = fullUnitPrice(item(price: 90), ItemSelection());

      // Assert
      expect(price, 90);
    });
  });

  group('totalPrice', () {
    test('should be the unit price times the qty when qty is above 1', () {
      // Arrange
      final withAddon = item(price: 90, addons: const [cheese]);

      // Act
      final total = totalPrice(
        withAddon,
        ItemSelection(addonIds: {'cheese'}, qty: 3),
        now,
      );

      // Assert
      expect(total, (90 + 25) * 3);
    });
  });

  group('missingFlavors', () {
    test('should be 0 when the item has no flavors', () {
      // Act
      final missing = missingFlavors(item(price: 90), ItemSelection());

      // Assert
      expect(missing, 0);
    });

    test('should be the count left to pick when some flavors are picked', () {
      // Act
      final missing = missingFlavors(
        sarokh,
        ItemSelection(flavorCounts: {'tuna': 1}),
      );

      // Assert
      expect(missing, 2);
    });

    test('should be 0 when every flavor is picked', () {
      // Act
      final missing = missingFlavors(
        sarokh,
        ItemSelection(flavorCounts: {'tuna': 2, 'sausage': 1}),
      );

      // Assert
      expect(missing, 0);
    });
  });

  group('canAdd', () {
    test('should be true when the selection is complete', () {
      // Act
      final ok = canAdd(
        sarokh,
        ItemSelection(flavorCounts: {'tuna': 2, 'sausage': 1}),
      );

      // Assert
      expect(ok, isTrue);
    });

    test('should be false when the item is sold out', () {
      // Act
      final ok = canAdd(item(price: 90, soldOut: true), ItemSelection());

      // Assert
      expect(ok, isFalse);
    });

    test('should be false when a sized item has no size chosen', () {
      // Act
      final ok = canAdd(sized, ItemSelection());

      // Assert
      expect(ok, isFalse);
    });

    test('should be false when the chosen size is sold out', () {
      // Arrange
      final mediumOut = item(
        sizes: const [
          small,
          ItemSize(key: SizeKey.medium, price: 149, soldOut: true),
        ],
      );

      // Act
      final ok = canAdd(mediumOut, ItemSelection(size: SizeKey.medium));

      // Assert
      expect(ok, isFalse);
    });

    test('should be false when the chosen size is not on the item', () {
      // Act
      final ok = canAdd(
        item(sizes: const [small]),
        ItemSelection(size: SizeKey.large),
      );

      // Assert
      expect(ok, isFalse);
    });

    test('should be false when a fixed price item has a size chosen', () {
      // Act
      final ok = canAdd(item(price: 90), ItemSelection(size: SizeKey.small));

      // Assert
      expect(ok, isFalse);
    });

    test('should be false when flavors are missing', () {
      // Act
      final ok = canAdd(sarokh, ItemSelection(flavorCounts: {'tuna': 2}));

      // Assert
      expect(ok, isFalse);
    });

    test('should be false when more flavors than the count are picked', () {
      // Act
      final ok = canAdd(sarokh, ItemSelection(flavorCounts: {'tuna': 4}));

      // Assert
      expect(ok, isFalse);
    });

    test('should be false when a flavor is not on the item', () {
      // Act
      final ok = canAdd(
        sarokh,
        ItemSelection(flavorCounts: {'tuna': 2, 'cheese': 1}),
      );

      // Assert
      expect(ok, isFalse);
    });

    test('should be false when an add-on is not on the item', () {
      // Act
      final ok = canAdd(
        item(price: 90, addons: const [cheese]),
        ItemSelection(addonIds: {'olives'}),
      );

      // Assert
      expect(ok, isFalse);
    });
  });

  group('toLine', () {
    test('should copy every selection field and the unit price when the selection is complete', () {
      // Arrange
      final full = item(
        sizes: const [small, medium],
        addons: const [cheese, olives],
        flavors: const FlavorGroup(
          count: 2,
          options: [FlavorOption(id: 'tuna', name: 'تونة')],
        ),
        discount: discountEnding(now.add(const Duration(days: 1)), percent: 10),
      );
      final selection = ItemSelection(
        size: SizeKey.small,
        addonIds: {'olives', 'cheese'},
        flavorCounts: {'tuna': 2},
        note: '  بدون بصل  ',
        qty: 2,
      );

      // Act
      final line = toLine(full, selection, now);

      // Assert: 99 × 90 / 100 = 89.1 → 89, add-ons 35
      expect(
        line,
        ItemLine(
          itemId: 'pizza-margherita',
          name: 'بيتزا مارجريتا',
          size: SizeKey.small,
          addonIds: const ['cheese', 'olives'],
          flavorCounts: const {'tuna': 2},
          note: 'بدون بصل',
          qty: 2,
          unitPrice: 89 + 35,
        ),
      );
    });

    test('should give the same key when two selections are equal', () {
      // Arrange
      final withAddons = item(price: 90, addons: const [cheese, olives]);
      final first = ItemSelection(addonIds: {'cheese', 'olives'});
      final second = ItemSelection(addonIds: {'olives', 'cheese'}, qty: 4);

      // Act
      final a = toLine(withAddons, first, now);
      final b = toLine(withAddons, second, now);

      // Assert
      expect(a.key, b.key);
    });

    test('should throw StateError when the selection cannot be added', () {
      // Act
      ItemLine act() => toLine(sized, ItemSelection(), now);

      // Assert
      expect(act, throwsStateError);
    });
  });
}
