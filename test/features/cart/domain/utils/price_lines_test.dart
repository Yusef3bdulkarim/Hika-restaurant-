import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/domain/utils/price_lines.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

// The cases of functions/test/unit/cart/price-item.test.ts and price-meal.test.ts, with their
// numbers. An inactive doc (the query), a bad one and a meal that lost a default option (the
// mapper) never reach the menu: here the item or the meal is just not there.

final _now = DateTime.utc(2026, 12, 18, 12);
final _later = DateTime.utc(2026, 12, 31);

const _cheese = Addon(id: 'cheese', name: 'جبنة زيادة', price: 25);
const _olives = Addon(id: 'olives', name: 'زيتون', price: 15);
const _mushroom = Addon(id: 'mushroom', name: 'مشروم', price: 10);
const _nutella = FlavorOption(id: 'nutella', name: 'نوتيلا');
const _lotus = FlavorOption(id: 'lotus', name: 'لوتس');
const _fourFlavors = FlavorGroup(count: 4, options: [_nutella, _lotus]);

const _small = ItemSize(key: SizeKey.small, price: 170, soldOut: false);
const _mediumOut = ItemSize(key: SizeKey.medium, price: 220, soldOut: true);
const _large = ItemSize(key: SizeKey.large, price: 270, soldOut: false);
const _sizes = [_small, _mediumOut, _large];

/// Has the fixed [price], or [sizes] when there are any.
MenuItem _item({
  String id = 'margherita',
  int price = 130,
  List<ItemSize> sizes = const [],
  List<Addon> addons = const [],
  FlavorGroup? flavors,
  ItemDiscount? discount,
  bool soldOut = false,
}) => MenuItem(
  id: id,
  categoryId: 'food',
  name: id,
  price: sizes.isEmpty ? price : null,
  sizes: sizes,
  addons: addons,
  flavors: flavors,
  discount: discount,
  isBestSeller: false,
  isNew: false,
  soldOut: soldOut,
);

ItemDiscount _off(int percent, {DateTime? endsAt}) =>
    ItemDiscount(percent: percent, endsAt: endsAt ?? _later);

ItemLine _line({
  int unitPrice = 130,
  SizeKey? size,
  List<String> addonIds = const [],
  Map<String, int> flavorCounts = const {},
  int qty = 1,
}) => ItemLine(
  itemId: 'margherita',
  name: 'بيتزا مارجريتا',
  qty: qty,
  unitPrice: unitPrice,
  size: size,
  addonIds: addonIds,
  flavorCounts: flavorCounts,
);

Menu _menu({List<MenuItem> items = const [], List<Meal> meals = const []}) =>
    Menu(
      categories: [MenuCategory(id: 'food', name: 'الأكل', items: items)],
      meals: meals,
    );

/// The status and the offer saving of [line] with [item] on the menu, nothing
/// when it is null.
(LineStatus, int) _priceItem(ItemLine line, MenuItem? item) {
  final priced = priceLines(
    Cart(lines: [line]),
    _menu(items: [?item]),
    _now,
  ).single;
  return (priced.status, priced.offerSaving);
}

// The meal: a fixed pizza slot (medium margherita), a drink slot (cola default, pepsi free,
// juice +15) and a side slot (fries default, wedges +7). Price 200 with the defaults.

const _mediumPizza = ItemSize(key: SizeKey.medium, price: 220, soldOut: false);

MealOption _option(
  String id, {
  int priceDiff = 0,
  Set<String> out = const {},
  ItemSize? size,
  ItemDiscount? discount,
}) => MealOption(
  item: _item(
    id: id,
    sizes: [?size],
    soldOut: out.contains(id),
    discount: discount,
  ),
  size: size,
  priceDiff: priceDiff,
);

MealSlot _slot(String name, List<MealOption> options, {bool fixed = false}) =>
    MealSlot(
      name: name,
      fixed: fixed,
      options: options,
      defaultOption: options.first,
    );

