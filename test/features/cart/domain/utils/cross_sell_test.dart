import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/utils/cross_sell.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

const _medium = ItemSize(key: SizeKey.medium, price: 20, soldOut: false);
const _large = ItemSize(key: SizeKey.large, price: 30, soldOut: false);
const _cheese = Addon(id: 'cheese', name: 'جبنة', price: 10);
const _flavors = FlavorGroup(
  count: 1,
  options: [FlavorOption(id: 'ranch', name: 'رانش')],
);

MenuItem _item({
  String id = 'fries',
  List<ItemSize> sizes = const [],
  List<Addon> addons = const [],
  FlavorGroup? flavors,
  bool soldOut = false,
  bool showInCart = true,
}) => MenuItem(
  id: id,
  categoryId: 'extras',
  name: 'صنف $id',
  price: sizes.isEmpty ? 25 : null,
  sizes: sizes,
  addons: addons,
  flavors: flavors,
  isBestSeller: false,
  isNew: false,
  soldOut: soldOut,
  showInCart: showInCart,
);

/// One category per list.
Menu _menu(List<List<MenuItem>> categories) => Menu(
  categories: [
    for (final (index, items) in categories.indexed)
      MenuCategory(id: 'category-$index', name: 'قسم $index', items: items),
  ],
  meals: const [],
);

ItemLine _line({
  String itemId = 'fries',
  List<String> addonIds = const [],
  String? note,
}) => ItemLine(
  itemId: itemId,
  name: 'صنف $itemId',
  qty: 1,
  unitPrice: 25,
  addonIds: addonIds,
  note: note,
);

void main() {
  group('isCrossSell', () {
    test('should be true when the item is flagged with a fixed price', () {
      // Act
      final result = isCrossSell(_item());

      // Assert
      expect(result, isTrue);
    });

    test('should be true when the item has add-ons only', () {
      // Act
      final result = isCrossSell(_item(addons: const [_cheese]));

      // Assert
      expect(result, isTrue);
    });

    test('should be false when the item is not flagged', () {
      // Act
      final result = isCrossSell(_item(showInCart: false));

      // Assert
      expect(result, isFalse);
    });

    test('should be false when the item is sold out', () {
      // Act
      final result = isCrossSell(_item(soldOut: true));

      // Assert
      expect(result, isFalse);
    });

    test('should be false when the item has several sizes', () {
      // Act
      final result = isCrossSell(_item(sizes: const [_medium, _large]));

      // Assert
      expect(result, isFalse);
    });

    test('should be false when the item has one size', () {
      // Act
      final result = isCrossSell(_item(sizes: const [_medium]));

      // Assert
      expect(result, isFalse);
    });

    test('should be false when the item has flavors', () {
      // Act
      final result = isCrossSell(_item(flavors: _flavors));

      // Assert
      expect(result, isFalse);
    });
  });

  group('pickCrossSell', () {
    // Six that pass, with items that do not between them. The ids are not in
    // alphabetical order, so only the menu order gives the expected lists.
    final sixPass = _menu([
      [_item(id: 'pizza', showInCart: false), _item(), _item(id: 'cola')],
      [
        _item(id: 'onion', soldOut: true),
        _item(id: 'ranch'),
        _item(id: 'bbq'),
        _item(id: 'water'),
        _item(id: 'salad'),
      ],
    ]);

    test('should take the first four in menu order when more pass', () {
      // Act
      final ids = pickCrossSell(sixPass, Cart.empty);

      // Assert
      expect(ids, ['fries', 'cola', 'ranch', 'bbq']);
    });

    test('should bring the fifth in when one of the first is in the cart', () {
      // Arrange
      final cart = Cart(lines: [_line(itemId: 'cola')]);

      // Act
      final ids = pickCrossSell(sixPass, cart);

      // Assert
      expect(ids, ['fries', 'ranch', 'bbq', 'water']);
    });

    test('should leave an item out when its plain line is in the cart', () {
      // Arrange
      final menu = _menu([
        [_item()],
      ]);
      final cart = Cart(lines: [_line()]);

      // Act
      final ids = pickCrossSell(menu, cart);

      // Assert
      expect(ids, isEmpty);
    });

    test('should leave an item out when its line has a note', () {
      // Arrange
      final menu = _menu([
        [_item()],
      ]);
      final cart = Cart(lines: [_line(note: 'من غير ملح')]);

      // Act
      final ids = pickCrossSell(menu, cart);

      // Assert
      expect(ids, isEmpty);
    });

    test('should leave an item out when its line has add-ons', () {
      // Arrange
      final menu = _menu([
        [
          _item(addons: const [_cheese]),
        ],
      ]);
      final cart = Cart(
        lines: [
          _line(addonIds: const ['cheese']),
        ],
      );

      // Act
      final ids = pickCrossSell(menu, cart);

      // Assert
      expect(ids, isEmpty);
    });

    test('should keep an item when it is only a meal part in the cart', () {
      // Arrange
      final menu = _menu([
        [_item()],
      ]);
      final cart = Cart(
        lines: [
          MealLine(
            mealId: 'meal',
            name: 'وجبة التوفير',
            picks: const [MealPick(itemId: 'fries')],
            qty: 1,
            unitPrice: 200,
          ),
        ],
      );

      // Act
      final ids = pickCrossSell(menu, cart);

      // Assert
      expect(ids, ['fries']);
    });

    test('should be empty when no item passes', () {
      // Arrange
      final menu = _menu([
        [_item(showInCart: false), _item(id: 'cola', soldOut: true)],
      ]);

      // Act
      final ids = pickCrossSell(menu, Cart.empty);

      // Assert
      expect(ids, isEmpty);
    });

    test('should be empty when the menu is empty', () {
      // Act
      final ids = pickCrossSell(_menu(const []), Cart.empty);

      // Assert
      expect(ids, isEmpty);
    });
  });
}
