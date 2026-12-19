import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/utils/line_breakdown.dart';
import 'package:hika_app/features/menu/domain/entities/item_selection.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/utils/item_pricing.dart';

final _now = DateTime(2026, 12, 19, 12);

const _medium = ItemSize(key: SizeKey.medium, price: 245, soldOut: false);
const _large = ItemSize(key: SizeKey.large, price: 290, soldOut: false);

const _flavors = FlavorGroup(
  count: 3,
  options: [
    FlavorOption(id: 'ranch', name: 'رانش'),
    FlavorOption(id: 'bbq', name: 'باربكيو'),
  ],
);

/// 15 percent off until tomorrow, when [onOffer].
MenuItem _item({
  String id = 'pizza',
  String name = 'بيتزا ميكس لحوم',
  List<ItemSize> sizes = const [_medium, _large],
  List<Addon> addons = const [
    Addon(id: 'potato', name: 'بطاطس بالجبن', price: 25),
    Addon(id: 'cheese', name: 'جبنة موتزاريلا زيادة', price: 30),
  ],
  bool onOffer = false,
  bool soldOut = false,
}) => MenuItem(
  id: id,
  categoryId: 'food',
  name: name,
  price: sizes.isEmpty ? 120 : null,
  sizes: sizes,
  addons: addons,
  flavors: _flavors,
  discount: onOffer
      ? ItemDiscount(percent: 15, endsAt: _now.add(const Duration(days: 1)))
      : null,
  isBestSeller: false,
  isNew: false,
  soldOut: soldOut,
);

Menu _menu(List<MenuItem> items) => Menu(
  categories: [MenuCategory(id: 'food', name: 'الأكل', items: items)],
  meals: const [],
);

/// Its own price is never the live one, so a test sees which one is used.
ItemLine _line({
  SizeKey? size = SizeKey.medium,
  List<String> addonIds = const [],
  Map<String, int> flavorCounts = const {},
  String? note,
  int qty = 1,
}) => ItemLine(
  itemId: 'pizza',
  name: 'بيتزا ميكس لحوم',
  qty: qty,
  unitPrice: 999,
  size: size,
  addonIds: addonIds,
  flavorCounts: flavorCounts,
  note: note,
);

MealLine _mealLine(List<MealPick> picks, {String? note}) => MealLine(
  mealId: 'meal',
  name: 'وجبة الفرد',
  picks: picks,
  qty: 1,
  unitPrice: 190,
  note: note,
);