/// [out] holds the ids of the items that are sold out.
Meal _meal({
  int price = 200,
  bool soldOut = false,
  Set<String> out = const {},
  ItemSize pizzaSize = _mediumPizza,
  int juiceDiff = 15,
  bool hasJuice = true,
  ItemDiscount? discount,
}) => Meal(
  id: 'family',
  name: 'وجبة العيلة',
  price: price,
  soldOut: soldOut,
  slots: [
    _slot('البيتزا', [
      _option('margherita', size: pizzaSize, out: out, discount: discount),
    ], fixed: true),
    _slot('المشروب', [
      _option('cola', out: out),
      _option('pepsi', out: out),
      if (hasJuice)
        _option('juice', priceDiff: juiceDiff, out: out, discount: discount),
    ]),
    _slot('الجانبي', [
      _option('fries', out: out),
      _option('wedges', priceDiff: 7, out: out),
    ]),
  ],
);

const _pizzaPick = MealPick(itemId: 'margherita', size: SizeKey.medium);
const _colaPick = MealPick(itemId: 'cola');
const _friesPick = MealPick(itemId: 'fries');
const _defaultPicks = [_pizzaPick, _colaPick, _friesPick];
const _paidPicks = [
  _pizzaPick,
  MealPick(itemId: 'juice'),
  MealPick(itemId: 'wedges'),
];

MealLine _mealLine({
  List<MealPick> picks = _defaultPicks,
  int unitPrice = 200,
  int qty = 1,
}) => MealLine(
  mealId: 'family',
  name: 'وجبة العيلة',
  picks: picks,
  qty: qty,
  unitPrice: unitPrice,
);

LineStatus _priceMeal(MealLine line, Meal? meal) =>
    priceLines(Cart(lines: [line]), _menu(meals: [?meal]), _now).single.status;

