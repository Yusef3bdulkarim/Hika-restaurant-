import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/entities/search_results.dart';
import 'package:hika_app/features/menu/domain/utils/search_menu.dart';

// Marks are escaped so no test literal carries tashkeel.
const _fatha = 'َ';
const _shadda = 'ّ';

MenuItem _item(
  String id,
  String name, {
  bool soldOut = false,
  List<ItemSize> sizes = const [],
}) => MenuItem(
  id: id,
  categoryId: 'cat',
  name: name,
  price: sizes.isEmpty ? 50 : null,
  sizes: sizes,
  isBestSeller: false,
  isNew: false,
  soldOut: soldOut,
);

MenuCategory _category(String id, String name, List<MenuItem> items) =>
    MenuCategory(id: id, name: name, items: items);

/// One fixed slot per component, its only option the default.
Meal _meal(
  String id,
  String name,
  List<MenuItem> components, {
  bool soldOut = false,
}) => Meal(
  id: id,
  name: name,
  price: 150,
  soldOut: soldOut,
  slots: [
    for (final item in components)
      MealSlot(
        name: 'slot',
        fixed: true,
        options: [MealOption(item: item, priceDiff: 0)],
        defaultOption: MealOption(item: item, priceDiff: 0),
      ),
  ],
);

Menu _menu({
  List<MenuCategory> categories = const [],
  List<Meal> meals = const [],
}) => Menu(categories: categories, meals: meals);

final _chickenPizza = _item('chicken', 'بيتزا فراخ');
final _meatPizza = _item('meat', 'بيتزا لحم');
final _pizzaMenu = _menu(
  categories: [
    _category('pizza', 'بيتزا', [_chickenPizza, _meatPizza]),
  ],
);

