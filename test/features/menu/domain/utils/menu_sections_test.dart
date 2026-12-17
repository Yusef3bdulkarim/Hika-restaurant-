import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/utils/menu_sections.dart';

MenuItem _item(
  String id, {
  String categoryId = 'pizza',
  List<ItemSize> sizes = const [],
  bool isBestSeller = false,
  bool soldOut = false,
}) => MenuItem(
  id: id,
  categoryId: categoryId,
  name: 'صنف',
  price: sizes.isEmpty ? 100 : null,
  sizes: sizes,
  isBestSeller: isBestSeller,
  isNew: false,
  soldOut: soldOut,
);

MenuCategory _category(String id, List<MenuItem> items) =>
    MenuCategory(id: id, name: 'قسم', items: items);

Meal _meal(String id, {bool soldOut = false}) =>
    Meal(id: id, name: 'وجبة', price: 200, soldOut: soldOut, slots: const []);

void main() {
  group('menuSections', () {
    test('should return meals with the best sellers then each category when all have content', () {
      // Arrange
      final best = _item('b', isBestSeller: true);
      final pizza = _category('pizza', [best]);
      final drinks = _category('drinks', [_item('d', categoryId: 'drinks')]);
      final meal = _meal('m');
      final menu = Menu(categories: [pizza, drinks], meals: [meal]);

      // Act
      final result = menuSections(menu);

      // Assert
      expect(result, [
        MealsSection([meal], [best]),
        CategorySection(category: pizza, items: [best]),
        CategorySection(category: drinks, items: drinks.items),
      ]);
    });

    test('should leave out the best sellers section when there are meals', () {
      // Arrange
      final menu = Menu(
        categories: [
          _category('pizza', [_item('p', isBestSeller: true)]),
        ],
        meals: [_meal('m')],
      );

      // Act
      final result = menuSections(menu);

      // Assert
      expect(result.whereType<BestSellersSection>(), isEmpty);
    });

    test('should return a best sellers section when there are no meals', () {
      // Arrange
      final best = _item('b', isBestSeller: true);
      final menu = Menu(
        categories: [
          _category('pizza', [best]),
        ],
        meals: const [],
      );

      // Act
      final result = menuSections(menu);

      // Assert
      expect(result.first, BestSellersSection([best]));
    });

    test('should leave a sold out best seller out of the meals section when there are meals', () {
      // Arrange
      final available = _item('a', isBestSeller: true);
      final soldOut = _item('s', isBestSeller: true, soldOut: true);
      final menu = Menu(
        categories: [
          _category('pizza', [soldOut, available]),
        ],
        meals: [_meal('m')],
      );

      // Act
      final result = menuSections(menu);

      // Assert
      expect(result.whereType<MealsSection>().single.bestSellers, [available]);
    });

    test('should return no sections when the menu is empty', () {
      // Arrange
      const menu = Menu(categories: [], meals: []);

      // Act
      final result = menuSections(menu);

      // Assert
      expect(result, isEmpty);
    });

    test('should leave out the meals section when there are no meals', () {
      // Arrange
      final menu = Menu(
        categories: [
          _category('pizza', [_item('p', isBestSeller: true)]),
        ],
        meals: const [],
      );

      // Act
      final result = menuSections(menu);

      // Assert
      expect(result.whereType<MealsSection>(), isEmpty);
    });

    test('should give the meals section no best sellers when no item is a best seller', () {
      // Arrange
      final menu = Menu(
        categories: [
          _category('pizza', [_item('p')]),
        ],
        meals: [_meal('m')],
      );

      // Act
      final result = menuSections(menu);

      // Assert
      expect(result.whereType<MealsSection>().single.bestSellers, isEmpty);
    });

    test('should leave out the best sellers section when every best seller is sold out', () {
      // Arrange
      final menu = Menu(
        categories: [
          _category('pizza', [_item('p', isBestSeller: true, soldOut: true)]),
        ],
        meals: const [],
      );

      // Act
      final result = menuSections(menu);

      // Assert
      expect(result.whereType<BestSellersSection>(), isEmpty);
    });

    test('should leave out a best seller when it is sold out', () {
      // Arrange
      final available = _item('a', isBestSeller: true);
      final soldOut = _item('s', isBestSeller: true, soldOut: true);
      final menu = Menu(
        categories: [
          _category('pizza', [soldOut, available]),
        ],
        meals: const [],
      );

      // Act
      final result = menuSections(menu);

      // Assert
      expect(result.whereType<BestSellersSection>().single.items, [available]);
    });

    test('should leave out a best seller when every size is sold out', () {
      // Arrange
      final available = _item('a', isBestSeller: true);
      final allSizesOut = _item(
        's',
        isBestSeller: true,
        sizes: const [
          ItemSize(key: SizeKey.small, price: 100, soldOut: true),
          ItemSize(key: SizeKey.large, price: 150, soldOut: true),
        ],
      );
      final menu = Menu(
        categories: [
          _category('pizza', [allSizesOut, available]),
        ],
        meals: const [],
      );

      // Act
      final result = menuSections(menu);

      // Assert
      expect(result.whereType<BestSellersSection>().single.items, [available]);
    });

    test('should list best sellers in category order when they come from several categories', () {
      // Arrange
      final pizzaBest = _item('p', isBestSeller: true);
      final drinkBest = _item('d', categoryId: 'drinks', isBestSeller: true);
      final menu = Menu(
        categories: [
          _category('drinks', [drinkBest]),
          _category('pizza', [_item('x'), pizzaBest]),
        ],
        meals: const [],
      );

      // Act
      final result = menuSections(menu);

      // Assert
      expect(result.whereType<BestSellersSection>().single.items, [
        drinkBest,
        pizzaBest,
      ]);
    });

    test('should put sold out meals last and keep order inside each group', () {
      // Arrange
      final a = _meal('a');
      final b = _meal('b', soldOut: true);
      final c = _meal('c');
      final d = _meal('d', soldOut: true);
      final menu = Menu(categories: const [], meals: [a, b, c, d]);

      // Act
      final result = menuSections(menu);

      // Assert
      expect(result.single, MealsSection([a, c, b, d], const []));
    });

    test('should leave out a category when it has no items', () {
      // Arrange
      final pizza = _category('pizza', [_item('p')]);
      final menu = Menu(
        categories: [_category('empty', const []), pizza],
        meals: const [],
      );

      // Act
      final result = menuSections(menu);

      // Assert
      expect(result, [CategorySection(category: pizza, items: pizza.items)]);
    });

    test('should put sold out items last in a category', () {
      // Arrange
      final a = _item('a');
      final b = _item('b', soldOut: true);
      final c = _item('c');
      final pizza = _category('pizza', [a, b, c]);
      final menu = Menu(categories: [pizza], meals: const []);

      // Act
      final result = menuSections(menu);

      // Assert
      expect(result.single, CategorySection(category: pizza, items: [a, c, b]));
    });
  });

  group('bestSellersOf', () {
    test('should return the available best sellers in category order', () {
      // Arrange
      final drinkBest = _item('d', categoryId: 'drinks', isBestSeller: true);
      final pizzaBest = _item('p', isBestSeller: true);
      final menu = Menu(
        categories: [
          _category('drinks', [drinkBest]),
          _category('pizza', [
            _item('x'),
            _item('s', isBestSeller: true, soldOut: true),
            pizzaBest,
          ]),
        ],
        meals: [_meal('m')],
      );

      // Act
      final result = bestSellersOf(menu);

      // Assert
      expect(result, [drinkBest, pizzaBest]);
    });
  });

  group('CategorySection', () {
    test('should report allSoldOut when every item is sold out', () {
      // Arrange
      final section = CategorySection(
        category: _category('pizza', const []),
        items: [_item('a', soldOut: true), _item('b', soldOut: true)],
      );

      // Act
      final result = section.allSoldOut;

      // Assert
      expect(result, isTrue);
    });

    test('should not report allSoldOut when one item is available', () {
      // Arrange
      final section = CategorySection(
        category: _category('pizza', const []),
        items: [_item('a', soldOut: true), _item('b')],
      );

      // Act
      final result = section.allSoldOut;

      // Assert
      expect(result, isFalse);
    });
  });
}
