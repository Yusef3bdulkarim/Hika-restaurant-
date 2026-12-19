import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/domain/utils/line_edit.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

const _ok = LineOk(unitPrice: 60);
const _priceChanged = LinePriceChanged(unitPrice: 70, oldUnitPrice: 60);
const _soldOut = LineSoldOut(unitPrice: 60);
const _partOut = LineMealPartOut(unitPrice: 200, outItemId: 'shrimp');
const _removed = LineRemoved();

const _medium = ItemSize(key: SizeKey.medium, price: 60, soldOut: false);
const _large = ItemSize(key: SizeKey.large, price: 80, soldOut: false);
const _largeOut = ItemSize(key: SizeKey.large, price: 80, soldOut: true);
const _cheese = Addon(id: 'cheese', name: 'جبنة', price: 10);
const _flavors = FlavorGroup(
  count: 1,
  options: [FlavorOption(id: 'ranch', name: 'رانش')],
);

MenuItem _item({
  String id = 'pizza',
  List<ItemSize> sizes = const [],
  List<Addon> addons = const [],
  FlavorGroup? flavors,
  bool soldOut = false,
}) => MenuItem(
  id: id,
  categoryId: 'food',
  name: 'صنف $id',
  price: sizes.isEmpty ? 45 : null,
  sizes: sizes,
  addons: addons,
  flavors: flavors,
  isBestSeller: false,
  isNew: false,
  soldOut: soldOut,
);

MealSlot _slot(String name, List<MenuItem> items, {bool fixed = false}) {
  final options = [
    for (final item in items) MealOption(item: item, priceDiff: 0),
  ];
  return MealSlot(
    name: name,
    fixed: fixed,
    options: options,
    defaultOption: options.first,
  );
}

Menu _menu({List<MenuItem> items = const [], List<MealSlot>? slots}) => Menu(
  categories: [MenuCategory(id: 'food', name: 'الأكل', items: items)],
  meals: [
    if (slots != null)
      Meal(
        id: 'meal',
        name: 'وجبة التوفير',
        price: 200,
        soldOut: false,
        slots: slots,
      ),
  ],
);

ItemLine _itemLine({
  SizeKey? size,
  List<String> addonIds = const [],
  Map<String, int> flavorCounts = const {},
  String? note,
}) => ItemLine(
  itemId: 'pizza',
  name: 'بيتزا سجق',
  qty: 1,
  unitPrice: 60,
  size: size,
  addonIds: addonIds,
  flavorCounts: flavorCounts,
  note: note,
);

MealLine _mealLine({
  List<MealPick> picks = const [MealPick(itemId: 'shrimp')],
  String? note,
}) => MealLine(
  mealId: 'meal',
  name: 'وجبة التوفير',
  picks: picks,
  qty: 1,
  unitPrice: 200,
  note: note,
);

