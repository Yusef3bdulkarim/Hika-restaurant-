import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/home/domain/entities/home_content.dart';
import 'package:hika_app/features/home/domain/utils/build_tiles.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

MenuItem _item({bool soldOut = false, List<ItemSize> sizes = const []}) =>
    MenuItem(
      id: 'item',
      categoryId: 'pizza',
      name: 'صنف',
      price: sizes.isEmpty ? 100 : null,
      sizes: sizes,
      isBestSeller: false,
      isNew: false,
      soldOut: soldOut,
    );

MenuCategory _category(String id, {List<MenuItem>? items, String? imageUrl}) =>
    MenuCategory(
      id: id,
      name: 'قسم $id',
      imageUrl: imageUrl,
      items: items ?? [_item()],
    );

Meal _meal(
  String id, {
  bool soldOut = false,
  List<MealSlot> slots = const [],
}) => Meal(
  id: id,
  name: 'وجبة',
  imageUrl: '$id.jpg',
  price: 200,
  soldOut: soldOut,
  slots: slots,
);

/// `c1` to `c[count]`.
List<MenuCategory> _categories(int count) => [
  for (var i = 1; i <= count; i++) _category('c$i'),
];

/// The category id, `meals` or `all` of each tile.
List<String> _ids(List<HomeTile> tiles) => [
  for (final tile in tiles)
    switch (tile) {
      MealsTile() => 'meals',
      CategoryTile(:final categoryId) => categoryId,
      AllMenuTile() => 'all',
    },
];

MealsTile _mealsTile(List<Meal> meals) =>
    buildTiles(Menu(categories: const [], meals: meals))
        .whereType<MealsTile>()
        .single;

CategoryTile _categoryTile(MenuCategory category) =>
    buildTiles(Menu(categories: [category], meals: const []))
        .whereType<CategoryTile>()
        .single;

void main() {
  group('buildTiles', () {
    test('should show the meals, 6 categories and the whole menu when there are more categories', () {
      final menu = Menu(categories: _categories(9), meals: [_meal('m')]);

      expect(_ids(buildTiles(menu)), [
        'meals',
        'c1',
        'c2',
        'c3',
        'c4',
        'c5',
        'c6',
        'all',
      ]);
    });

    test(
      'should show 7 categories and no meals tile when there are no meals',
      () {
        final menu = Menu(categories: _categories(9), meals: const []);

        expect(_ids(buildTiles(menu)), [
          'c1',
          'c2',
          'c3',
          'c4',
          'c5',
          'c6',
          'c7',
          'all',
        ]);
      },
    );

    test('should show every category when there are fewer than 6', () {
      final menu = Menu(categories: _categories(2), meals: [_meal('m')]);

      expect(_ids(buildTiles(menu)), ['meals', 'c1', 'c2', 'all']);
    });

    test(
      'should give the place of a category with no items to the next one',
      () {
        final menu = Menu(
          categories: [
            _category('empty', items: const []),
            ..._categories(7),
          ],
          meals: [_meal('m')],
        );

        expect(_ids(buildTiles(menu)), [
          'meals',
          'c1',
          'c2',
          'c3',
          'c4',
          'c5',
          'c6',
          'all',
        ]);
      },
    );

    group('category tile', () {
      test('should carry the id, name and photo of the category', () {
        final tile = _categoryTile(_category('pizza', imageUrl: 'pizza.jpg'));

        expect(
          tile,
          const CategoryTile(
            categoryId: 'pizza',
            name: 'قسم pizza',
            imageUrl: 'pizza.jpg',
            soldOut: false,
          ),
        );
      });

      test('should be sold out when every item is sold out', () {
        const size = ItemSize(key: SizeKey.small, price: 100, soldOut: true);
        final tile = _categoryTile(
          _category(
            'pizza',
            items: [
              _item(soldOut: true),
              _item(sizes: const [size]),
            ],
          ),
        );

        expect(tile.soldOut, isTrue);
      });

      test('should not be sold out when one item is available', () {
        final tile = _categoryTile(
          _category('pizza', items: [_item(soldOut: true), _item()]),
        );

        expect(tile.soldOut, isFalse);
      });
    });

    group('meals tile', () {
      test('should use the photo of the first available meal when the first one is out', () {
        final option = MealOption(item: _item(soldOut: true), priceDiff: 0);
        final slot = MealSlot(
          name: 'البيتزا',
          fixed: true,
          options: [option],
          defaultOption: option,
        );

        final tile = _mealsTile([
          _meal('part-out', slots: [slot]),
          _meal('b'),
          _meal('c'),
        ]);

        expect(tile, const MealsTile(imageUrl: 'b.jpg', soldOut: false));
      });

      test('should be sold out with the photo of the first meal when every meal is out', () {
        final tile = _mealsTile([
          _meal('a', soldOut: true),
          _meal('b', soldOut: true),
        ]);

        expect(tile, const MealsTile(imageUrl: 'a.jpg', soldOut: true));
      });
    });
  });
}