void main() {
  group('lineBreakdown', () {
    group('item line', () {
      for (final (label, onOffer) in [
        ('has no offer', false),
        ('is on offer', true),
      ]) {
        test('should have rows that add up to the live unit price when the '
            'item $label', () {
          // Arrange
          final item = _item(onOffer: onOffer);
          final line = _line(addonIds: const ['potato', 'cheese'], qty: 2);

          // Act
          final breakdown = lineBreakdown(line, _menu([item]), _now);

          // Assert
          final rows = [
            breakdown.size!.price!,
            for (final addon in breakdown.addons) addon.price!,
          ].fold(0, (sum, price) => sum + price);
          final live = unitPrice(
            item,
            ItemSelection(
              size: SizeKey.medium,
              addonIds: const {'potato', 'cheese'},
            ),
            _now,
          );
          expect(rows, live);
          expect(breakdown.unitPrice, live);
        });
      }

      test('should give the size at its own price when there is no offer', () {
        // Act
        final breakdown = lineBreakdown(_line(), _menu([_item()]), _now);

        // Assert
        expect(breakdown.size, (key: SizeKey.medium, price: 245));
      });

      test('should round the size price down when the item is on offer', () {
        // Act
        final breakdown = lineBreakdown(
          _line(),
          _menu([_item(onOffer: true)]),
          _now,
        );

        // Assert: 245 less 15 percent is 208.25.
        expect(breakdown.size, (key: SizeKey.medium, price: 208));
      });

      test('should give the add-ons at full price in menu order when the '
          'item is on offer', () {
        // Act
        final breakdown = lineBreakdown(
          _line(addonIds: const ['cheese', 'potato']),
          _menu([_item(onOffer: true)]),
          _now,
        );

        // Assert
        expect(breakdown.addons, [
          (name: 'بطاطس بالجبن', price: 25),
          (name: 'جبنة موتزاريلا زيادة', price: 30),
        ]);
      });

      test('should give the flavors with their counts when there are some', () {
        // Act
        final breakdown = lineBreakdown(
          _line(flavorCounts: const {'bbq': 1, 'ranch': 2}),
          _menu([_item()]),
          _now,
        );

        // Assert
        expect(breakdown.flavors, [
          (name: 'رانش', count: 2),
          (name: 'باربكيو', count: 1),
        ]);
      });

      test('should give the note when the line has one', () {
        // Act
        final breakdown = lineBreakdown(
          _line(note: 'بدون بصل'),
          _menu([_item()]),
          _now,
        );

        // Assert
        expect(breakdown.note, 'بدون بصل');
      });

      for (final (label, sizes, size, price) in [
        ('one size', const [_medium], SizeKey.medium, 245),
        ('a fixed price', const <ItemSize>[], null, 120),
      ]) {
        test('should have no size row when the item has $label', () {
          // Act
          final breakdown = lineBreakdown(
            _line(size: size),
            _menu([_item(sizes: sizes)]),
            _now,
          );

          // Assert
          expect(breakdown.size, isNull);
        });

        test('should have the price of the item in the unit price when it has '
            '$label and add-ons', () {
          // Act
          final breakdown = lineBreakdown(
            _line(size: size, addonIds: const ['potato']),
            _menu([_item(sizes: sizes)]),
            _now,
          );

          // Assert
          expect(breakdown.unitPrice, price + 25);
          expect(breakdown.addons, [(name: 'بطاطس بالجبن', price: 25)]);
        });
      }

      test('should have no rows when nothing is chosen', () {
        // Act
        final breakdown = lineBreakdown(
          _line(size: null),
          _menu([_item(sizes: const [])]),
          _now,
        );

        // Assert
        expect(breakdown.size, isNull);
        expect(breakdown.flavors, isEmpty);
        expect(breakdown.addons, isEmpty);
        expect(breakdown.parts, isEmpty);
        expect(breakdown.note, isNull);
      });

      test('should keep the prices when the item is sold out', () {
        // Act
        final breakdown = lineBreakdown(
          _line(),
          _menu([_item(soldOut: true)]),
          _now,
        );

        // Assert
        expect(breakdown.unitPrice, 245);
        expect(breakdown.size, (key: SizeKey.medium, price: 245));
      });

      test('should leave an add-on out, and the rest with no price, when it is '
          'gone from the menu', () {
        // Act
        final breakdown = lineBreakdown(
          _line(addonIds: const ['gone', 'potato']),
          _menu([_item()]),
          _now,
        );

        // Assert
        expect(breakdown.addons, [(name: 'بطاطس بالجبن', price: null)]);
        expect(breakdown.size, (key: SizeKey.medium, price: null));
        expect(breakdown.unitPrice, isNull);
      });

      test('should leave a flavor out, and the rest with no price, when it is '
          'gone from the menu', () {
        // Act
        final breakdown = lineBreakdown(
          _line(flavorCounts: const {'gone': 1, 'ranch': 2}),
          _menu([_item()]),
          _now,
        );

        // Assert
        expect(breakdown.flavors, [(name: 'رانش', count: 2)]);
        expect(breakdown.size, (key: SizeKey.medium, price: null));
        expect(breakdown.unitPrice, isNull);
      });

      test('should keep the size, and every row with no price, when the size '
          'is gone from the menu', () {
        // Act
        final breakdown = lineBreakdown(
          _line(size: SizeKey.small, addonIds: const ['potato']),
          _menu([_item()]),
          _now,
        );

        // Assert
        expect(breakdown.size, (key: SizeKey.small, price: null));
        expect(breakdown.addons, [(name: 'بطاطس بالجبن', price: null)]);
        expect(breakdown.unitPrice, isNull);
      });

      for (final (label, menu) in [
        ('the menu is null', null),
        ('the item is gone from the menu', _menu(const [])),
      ]) {
        test('should give only the size with no price and the note when '
            '$label', () {
          // Arrange
          final line = _line(
            addonIds: const ['potato'],
            flavorCounts: const {'ranch': 3},
            note: 'بدون بصل',
          );

          // Act
          final breakdown = lineBreakdown(line, menu, _now);

          // Assert
          expect(breakdown.size, (key: SizeKey.medium, price: null));
          expect(breakdown.note, 'بدون بصل');
          expect(breakdown.flavors, isEmpty);
          expect(breakdown.addons, isEmpty);
          expect(breakdown.unitPrice, isNull);
        });
      }
    });

    group('meal line', () {
      const rocketPick = MealPick(itemId: 'rocket');
      const pizzaPick = MealPick(itemId: 'pizza', size: SizeKey.large);
      final rocket = _item(id: 'rocket', name: 'صاروخ جمبري', sizes: const []);

      test('should give the parts in slot order with their size', () {
        // Act
        final breakdown = lineBreakdown(
          _mealLine(const [rocketPick, pizzaPick]),
          _menu([_item(), rocket]),
          _now,
        );

        // Assert
        expect(breakdown.parts, [
          (name: 'صاروخ جمبري', size: null),
          (name: 'بيتزا ميكس لحوم', size: SizeKey.large),
        ]);
      });

      test('should have no price when the line is a meal', () {
        // Act
        final breakdown = lineBreakdown(
          _mealLine(const [pizzaPick]),
          _menu([_item()]),
          _now,
        );

        // Assert
        expect(breakdown.unitPrice, isNull);
        expect(breakdown.size, isNull);
        expect(breakdown.addons, isEmpty);
      });

      test('should give only the note when the menu is null', () {
        // Act
        final breakdown = lineBreakdown(
          _mealLine(const [rocketPick], note: 'بدون شطة'),
          null,
          _now,
        );

        // Assert
        expect(breakdown.parts, isEmpty);
        expect(breakdown.note, 'بدون شطة');
      });
    });
  });

  group('hasNoExtras', () {
    final plain = _item(sizes: const []);

    for (final (label, item, size) in [
      ('a fixed price', plain, null),
      ('one size', _item(sizes: const [_medium]), SizeKey.medium),
    ]) {
      test('should be true when nothing is chosen on an item with $label that '
          'can take add-ons', () {
        // Act
        final result = hasNoExtras(_line(size: size), _menu([item]));

        // Assert
        expect(result, isTrue);
      });
    }

    for (final (label, line, menu) in <(String, CartLine, Menu?)>[
      (
        'an add-on is chosen',
        _line(size: null, addonIds: ['potato']),
        _menu([plain]),
      ),
      (
        'the chosen add-on is gone from the menu',
        _line(size: null, addonIds: ['gone']),
        _menu([plain]),
      ),
      (
        'the flavors are chosen',
        _line(size: null, flavorCounts: {'ranch': 3}),
        _menu([plain]),
      ),
      ('the size has a row', _line(), _menu([_item()])),
      ('the menu is null', _line(size: null), null),
      ('the item is gone from the menu', _line(size: null), _menu(const [])),
      (
        'the item takes no add-ons',
        _line(size: null),
        _menu([_item(sizes: const [], addons: const [])]),
      ),
      ('the line is a meal', _mealLine(const []), _menu([plain])),
    ]) {
      test('should be false when $label', () {
        // Act
        final result = hasNoExtras(line, menu);

        // Assert
        expect(result, isFalse);
      });
    }
  });
}