void main() {
  final chicken = _item(id: 'chicken');
  final shrimp = _item(id: 'shrimp');
  final shrimpOut = _item(id: 'shrimp', soldOut: true);

  group('canEditLine', () {
    group('by status', () {
      final sized = _menu(
        items: [
          _item(sizes: const [_medium, _large]),
        ],
      );
      final largeLine = _itemLine(size: SizeKey.large, note: 'بدون بصل');

      for (final (label, status) in [
        ('there is no answer yet', null),
        ('the line is ok', _ok),
        ('the price changed', _priceChanged),
      ]) {
        test('should be true for an item with choices when $label', () {
          // Act
          final canEdit = canEditLine(largeLine, sized, status);

          // Assert
          expect(canEdit, isTrue);
        });

        test('should be false for a plain item when $label', () {
          // Act
          final canEdit = canEditLine(
            _itemLine(),
            _menu(items: [_item()]),
            status,
          );

          // Assert
          expect(canEdit, isFalse);
        });
      }

      test('should be true when a meal part is sold out', () {
        // Arrange
        final menu = _menu(
          items: [shrimpOut, chicken],
          slots: [
            _slot('الصاروخ', [shrimpOut, chicken]),
          ],
        );

        // Act
        final canEdit = canEditLine(_mealLine(), menu, _partOut);

        // Assert
        expect(canEdit, isTrue);
      });

      test('should be true when only the size is sold out', () {
        // Arrange
        final menu = _menu(
          items: [
            _item(sizes: const [_medium, _largeOut]),
          ],
        );

        // Act
        final canEdit = canEditLine(largeLine, menu, _soldOut);

        // Assert
        expect(canEdit, isTrue);
      });

      test('should be false when the whole item is sold out', () {
        // Arrange
        final menu = _menu(
          items: [
            _item(sizes: const [_medium, _largeOut], soldOut: true),
          ],
        );

        // Act
        final canEdit = canEditLine(largeLine, menu, _soldOut);

        // Assert
        expect(canEdit, isFalse);
      });

      test('should be false when the menu still has the sold out size', () {
        // Act
        final canEdit = canEditLine(largeLine, sized, _soldOut);

        // Assert
        expect(canEdit, isFalse);
      });

      test('should be false when the whole meal is sold out', () {
        // Arrange
        final menu = _menu(
          items: [shrimp, chicken],
          slots: [
            _slot('الصاروخ', [shrimp, chicken]),
          ],
        );

        // Act
        final canEdit = canEditLine(_mealLine(), menu, _soldOut);

        // Assert
        expect(canEdit, isFalse);
      });

      test('should be false when the item line is removed', () {
        // Act
        final canEdit = canEditLine(largeLine, sized, _removed);

        // Assert
        expect(canEdit, isFalse);
      });

      test('should be false when the meal line is removed', () {
        // Arrange
        final menu = _menu(
          items: [shrimp, chicken],
          slots: [
            _slot('الصاروخ', [shrimp, chicken]),
          ],
        );

        // Act
        final canEdit = canEditLine(_mealLine(), menu, _removed);

        // Assert
        expect(canEdit, isFalse);
      });
    });

    group('item line', () {
      for (final (label, item, expected) in [
        ('has one size', _item(sizes: const [_medium]), false),
        ('has sizes only', _item(sizes: const [_medium, _large]), true),
        ('has add-ons only', _item(addons: const [_cheese]), true),
        ('has flavors only', _item(flavors: _flavors), true),
      ]) {
        test('should be $expected when the item $label', () {
          // Arrange
          final line = _itemLine(size: item.sizes.firstOrNull?.key);

          // Act
          final canEdit = canEditLine(line, _menu(items: [item]), _ok);

          // Assert
          expect(canEdit, expected);
        });
      }

      test('should be true when a plain item has a note', () {
        // Arrange
        final line = _itemLine(note: 'بدون ثلج');

        // Act
        final canEdit = canEditLine(line, _menu(items: [_item()]), _ok);

        // Assert
        expect(canEdit, isTrue);
      });

      test('should be false when the item is not on the menu', () {
        // Arrange
        final line = _itemLine(size: SizeKey.large, note: 'بدون بصل');

        // Act
        final canEdit = canEditLine(line, _menu(items: [chicken]), null);

        // Assert
        expect(canEdit, isFalse);
      });

      for (final (label, line, expected) in [
        ('holds a size', _itemLine(size: SizeKey.medium), true),
        ('holds an add-on', _itemLine(addonIds: const ['cheese']), true),
        ('holds a flavor', _itemLine(flavorCounts: const {'ranch': 1}), true),
        ('holds a note', _itemLine(note: 'بدون ثلج'), true),
        ('holds nothing', _itemLine(), false),
      ]) {
        test('should be $expected when the menu is null and it $label', () {
          // Act
          final canEdit = canEditLine(line, null, null);

          // Assert
          expect(canEdit, expected);
        });
      }
    });

    group('meal line', () {
      final fixedMenu = _menu(
        items: [shrimp],
        slots: [
          _slot('الصاروخ', [shrimp], fixed: true),
        ],
      );

      test('should be true when one slot can change', () {
        // Arrange
        final menu = _menu(
          items: [shrimp, chicken],
          slots: [
            _slot('الصاروخ', [shrimp], fixed: true),
            _slot('الساندوتش', [chicken, shrimp]),
          ],
        );
        final line = _mealLine(
          picks: const [
            MealPick(itemId: 'shrimp'),
            MealPick(itemId: 'chicken'),
          ],
        );

        // Act
        final canEdit = canEditLine(line, menu, _ok);

        // Assert
        expect(canEdit, isTrue);
      });

      test('should be false when every slot is fixed', () {
        // Act
        final canEdit = canEditLine(_mealLine(), fixedMenu, _ok);

        // Assert
        expect(canEdit, isFalse);
      });

      test('should be true when every slot is fixed and it has a note', () {
        // Act
        final canEdit = canEditLine(
          _mealLine(note: 'بدون بصل'),
          fixedMenu,
          _ok,
        );

        // Assert
        expect(canEdit, isTrue);
      });

      for (final (label, status) in [
        ('there is no answer yet', null),
        ('a part is sold out', _partOut),
      ]) {
        test('should be false when the meal is not on the menu and $label', () {
          // Act
          final canEdit = canEditLine(
            _mealLine(note: 'بدون بصل'),
            _menu(items: [shrimp]),
            status,
          );

          // Assert
          expect(canEdit, isFalse);
        });

        test('should be true when the menu is null and $label', () {
          // Act
          final canEdit = canEditLine(_mealLine(), null, status);

          // Assert
          expect(canEdit, isTrue);
        });
      }
    });
  });

  group('lineFix', () {
    final largeLine = _itemLine(size: SizeKey.large);

    group('item line', () {
      test('should be ChangeSize when another size is there', () {
        // Arrange
        final menu = _menu(
          items: [
            _item(sizes: const [_medium, _largeOut]),
          ],
        );

        // Act
        final fix = lineFix(largeLine, menu, _soldOut);

        // Assert
        expect(fix, const ChangeSize(SizeKey.large));
      });

      const mediumOut = ItemSize(key: SizeKey.medium, price: 60, soldOut: true);
      for (final (label, menu) in [
        (
          'the whole item is sold out',
          _menu(
            items: [
              _item(sizes: const [_medium, _largeOut], soldOut: true),
            ],
          ),
        ),
        (
          'every size is sold out',
          _menu(
            items: [
              _item(sizes: const [mediumOut, _largeOut]),
            ],
          ),
        ),
        (
          'the menu still has the size',
          _menu(
            items: [
              _item(sizes: const [_medium, _large]),
            ],
          ),
        ),
        ('the item is not on the menu', _menu(items: [chicken])),
        ('the menu is null', null),
      ]) {
        test('should be null when it is sold out and $label', () {
          // Act
          final fix = lineFix(largeLine, menu, _soldOut);

          // Assert
          expect(fix, isNull);
        });
      }

      for (final (label, status) in [
        ('there is no answer yet', null),
        ('the line is ok', _ok),
        ('the price changed', _priceChanged),
        ('the line is removed', _removed),
        ('the status is for a meal part', _partOut),
      ]) {
        test('should be null when $label', () {
          // Arrange
          final menu = _menu(
            items: [
              _item(sizes: const [_medium, _largeOut]),
            ],
          );

          // Act
          final fix = lineFix(largeLine, menu, status);

          // Assert
          expect(fix, isNull);
        });
      }
    });

    group('meal line', () {
      final menu = _menu(
        items: [shrimpOut, chicken],
        slots: [
          _slot('البيتزا', [chicken]),
          _slot('الصاروخ', [shrimpOut, chicken]),
        ],
      );
      final line = _mealLine(
        picks: const [
          MealPick(itemId: 'chicken'),
          MealPick(itemId: 'shrimp'),
        ],
      );

      test('should be ChangePart with the slot name when a part is out', () {
        // Act
        final fix = lineFix(line, menu, _partOut);

        // Assert
        expect(fix, const ChangePart('shrimp', 'الصاروخ'));
      });

      test('should name the out slot when two slots hold the item', () {
        // Arrange
        final sized = _item(id: 'shrimp', sizes: const [_medium, _largeOut]);
        final medium = MealOption(item: sized, size: _medium, priceDiff: 0);
        final large = MealOption(item: sized, size: _largeOut, priceDiff: 0);
        final other = MealOption(item: chicken, priceDiff: 0);
        final menu = _menu(
          items: [sized, chicken],
          slots: [
            MealSlot(
              name: 'الأول',
              fixed: false,
              options: [medium, other],
              defaultOption: medium,
            ),
            MealSlot(
              name: 'الثاني',
              fixed: false,
              options: [large, other],
              defaultOption: large,
            ),
          ],
        );
        final line = _mealLine(
          picks: const [
            MealPick(itemId: 'shrimp', size: SizeKey.medium),
            MealPick(itemId: 'shrimp', size: SizeKey.large),
          ],
        );

        // Act
        final fix = lineFix(line, menu, _partOut);

        // Assert
        expect(fix, const ChangePart('shrimp', 'الثاني'));
      });

      test('should name the first slot with the item when the menu does not '
          'know it is out', () {
        // Arrange
        final menu = _menu(
          items: [shrimp, chicken],
          slots: [
            _slot('البيتزا', [chicken]),
            _slot('الأول', [shrimp, chicken]),
            _slot('الثاني', [shrimp, chicken]),
          ],
        );
        final line = _mealLine(
          picks: const [
            MealPick(itemId: 'chicken'),
            MealPick(itemId: 'shrimp'),
            MealPick(itemId: 'shrimp'),
          ],
        );

        // Act
        final fix = lineFix(line, menu, _partOut);

        // Assert
        expect(fix, const ChangePart('shrimp', 'الأول'));
      });

      test('should skip a fixed slot when another slot holds the item', () {
        // Arrange
        final menu = _menu(
          items: [shrimp, chicken],
          slots: [
            _slot('الثابت', [shrimp], fixed: true),
            _slot('الصاروخ', [shrimp, chicken]),
          ],
        );
        final line = _mealLine(
          picks: const [
            MealPick(itemId: 'shrimp'),
            MealPick(itemId: 'shrimp'),
          ],
        );

        // Act
        final fix = lineFix(line, menu, _partOut);

        // Assert
        expect(fix, const ChangePart('shrimp', 'الصاروخ'));
      });

      test('should have no slot name when no slot holds the item', () {
        // Arrange
        final line = _mealLine(picks: const [MealPick(itemId: 'chicken')]);

        // Act
        final fix = lineFix(line, menu, _partOut);

        // Assert
        expect(fix, const ChangePart('shrimp', null));
      });

      test('should have no slot name when the menu is null', () {
        // Act
        final fix = lineFix(line, null, _partOut);

        // Assert
        expect(fix, const ChangePart('shrimp', null));
      });

      test('should be null when the meal is not on the menu', () {
        // Act
        final fix = lineFix(line, _menu(items: [shrimpOut]), _partOut);

        // Assert
        expect(fix, isNull);
      });

      for (final (label, status) in [
        ('there is no answer yet', null),
        ('the line is ok', _ok),
        ('the price changed', _priceChanged),
        ('the whole meal is sold out', _soldOut),
        ('the line is removed', _removed),
      ]) {
        test('should be null when $label', () {
          // Act
          final fix = lineFix(line, menu, status);

          // Assert
          expect(fix, isNull);
        });
      }
    });
  });
}