void main() {
  group('searchMenu', () {
    group('short query', () {
      test('should return empty when the query has one char', () {
        // Act
        final results = searchMenu(_pizzaMenu, 'ب');

        // Assert
        expect(results, SearchResults.empty);
      });

      test('should return empty when one char is left after trim', () {
        // Act
        final results = searchMenu(_pizzaMenu, 'ب ');

        // Assert
        expect(results, SearchResults.empty);
      });

      test('should return empty when one char is left after tashkeel', () {
        // Act
        final results = searchMenu(_pizzaMenu, 'ب$_fatha$_shadda');

        // Assert
        expect(results, SearchResults.empty);
      });

      test('should return empty when the query is only tashkeel', () {
        // Act
        final results = searchMenu(_pizzaMenu, '$_fatha$_shadda');

        // Assert
        expect(results, SearchResults.empty);
      });

      test('should search when the query has two chars', () {
        // Act
        final results = searchMenu(_pizzaMenu, 'لح');

        // Assert
        expect(results.items, [
          ItemHit(item: _meatPizza, nameRanges: const [(start: 6, end: 8)]),
        ]);
      });
    });

    group('items', () {
      test('should hit an item with its ranges when its name matches', () {
        // Act
        final results = searchMenu(_pizzaMenu, 'فراخ');

        // Assert
        expect(results.items, [
          ItemHit(item: _chickenPizza, nameRanges: const [(start: 6, end: 10)]),
        ]);
      });

      test('should hit when every word is in the name in any order', () {
        // Act
        final results = searchMenu(_pizzaMenu, 'فراخ بيتزا');

        // Assert
        expect(results.items, [
          ItemHit(
            item: _chickenPizza,
            nameRanges: const [(start: 0, end: 5), (start: 6, end: 10)],
          ),
        ]);
      });

      test('should normalize the query when it has hamza on alef', () {
        // Arrange
        final rice = _item('rice', 'ارز باللبن');
        final menu = _menu(
          categories: [
            _category('sweets', 'حلويات', [rice]),
          ],
        );

        // Act
        final results = searchMenu(menu, 'أرز');

        // Assert
        expect(results.items, [
          ItemHit(item: rice, nameRanges: const [(start: 0, end: 3)]),
        ]);
      });

      test(
        'should put starting names first in menu order when items match',
        () {
          // Arrange
          final cheesePizza = _item('cheese-pizza', 'بيتزا الجبنة');
          final romano = _item('romano', 'جبنة رومي');
          final cheesePie = _item('cheese-pie', 'فطيرة جبنة');
          final menu = _menu(
            categories: [
              _category('pizza', 'بيتزا', [cheesePizza, romano]),
              _category('pies', 'فطائر', [cheesePie]),
            ],
          );

          // Act
          final results = searchMenu(menu, 'جبن');

          // Assert
          expect(results.items.map((h) => h.item), [
            romano,
            cheesePie,
            cheesePizza,
          ]);
        },
      );

      test('should not hit an item when only its category name matches', () {
        // Arrange
        final menu = _menu(
          categories: [
            _category('drinks', 'مشروبات', [_item('cola', 'كولا')]),
          ],
        );

        // Act
        final results = searchMenu(menu, 'مشروبات');

        // Assert
        expect(results.items, isEmpty);
        expect(results.soldOut, isEmpty);
      });
    });

    group('categories', () {
      test('should hit a category when its name matches', () {
        // Arrange
        final drinks = _category('drinks', 'مشروبات', [_item('cola', 'كولا')]);
        final menu = _menu(categories: [drinks]);

        // Act
        final results = searchMenu(menu, 'مشروب');

        // Assert
        expect(results.categories, [
          CategoryHit(category: drinks, nameRanges: const [(start: 0, end: 5)]),
        ]);
      });

      test('should leave a category out when it has no items', () {
        // Arrange
        final menu = _menu(categories: [_category('pizza', 'بيتزا', const [])]);

        // Act
        final results = searchMenu(menu, 'بيتزا');

        // Assert
        expect(results.categories, isEmpty);
      });

      test('should keep menu order when a later category name starts', () {
        // Arrange
        final corner = _category('corner', 'ركن البيتزا', [_item('a', 'كولا')]);
        final pizza = _category('pizza', 'بيتزا', [_item('b', 'عصير')]);
        final menu = _menu(categories: [corner, pizza]);

        // Act
        final results = searchMenu(menu, 'بيتزا');

        // Assert
        expect(results.categories, [
          CategoryHit(
            category: corner,
            nameRanges: const [(start: 6, end: 11)],
          ),
          CategoryHit(category: pizza, nameRanges: const [(start: 0, end: 5)]),
        ]);
      });
    });

    group('meals', () {
      final chicken = _item('chicken', 'بيتزا فراخ');
      final pepsi = _item('pepsi', 'بيبسي');

      test('should hit a meal with empty component ranges when its name '
          'matches', () {
        // Arrange
        final meal = _meal('family', 'وجبة العيلة', [chicken, pepsi]);
        final menu = _menu(meals: [meal]);

        // Act
        final results = searchMenu(menu, 'العيلة');

        // Assert
        expect(results.meals, [
          MealHit(
            meal: meal,
            nameRanges: const [(start: 5, end: 11)],
            componentRanges: const [[], []],
          ),
        ]);
      });

      test('should hit a meal with aligned component ranges when a component '
          'matches', () {
        // Arrange
        final meal = _meal('saver', 'وجبة التوفير', [chicken, pepsi]);
        final menu = _menu(meals: [meal]);

        // Act
        final results = searchMenu(menu, 'بيبسي');

        // Assert
        expect(results.meals, [
          MealHit(
            meal: meal,
            nameRanges: const [],
            componentRanges: const [
              [],
              [(start: 0, end: 5)],
            ],
          ),
        ]);
      });

      test('should hit a meal when the words split between name and a '
          'component', () {
        // Arrange
        final meal = _meal('family', 'وجبة العيلة', [chicken, pepsi]);
        final menu = _menu(meals: [meal]);

        // Act
        final results = searchMenu(menu, 'عيلة بيبسي');

        // Assert
        expect(results.meals, [
          MealHit(
            meal: meal,
            nameRanges: const [(start: 7, end: 11)],
            componentRanges: const [
              [],
              [(start: 0, end: 5)],
            ],
          ),
        ]);
      });

      test('should not hit a meal when a word is in no text', () {
        // Arrange
        final menu = _menu(
          meals: [
            _meal('family', 'وجبة العيلة', [chicken, pepsi]),
          ],
        );

        // Act
        final results = searchMenu(menu, 'عيلة كولا');

        // Assert
        expect(results.meals, isEmpty);
        expect(results.soldOut, isEmpty);
      });

      test('should not hit a meal when only a non default option matches', () {
        // Arrange
        final cola = _item('cola', 'كولا');
        final meal = Meal(
          id: 'family',
          name: 'وجبة العيلة',
          price: 150,
          soldOut: false,
          slots: [
            MealSlot(
              name: 'drink',
              fixed: false,
              options: [
                MealOption(item: cola, priceDiff: 0),
                MealOption(item: pepsi, priceDiff: 0),
              ],
              defaultOption: MealOption(item: cola, priceDiff: 0),
            ),
          ],
        );
        final menu = _menu(meals: [meal]);

        // Act
        final results = searchMenu(menu, 'بيبسي');

        // Assert
        expect(results.meals, isEmpty);
      });

      test('should put a meal where a word starts first when another matches '
          'mid word', () {
        // Arrange
        final midWord = _meal('mid', 'وجبة الجبنة', [pepsi]);
        final starts = _meal('starts', 'وجبة التوفير', [
          _item('romano', 'جبنة رومي'),
        ]);
        final menu = _menu(meals: [midWord, starts]);

        // Act
        final results = searchMenu(menu, 'جبن');

        // Assert
        expect(results.meals.map((h) => h.meal), [starts, midWord]);
      });
    });

    group('sold out tail', () {
      test('should move an item to the tail when it is sold out', () {
        // Arrange
        final out = _item('chicken', 'بيتزا فراخ', soldOut: true);
        final menu = _menu(
          categories: [
            _category('pizza', 'بيتزا', [out]),
          ],
        );

        // Act
        final results = searchMenu(menu, 'فراخ');

        // Assert
        expect(results.items, isEmpty);
        expect(results.soldOut, [
          ItemHit(item: out, nameRanges: const [(start: 6, end: 10)]),
        ]);
      });

      test('should move an item to the tail when every size is sold out', () {
        // Arrange
        final out = _item(
          'chicken',
          'بيتزا فراخ',
          sizes: const [
            ItemSize(key: SizeKey.medium, price: 150, soldOut: true),
            ItemSize(key: SizeKey.large, price: 200, soldOut: true),
          ],
        );
        final menu = _menu(
          categories: [
            _category('pizza', 'بيتزا', [out]),
          ],
        );

        // Act
        final results = searchMenu(menu, 'فراخ');

        // Assert
        expect(results.items, isEmpty);
        expect(results.soldOut.single, isA<ItemHit>());
      });

      test('should move a meal to the tail when a component is sold out', () {
        // Arrange
        final meal = _meal('family', 'وجبة العيلة', [
          _item('pepsi', 'بيبسي', soldOut: true),
        ]);
        final menu = _menu(meals: [meal]);

        // Act
        final results = searchMenu(menu, 'العيلة');

        // Assert
        expect(results.meals, isEmpty);
        expect(results.soldOut.single, isA<MealHit>());
      });

      test('should put items before meals when both are in the tail', () {
        // Arrange
        final outMeal = _meal('family', 'بيتزا العيلة', [
          _item('pepsi', 'بيبسي'),
        ], soldOut: true);
        final outItem = _item('chicken', 'بيتزا فراخ', soldOut: true);
        final menu = _menu(
          categories: [
            _category('pizza', 'فطائر', [outItem]),
          ],
          meals: [outMeal],
        );

        // Act
        final results = searchMenu(menu, 'بيتزا');

        // Assert
        expect(results.soldOut, [isA<ItemHit>(), isA<MealHit>()]);
      });

      test('should put starting names first when the tail has items', () {
        // Arrange
        final cheesePizza = _item(
          'cheese-pizza',
          'بيتزا الجبنة',
          soldOut: true,
        );
        final romano = _item('romano', 'جبنة رومي', soldOut: true);
        final menu = _menu(
          categories: [
            _category('pizza', 'بيتزا', [cheesePizza, romano]),
          ],
        );

        // Act
        final results = searchMenu(menu, 'جبن');

        // Assert
        expect(results.soldOut.map((h) => (h as ItemHit).item), [
          romano,
          cheesePizza,
        ]);
      });
    });
  });
}
