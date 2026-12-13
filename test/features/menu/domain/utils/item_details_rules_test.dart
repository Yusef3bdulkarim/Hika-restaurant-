import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/menu/domain/entities/item_selection.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/utils/item_details_rules.dart';

MenuItem _item({
  String id = 'pizza-margherita',
  String categoryId = 'pizza',
  List<ItemSize> sizes = const [],
  List<Addon> addons = const [],
  FlavorGroup? flavors,
  bool soldOut = false,
}) => MenuItem(
  id: id,
  categoryId: categoryId,
  name: 'صنف',
  isBestSeller: false,
  isNew: false,
  soldOut: soldOut,
  price: sizes.isEmpty ? 100 : null,
  sizes: sizes,
  addons: addons,
  flavors: flavors,
);

ItemSize _size(SizeKey key, {bool soldOut = false}) =>
    ItemSize(key: key, price: 100, soldOut: soldOut);

MenuCategory _category(String id, List<MenuItem> items) =>
    MenuCategory(id: id, name: 'قسم', items: items);

void main() {
  const cheese = Addon(id: 'cheese', name: 'جبنة زيادة', price: 25);
  const olives = Addon(id: 'olives', name: 'زيتون', price: 10);
  const tuna = FlavorOption(id: 'tuna', name: 'تونة');
  const sausage = FlavorOption(id: 'sausage', name: 'سجق');
  const chicken = FlavorOption(id: 'chicken', name: 'فراخ');

  group('reconcile', () {
    final sized = _item(
      sizes: [
        _size(SizeKey.small),
        _size(SizeKey.medium),
        _size(SizeKey.large),
      ],
    );

    test('should preselect again when the chosen size is sold out', () {
      // Arrange
      final selection = ItemSelection(size: SizeKey.large);
      final changed = _item(
        sizes: [
          _size(SizeKey.small),
          _size(SizeKey.medium),
          _size(SizeKey.large, soldOut: true),
        ],
      );

      // Act
      final result = reconcile(changed, selection);

      // Assert
      expect(result.size, SizeKey.medium);
    });

    test('should preselect again when the chosen size is removed', () {
      // Arrange
      final selection = ItemSelection(size: SizeKey.medium);
      final changed = _item(
        sizes: [_size(SizeKey.small), _size(SizeKey.large)],
      );

      // Act
      final result = reconcile(changed, selection);

      // Assert
      expect(result.size, SizeKey.small);
    });

    test('should clear the size when every size is sold out', () {
      // Arrange
      final selection = ItemSelection(size: SizeKey.medium);
      final changed = _item(
        sizes: [
          _size(SizeKey.small, soldOut: true),
          _size(SizeKey.medium, soldOut: true),
        ],
      );

      // Act
      final result = reconcile(changed, selection);

      // Assert
      expect(result.size, isNull);
    });

    test('should clear the size when the item becomes fixed price', () {
      // Arrange
      final selection = ItemSelection(size: SizeKey.medium);

      // Act
      final result = reconcile(_item(), selection);

      // Assert
      expect(result.size, isNull);
    });

    test('should keep the chosen size when it is still available', () {
      // Arrange
      final selection = ItemSelection(size: SizeKey.large);

      // Act
      final result = reconcile(sized, selection);

      // Assert
      expect(result.size, SizeKey.large);
    });

    test('should drop an add-on when it is removed from the item', () {
      // Arrange
      final selection = ItemSelection(addonIds: {'cheese', 'olives'});
      final changed = _item(addons: const [cheese]);

      // Act
      final result = reconcile(changed, selection);

      // Assert
      expect(result.addonIds, {'cheese'});
    });

    test('should drop a flavor when it is removed from the item', () {
      // Arrange
      final selection = ItemSelection(flavorCounts: {'tuna': 1, 'sausage': 2});
      final changed = _item(
        flavors: const FlavorGroup(count: 3, options: [tuna]),
      );

      // Act
      final result = reconcile(changed, selection);

      // Assert
      expect(result.flavorCounts, {'tuna': 1});
    });

    test('should drop every flavor when the item has no flavors', () {
      // Arrange
      final selection = ItemSelection(flavorCounts: {'tuna': 2});

      // Act
      final result = reconcile(_item(), selection);

      // Assert
      expect(result.flavorCounts, isEmpty);
    });

    test('should cut the counts in the item flavor order when the count is lowered', () {
      // Arrange
      final selection = ItemSelection(
        flavorCounts: {'chicken': 1, 'sausage': 2, 'tuna': 1},
      );
      final changed = _item(
        flavors: const FlavorGroup(count: 2, options: [tuna, sausage, chicken]),
      );

      // Act
      final result = reconcile(changed, selection);

      // Assert
      expect(result.flavorCounts, {'tuna': 1, 'sausage': 1});
    });

    test('should keep the note and qty when other choices change', () {
      // Arrange
      final selection = ItemSelection(
        size: SizeKey.large,
        addonIds: {'olives'},
        note: 'بدون بصل',
        qty: 3,
      );
      final changed = _item(
        sizes: [_size(SizeKey.medium)],
        addons: const [cheese],
      );

      // Act
      final result = reconcile(changed, selection);

      // Assert
      expect(
        result,
        ItemSelection(size: SizeKey.medium, note: 'بدون بصل', qty: 3),
      );
    });

    test('should return the same selection when nothing changed', () {
      // Arrange
      final item = _item(
        sizes: [_size(SizeKey.small), _size(SizeKey.medium)],
        addons: const [cheese, olives],
        flavors: const FlavorGroup(count: 3, options: [tuna, sausage]),
      );
      final selection = ItemSelection(
        size: SizeKey.small,
        addonIds: {'cheese'},
        flavorCounts: {'sausage': 2, 'tuna': 1},
        note: 'بدون بصل',
        qty: 2,
      );

      // Act
      final result = reconcile(item, selection);

      // Assert
      expect(result, same(selection));
    });
  });

  group('similarItems', () {
    test('should return the available items of the same category in order when there are some', () {
      // Arrange
      final current = _item(id: 'a');
      final b = _item(id: 'b');
      final c = _item(id: 'c', soldOut: true);
      final d = _item(id: 'd');
      final drink = _item(id: 'x', categoryId: 'drinks');
      final menu = Menu(
        categories: [
          _category('drinks', [drink]),
          _category('pizza', [b, current, c, d]),
        ],
        meals: const [],
      );

      // Act
      final result = similarItems(menu, current);

      // Assert
      expect(result, [b, d]);
    });

    test('should leave out an item when every size is sold out', () {
      // Arrange
      final current = _item(id: 'a');
      final allOut = _item(
        id: 'b',
        sizes: [_size(SizeKey.small, soldOut: true)],
      );
      final menu = Menu(
        categories: [
          _category('pizza', [current, allOut]),
        ],
        meals: const [],
      );

      // Act
      final result = similarItems(menu, current);

      // Assert
      expect(result, isEmpty);
    });

    test('should return at most 3 items when the category has more', () {
      // Arrange
      final current = _item(id: 'a');
      final others = [
        for (final id in ['b', 'c', 'd', 'e']) _item(id: id),
      ];
      final menu = Menu(
        categories: [
          _category('pizza', [current, ...others]),
        ],
        meals: const [],
      );

      // Act
      final result = similarItems(menu, current);

      // Assert
      expect(result, others.take(3).toList());
    });

    test('should return empty when the item is alone in its category', () {
      // Arrange
      final current = _item(id: 'a');
      final menu = Menu(
        categories: [
          _category('pizza', [current]),
        ],
        meals: const [],
      );

      // Act
      final result = similarItems(menu, current);

      // Assert
      expect(result, isEmpty);
    });

    test('should return empty when the category is not in the menu', () {
      // Arrange
      final current = _item(id: 'a');
      final menu = Menu(
        categories: [
          _category('drinks', [_item(id: 'x', categoryId: 'drinks')]),
        ],
        meals: const [],
      );

      // Act
      final result = similarItems(menu, current);

      // Assert
      expect(result, isEmpty);
    });
  });
}
