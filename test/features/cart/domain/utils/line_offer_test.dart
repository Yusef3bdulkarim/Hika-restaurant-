import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/utils/line_offer.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

final _now = DateTime(2026, 12, 19, 12);

const _sizes = [
  ItemSize(key: SizeKey.medium, price: 200, soldOut: false),
  ItemSize(key: SizeKey.large, price: 300, soldOut: false),
];

/// 15 percent off, until tomorrow by default.
MenuItem _item({
  String id = 'feteer',
  List<ItemSize> sizes = _sizes,
  int? price,
  bool soldOut = false,
  bool onOffer = true,
  DateTime? endsAt,
}) => MenuItem(
  id: id,
  categoryId: 'food',
  name: 'فطير ميكس جبن',
  price: price,
  sizes: sizes,
  addons: const [
    Addon(id: 'cheese', name: 'جبنة', price: 20),
    Addon(id: 'olives', name: 'زيتون', price: 10),
  ],
  discount: onOffer
      ? ItemDiscount(
          percent: 15,
          endsAt: endsAt ?? _now.add(const Duration(days: 1)),
        )
      : null,
  isBestSeller: false,
  isNew: false,
  soldOut: soldOut,
);

Menu _menu(List<MenuItem> items) => Menu(
  categories: [MenuCategory(id: 'food', name: 'الأكل', items: items)],
  meals: const [],
);

ItemLine _line({
  String itemId = 'feteer',
  SizeKey? size = SizeKey.large,
  int unitPrice = 255,
  List<String> addonIds = const [],
  int qty = 1,
}) => ItemLine(
  itemId: itemId,
  name: 'فطير ميكس جبن',
  qty: qty,
  unitPrice: unitPrice,
  size: size,
  addonIds: addonIds,
);

void main() {
  group('priceBeforeOffer', () {
    test('should be the full price of the size when the item is on offer', () {
      // Act
      final old = priceBeforeOffer(_line(), _menu([_item()]), _now);

      // Assert
      expect(old, 300);
    });

    test('should be the item price when the item has one price', () {
      // Act
      final old = priceBeforeOffer(
        _line(size: null, unitPrice: 85),
        _menu([_item(sizes: const [], price: 100)]),
        _now,
      );

      // Assert
      expect(old, 100);
    });

    test('should add the add-ons at full price when the line has some', () {
      // Act
      final old = priceBeforeOffer(
        _line(unitPrice: 255 + 30, addonIds: const ['cheese', 'olives']),
        _menu([_item()]),
        _now,
      );

      // Assert
      expect(old, 330);
    });

    test('should add up to the savings of the server over the lines', () {
      // Arrange
      final menu = _menu([
        _item(),
        _item(id: 'sauce', sizes: const [], price: 65),
        _item(id: 'cola', sizes: const [], price: 25, onOffer: false),
      ]);
      final lines = [
        _line(qty: 2),
        _line(unitPrice: 170 + 20, size: SizeKey.medium, addonIds: ['cheese']),
        _line(itemId: 'sauce', size: null, unitPrice: 55, qty: 3),
        _line(itemId: 'cola', size: null, unitPrice: 25, qty: 4),
      ];

      // Act
      final saved = lines.fold(0, (sum, line) {
        final old = priceBeforeOffer(line, menu, _now);
        return sum + (old == null ? 0 : old - line.unitPrice) * line.qty;
      });

      // Assert: `offerSaving` takes 45, 30 and 10 (65 → 55.25 → 55) off a piece.
      expect(saved, 45 * 2 + 30 + 10 * 3);
    });

    for (final (name, line, menu) in <(String, CartLine, Menu?)>[
      (
        'the item has no offer',
        _line(unitPrice: 300),
        _menu([_item(onOffer: false)]),
      ),
      (
        'the offer has ended',
        _line(unitPrice: 300),
        _menu([_item(endsAt: _now)]),
      ),
      (
        'the line is not at the live price',
        _line(unitPrice: 270),
        _menu([_item()]),
      ),
      ('the item is sold out', _line(), _menu([_item(soldOut: true)])),
      ('the size is gone', _line(size: SizeKey.small), _menu([_item()])),
      (
        'an add-on is gone',
        _line(addonIds: const ['potato']),
        _menu([_item()]),
      ),
      ('the item is gone', _line(), _menu(const [])),
      ('the menu is not loaded', _line(), null),
      (
        'the line is a meal',
        MealLine(
          mealId: 'meal',
          name: 'وجبة التوفير',
          picks: const [MealPick(itemId: 'feteer', size: SizeKey.large)],
          qty: 1,
          unitPrice: 255,
        ),
        _menu([_item()]),
      ),
    ]) {
      test('should be null when $name', () {
        // Act
        final old = priceBeforeOffer(line, menu, _now);

        // Assert
        expect(old, isNull);
      });
    }
  });
}