void main() {
  group('priceLines', () {
    group('item price', () {
      for (final (name, line, item, unitPrice, offerSaving)
          in <(String, ItemLine, MenuItem, int, int)>[
            (
              'be the fixed price when it has no sizes',
              _line(),
              _item(),
              130,
              0,
            ),
            (
              'be the chosen size price when it is sized',
              _line(size: SizeKey.large, unitPrice: 270),
              _item(sizes: _sizes),
              270,
              0,
            ),
            (
              'have every chosen add-on when the line has some',
              _line(addonIds: ['cheese', 'olives'], unitPrice: 170),
              _item(addons: const [_cheese, _olives, _mushroom]),
              170,
              0,
            ),
            (
              'round the discounted base down when the offer is on',
              _line(unitPrice: 110),
              _item(discount: _off(15)),
              110,
              20,
            ),
            (
              'have add-ons at full price when the offer is on',
              _line(addonIds: ['cheese'], unitPrice: 135),
              _item(addons: const [_cheese], discount: _off(15)),
              135,
              20,
            ),
            (
              'discount the chosen size when a sized item has an offer',
              _line(size: SizeKey.small, unitPrice: 153),
              _item(sizes: _sizes, discount: _off(10)),
              153,
              17,
            ),
            (
              'ignore the offer when now is exactly its end',
              _line(),
              _item(discount: _off(15, endsAt: _now)),
              130,
              0,
            ),
            (
              'have the offer when now is one millisecond before its end',
              _line(unitPrice: 110),
              _item(
                discount: _off(
                  15,
                  endsAt: _now.add(const Duration(milliseconds: 1)),
                ),
              ),
              110,
              20,
            ),
            (
              'not charge flavors when it has flavors',
              _line(flavorCounts: {'nutella': 3, 'lotus': 1}),
              _item(flavors: _fourFlavors),
              130,
              0,
            ),
            // 133.33 → 133, and the add-ons 7 + 3.
            (
              'add full add-ons to a rounded base when both are there',
              _line(addonIds: ['cheese', 'olives'], unitPrice: 143),
              _item(
                price: 199,
                addons: const [
                  Addon(id: 'cheese', name: 'جبنة زيادة', price: 7),
                  Addon(id: 'olives', name: 'زيتون', price: 3),
                ],
                discount: _off(33),
              ),
              143,
              66,
            ),
            // 98.01 → 98.
            (
              'round down when the fraction is small',
              _line(unitPrice: 98),
              _item(price: 99, discount: _off(1)),
              98,
              1,
            ),
            // 11.7 → 11.
            (
              'round down when the fraction is more than a half',
              _line(unitPrice: 11),
              _item(price: 13, discount: _off(10)),
              11,
              2,
            ),
          ]) {
        test('should $name', () {
          // Act
          final result = _priceItem(line, item);

          // Assert
          expect(result, (LineOk(unitPrice: unitPrice), offerSaving));
        });
      }
    });

    group('item removed', () {
      for (final (name, line, item) in <(String, ItemLine, MenuItem?)>[
        ('the item is not on the menu', _line(), null),
        (
          'the chosen size is gone',
          _line(size: SizeKey.large, unitPrice: 270),
          _item(sizes: const [_small]),
        ),
        (
          'the line has a size and the item a fixed price',
          _line(size: SizeKey.small),
          _item(),
        ),
        (
          'the line has no size and the item is sized',
          _line(unitPrice: 170),
          _item(sizes: _sizes),
        ),
        (
          'an add-on is gone',
          _line(addonIds: ['cheese', 'olives'], unitPrice: 170),
          _item(addons: const [_cheese]),
        ),
        (
          'a flavor is gone',
          _line(flavorCounts: {'nutella': 3, 'lotus': 1}),
          _item(flavors: const FlavorGroup(count: 4, options: [_nutella])),
        ),
        (
          'the flavors are fewer than the count',
          _line(flavorCounts: {'nutella': 2, 'lotus': 1}),
          _item(flavors: _fourFlavors),
        ),
        (
          'the flavors are more than the count',
          _line(flavorCounts: {'nutella': 3, 'lotus': 2}),
          _item(flavors: _fourFlavors),
        ),
        (
          'the line has no flavors and the item has',
          _line(),
          _item(flavors: _fourFlavors),
        ),
        (
          'the line has flavors and the item has none',
          _line(flavorCounts: {'nutella': 1}),
          _item(),
        ),
        (
          'a choice is gone and the item is sold out',
          _line(addonIds: ['cheese'], unitPrice: 155),
          _item(soldOut: true),
        ),
      ]) {
        test('should be removed when $name', () {
          // Act
          final result = _priceItem(line, item);

          // Assert
          expect(result, (const LineRemoved(), 0));
        });
      }
    });

    group('item sold out', () {
      for (final (name, line, item, unitPrice, offerSaving)
          in <(String, ItemLine, MenuItem, int, int)>[
            ('the item is out', _line(), _item(soldOut: true), 130, 0),
            (
              'only the chosen size is out',
              _line(size: SizeKey.medium, unitPrice: 220),
              _item(sizes: _sizes),
              220,
              0,
            ),
            (
              'the item is out and its price changed',
              _line(unitPrice: 120),
              _item(soldOut: true),
              130,
              0,
            ),
            (
              'the item is out and on offer',
              _line(unitPrice: 110),
              _item(soldOut: true, discount: _off(15)),
              110,
              20,
            ),
          ]) {
        test('should be sold out at the live price when $name', () {
          // Act
          final result = _priceItem(line, item);

          // Assert
          expect(result, (LineSoldOut(unitPrice: unitPrice), offerSaving));
        });
      }

      test('should be ok when only another size is out', () {
        // Act
        final (status, _) = _priceItem(
          _line(size: SizeKey.small, unitPrice: 170),
          _item(sizes: _sizes),
        );

        // Assert
        expect(status, const LineOk(unitPrice: 170));
      });
    });

    group('item price changed', () {
      for (final (name, oldUnitPrice, item, unitPrice, offerSaving)
          in <(String, int, MenuItem, int, int)>[
            ('the live price went up', 120, _item(), 130, 0),
            ('the live price went down', 150, _item(), 130, 0),
            (
              'the offer just ended',
              110,
              _item(discount: _off(15, endsAt: _now)),
              130,
              0,
            ),
            ('an offer started', 130, _item(discount: _off(15)), 110, 20),
          ]) {
        test('should have the old price when $name', () {
          // Act
          final result = _priceItem(_line(unitPrice: oldUnitPrice), item);

          // Assert
          expect(result, (
            LinePriceChanged(unitPrice: unitPrice, oldUnitPrice: oldUnitPrice),
            offerSaving,
          ));
        });
      }
    });

    group('meal price', () {
      for (final (name, line, meal, status)
          in <(String, MealLine, Meal, LineStatus)>[
            (
              'be the meal price when every pick is a default',
              _mealLine(),
              _meal(),
              const LineOk(unitPrice: 200),
            ),
            (
              'have the difference of every paid pick when there are some',
              _mealLine(picks: _paidPicks, unitPrice: 222),
              _meal(),
              const LineOk(unitPrice: 222),
            ),
            (
              'be the meal price when a pick is another free one',
              _mealLine(
                picks: const [
                  _pizzaPick,
                  MealPick(itemId: 'pepsi'),
                  _friesPick,
                ],
              ),
              _meal(),
              const LineOk(unitPrice: 200),
            ),
            (
              'have no item offer when a pick is on offer',
              _mealLine(picks: _paidPicks, unitPrice: 222),
              _meal(discount: _off(50)),
              const LineOk(unitPrice: 222),
            ),
            (
              'be changed when a price difference changed',
              _mealLine(picks: _paidPicks, unitPrice: 222),
              _meal(juiceDiff: 20),
              const LinePriceChanged(unitPrice: 227, oldUnitPrice: 222),
            ),
            (
              'be changed when the meal price went down',
              _mealLine(),
              _meal(price: 180),
              const LinePriceChanged(unitPrice: 180, oldUnitPrice: 200),
            ),
          ]) {
        test('should $name', () {
          // Act
          final result = _priceMeal(line, meal);

          // Assert
          expect(result, status);
        });
      }

      test('should have no offer saving when a pick is on offer', () {
        // Act
        final priced = priceLines(
          Cart(lines: [_mealLine(picks: _paidPicks, unitPrice: 222)]),
          _menu(meals: [_meal(discount: _off(50))]),
          _now,
        ).single;

        // Assert
        expect(priced.offerSaving, 0);
      });
    });

    group('meal removed', () {
      for (final (name, picks, meal) in <(String, List<MealPick>, Meal?)>[
        ('the meal is not on the menu', _defaultPicks, null),
        (
          'there are fewer picks than slots',
          const [_pizzaPick, _colaPick],
          _meal(),
        ),
        (
          'there are more picks than slots',
          const [..._defaultPicks, _friesPick],
          _meal(),
        ),
        (
          'a pick is not an option of its slot',
          const [_pizzaPick, _friesPick, _friesPick],
          _meal(),
        ),
        (
          'a pick has another size than its option',
          const [
            MealPick(itemId: 'margherita', size: SizeKey.small),
            _colaPick,
            _friesPick,
          ],
          _meal(),
        ),
        (
          'a pick has no size and its option has one',
          const [MealPick(itemId: 'margherita'), _colaPick, _friesPick],
          _meal(),
        ),
        ('a pick is gone', _paidPicks, _meal(hasJuice: false)),
        (
          'a pick is missing and the meal is sold out',
          const [_pizzaPick, _colaPick],
          _meal(soldOut: true),
        ),
      ]) {
        test('should be removed when $name', () {
          // Act
          final result = _priceMeal(_mealLine(picks: picks), meal);

          // Assert
          expect(result, const LineRemoved());
        });
      }

      test('should be ok when an option that is not picked is gone', () {
        // Act
        final result = _priceMeal(_mealLine(), _meal(hasJuice: false));

        // Assert
        expect(result, const LineOk(unitPrice: 200));
      });
    });

    group('meal sold out', () {
      for (final (name, line, meal, unitPrice)
          in <(String, MealLine, Meal, int)>[
            (
              'its flag is on',
              _mealLine(picks: _paidPicks, unitPrice: 100),
              _meal(soldOut: true),
              222,
            ),
            (
              'the item of the fixed slot is out',
              _mealLine(),
              _meal(out: {'margherita'}),
              200,
            ),
            (
              'the size of the fixed slot is out',
              _mealLine(),
              _meal(pizzaSize: _mediumOut),
              200,
            ),
            (
              'a slot has only a paid option left',
              _mealLine(picks: _paidPicks, unitPrice: 222),
              _meal(out: {'cola', 'pepsi'}),
              222,
            ),
          ]) {
        test('should be sold out at the live price when $name', () {
          // Act
          final result = _priceMeal(line, meal);

          // Assert
          expect(result, LineSoldOut(unitPrice: unitPrice));
        });
      }

      test('should be ok when the default is out and the free pick is not', () {
        // Act
        final result = _priceMeal(
          _mealLine(
            picks: const [
              _pizzaPick,
              MealPick(itemId: 'pepsi'),
              _friesPick,
            ],
          ),
          _meal(out: {'cola'}),
        );

        // Assert
        expect(result, const LineOk(unitPrice: 200));
      });
    });

    group('meal part out', () {
      for (final (name, line, out, status)
          in <(String, MealLine, Set<String>, LineStatus)>[
            (
              'have the pick that is out when the meal is not',
              _mealLine(),
              {'cola'},
              const LineMealPartOut(unitPrice: 200, outItemId: 'cola'),
            ),
            (
              'have the first pick in slot order when two are out',
              _mealLine(picks: _paidPicks, unitPrice: 222),
              {'wedges', 'juice'},
              const LineMealPartOut(unitPrice: 222, outItemId: 'juice'),
            ),
            (
              'be part out when the price changed too',
              _mealLine(picks: _paidPicks, unitPrice: 100),
              {'wedges'},
              const LineMealPartOut(unitPrice: 222, outItemId: 'wedges'),
            ),
          ]) {
        test('should $name', () {
          // Act
          final result = _priceMeal(line, _meal(out: out));

          // Assert
          expect(result, status);
        });
      }
    });

    group('cart', () {
      test('should keep the order, key and qty when there are many lines', () {
        // Arrange
        final mealLine = _mealLine(qty: 3);
        final itemLine = _line(qty: 2);

        // Act
        final priced = priceLines(
          Cart(lines: [mealLine, itemLine]),
          _menu(items: [_item()], meals: [_meal()]),
          _now,
        );

        // Assert
        expect(
          [for (final line in priced) (line.key, line.qty)],
          [(mealLine.key, 3), (itemLine.key, 2)],
        );
      });

      test('should have no lines when the cart is empty', () {
        // Act
        final priced = priceLines(Cart.empty, _menu(items: [_item()]), _now);

        // Assert
        expect(priced, isEmpty);
      });

      test('should be ok at the price of the cart when there is no menu', () {
        // Arrange
        final itemLine = _line(unitPrice: 110, qty: 2);
        final mealLine = _mealLine(unitPrice: 222);

        // Act
        final priced = priceLines(
          Cart(lines: [itemLine, mealLine]),
          null,
          _now,
        );

        // Assert
        expect(priced, [
          (
            key: itemLine.key,
            qty: 2,
            status: const LineOk(unitPrice: 110),
            offerSaving: 0,
          ),
          (
            key: mealLine.key,
            qty: 1,
            status: const LineOk(unitPrice: 222),
            offerSaving: 0,
          ),
        ]);
      });
    });
  });
}
