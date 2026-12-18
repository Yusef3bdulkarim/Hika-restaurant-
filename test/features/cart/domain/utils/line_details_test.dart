import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/utils/line_details.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

const _medium = ItemSize(key: SizeKey.medium, price: 60, soldOut: false);
const _large = ItemSize(key: SizeKey.large, price: 80, soldOut: false);

MenuItem _item({
  String id = 'pizza',
  String name = 'بيتزا سجق',
  List<ItemSize> sizes = const [_medium, _large],
  List<Addon> addons = const [],
  FlavorGroup? flavors,
}) => MenuItem(
  id: id,
  categoryId: 'food',
  name: name,
  imageUrl: 'https://img/$id.webp',
  price: sizes.isEmpty ? 45 : null,
  sizes: sizes,
  addons: addons,
  flavors: flavors,
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

final _rocket = _item(id: 'rocket', name: 'صاروخ جمبري', sizes: const []);

Meal _meal() {
  final option = MealOption(item: _rocket, priceDiff: 0);
  return Meal(
    id: 'meal',
    name: 'وجبة التوفير',
    imageUrl: 'https://img/meal.webp',
    price: 200,
    soldOut: false,
    slots: [
      MealSlot(
        name: 'الصاروخ',
        fixed: true,
        options: [option],
        defaultOption: option,
      ),
    ],
  );
}

Menu _menu(List<MenuItem> items, {List<Meal> meals = const []}) => Menu(
  categories: [MenuCategory(id: 'food', name: 'الأكل', items: items)],
  meals: meals,
);

ItemLine _itemLine({
  SizeKey? size = SizeKey.medium,
  List<String> addonIds = const [],
  Map<String, int> flavorCounts = const {},
}) => ItemLine(
  itemId: 'pizza',
  name: 'بيتزا سجق',
  qty: 1,
  unitPrice: 60,
  size: size,
  addonIds: addonIds,
  flavorCounts: flavorCounts,
);

MealLine _mealLine(List<MealPick> picks) => MealLine(
  mealId: 'meal',
  name: 'وجبة التوفير',
  picks: picks,
  qty: 1,
  unitPrice: 200,
);

void main() {
  group('lineDetails', () {
    group('item line', () {
      const flavors = FlavorGroup(
        count: 3,
        options: [
          FlavorOption(id: 'ranch', name: 'رانش'),
          FlavorOption(id: 'bbq', name: 'باربكيو'),
          FlavorOption(id: 'garlic', name: 'ثومية'),
        ],
      );
      const addons = [
        Addon(id: 'potato', name: 'بطاطس', price: 15),
        Addon(id: 'cheese', name: 'جبنة', price: 10),
        Addon(id: 'olive', name: 'زيتون', price: 5),
      ];

      test('should give the photo of the item when it is on the menu', () {
        // Act
        final details = lineDetails(_itemLine(), _menu([_item()]));

        // Assert
        expect(details.imageUrl, 'https://img/pizza.webp');
      });

      test('should give the size when the item has more than one', () {
        // Act
        final details = lineDetails(_itemLine(), _menu([_item()]));

        // Assert
        expect(details.size, SizeKey.medium);
      });

      test('should give no size when the item has only one', () {
        // Arrange
        final menu = _menu([
          _item(sizes: const [_medium]),
        ]);

        // Act
        final details = lineDetails(_itemLine(), menu);

        // Assert
        expect(details.size, isNull);
      });

      test('should give no choices when the item is plain', () {
        // Arrange
        final menu = _menu([_item(sizes: const [], addons: addons)]);

        // Act
        final details = lineDetails(_itemLine(size: null), menu);

        // Assert
        expect(details.size, isNull);
        expect(details.flavors, isEmpty);
        expect(details.addons, isEmpty);
        expect(details.picks, isEmpty);
      });

      test('should give the flavors with counts in menu order', () {
        // Arrange
        final line = _itemLine(flavorCounts: const {'garlic': 1, 'ranch': 2});

        // Act
        final details = lineDetails(line, _menu([_item(flavors: flavors)]));

        // Assert
        expect(details.flavors, [
          (name: 'رانش', count: 2),
          (name: 'ثومية', count: 1),
        ]);
      });

      test('should leave a flavor out when the item does not have it', () {
        // Arrange
        final line = _itemLine(flavorCounts: const {'gone': 1, 'bbq': 2});

        // Act
        final details = lineDetails(line, _menu([_item(flavors: flavors)]));

        // Assert
        expect(details.flavors, [(name: 'باربكيو', count: 2)]);
      });

      test('should give the add-ons in menu order', () {
        // Arrange
        final line = _itemLine(addonIds: const ['cheese', 'potato']);

        // Act
        final details = lineDetails(line, _menu([_item(addons: addons)]));

        // Assert
        expect(details.addons, ['بطاطس', 'جبنة']);
      });

      test('should leave an add-on out when the item does not have it', () {
        // Arrange
        final line = _itemLine(addonIds: const ['gone', 'olive']);

        // Act
        final details = lineDetails(line, _menu([_item(addons: addons)]));

        // Assert
        expect(details.addons, ['زيتون']);
      });

      for (final (label, menu) in [
        ('the item is not on the menu', _menu([_rocket])),
        ('the menu is null', null),
      ]) {
        test('should give only the size when $label', () {
          // Arrange
          final line = _itemLine(
            addonIds: const ['cheese'],
            flavorCounts: const {'ranch': 2},
          );

          // Act
          final details = lineDetails(line, menu);

          // Assert
          expect(details.size, SizeKey.medium);
          expect(details.imageUrl, isNull);
          expect(details.flavors, isEmpty);
          expect(details.addons, isEmpty);
        });
      }
    });

    group('meal line', () {
      const rocketPick = MealPick(itemId: 'rocket');
      const pizzaPick = MealPick(itemId: 'pizza', size: SizeKey.large);

      test('should give the photo of the meal when it is on the menu', () {
        // Arrange
        final menu = _menu([_rocket], meals: [_meal()]);

        // Act
        final details = lineDetails(_mealLine(const [rocketPick]), menu);

        // Assert
        expect(details.imageUrl, 'https://img/meal.webp');
      });

      test('should give the picks in slot order with their sizes', () {
        // Arrange
        final menu = _menu([_item(), _rocket], meals: [_meal()]);
        final line = _mealLine(const [rocketPick, pizzaPick, rocketPick]);

        // Act
        final details = lineDetails(line, menu);

        // Assert
        expect(details.picks, [
          (name: 'صاروخ جمبري', size: null),
          (name: 'بيتزا سجق', size: SizeKey.large),
          (name: 'صاروخ جمبري', size: null),
        ]);
      });

      test('should leave a pick out when its item is not on the menu', () {
        // Arrange
        final menu = _menu([_rocket], meals: [_meal()]);

        // Act
        final details = lineDetails(
          _mealLine(const [pizzaPick, rocketPick]),
          menu,
        );

        // Assert
        expect(details.picks, [(name: 'صاروخ جمبري', size: null)]);
      });

      test('should keep the picks with no photo when the meal is gone', () {
        // Act
        final details = lineDetails(
          _mealLine(const [rocketPick]),
          _menu([_rocket]),
        );

        // Assert
        expect(details.imageUrl, isNull);
        expect(details.picks, [(name: 'صاروخ جمبري', size: null)]);
      });

      test('should give no photo and no picks when the menu is null', () {
        // Act
        final details = lineDetails(_mealLine(const [rocketPick]), null);

        // Assert
        expect(details.imageUrl, isNull);
        expect(details.picks, isEmpty);
      });
    });
  });
}
