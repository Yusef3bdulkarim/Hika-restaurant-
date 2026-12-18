import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/menu/data/mappers/menu_mapper.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

void main() {
  MenuDoc categoryDoc(String id, {int order = 1}) =>
      (id: id, data: {'name': 'فئة $id', 'order': order});

  Map<String, dynamic> itemData(String categoryId, {int order = 1}) => {
    'categoryId': categoryId,
    'name': 'صنف',
    'price': 50,
    'order': order,
    'soldOut': false,
    'isBestSeller': false,
    'isNew': false,
    'showInCart': false,
  };

  MenuDoc itemDoc(String id, String categoryId, {int order = 1}) =>
      (id: id, data: itemData(categoryId, order: order));

  MenuDoc sizedItemDoc(String id, String categoryId) => (
    id: id,
    data: {
      ...itemData(categoryId)..remove('price'),
      'sizes': [
        {'key': 'small', 'price': 80, 'soldOut': false},
        {'key': 'medium', 'price': 110, 'soldOut': false},
      ],
    },
  );

  Map<String, dynamic> optionData(String itemId, {String? sizeKey}) => {
    'itemId': itemId,
    'sizeKey': ?sizeKey,
    'priceDiff': 0,
  };

  Map<String, dynamic> slotData(
    String defaultItemId,
    List<Map<String, dynamic>> options,
  ) => {
    'name': 'خانة',
    'fixed': options.length == 1,
    'defaultItemId': defaultItemId,
    'options': options,
  };

  MenuDoc mealDoc(
    String id, {
    int order = 1,
    List<Map<String, dynamic>>? slots,
  }) => (
    id: id,
    data: {
      'name': 'وجبة $id',
      'price': 160,
      'order': order,
      'soldOut': false,
      'slots':
          slots ??
          [
            slotData('rocket', [optionData('rocket')]),
          ],
    },
  );

  List<String> categoryIds(List<MenuDoc> categories, List<MenuDoc> items) =>
      toMenu(
        categories: categories,
        items: items,
        meals: const [],
      ).categories.map((category) => category.id).toList();

  group('toMenu', () {
    test('should return an empty menu when there are no docs', () {
      // Act
      final menu = toMenu(
        categories: const [],
        items: const [],
        meals: const [],
      );

      // Assert
      expect(menu.isEmpty, isTrue);
    });

    test(
      'should sort categories items and meals by order when the orders differ',
      () {
        // Arrange
        final categories = [
          categoryDoc('pizza', order: 2),
          categoryDoc('rockets'),
        ];
        final items = [
          itemDoc('rocket_shrimp', 'rockets', order: 2),
          itemDoc('rocket', 'rockets'),
          itemDoc('margherita', 'pizza'),
        ];
        final meals = [mealDoc('family', order: 2), mealDoc('single')];

        // Act
        final menu = toMenu(categories: categories, items: items, meals: meals);

        // Assert
        expect(menu.categories.map((category) => category.id), [
          'rockets',
          'pizza',
        ]);
        expect(menu.categories.first.items.map((item) => item.id), [
          'rocket',
          'rocket_shrimp',
        ]);
        expect(menu.meals.map((meal) => meal.id), ['single', 'family']);
      },
    );

    test('should sort by id when the order is the same', () {
      // Arrange
      final categories = [categoryDoc('b'), categoryDoc('a')];
      final items = [itemDoc('x', 'a'), itemDoc('y', 'b')];

      // Act
      final ids = categoryIds(categories, items);

      // Assert
      expect(ids, ['a', 'b']);
    });

    test('should leave out a bad item and keep the others', () {
      // Arrange
      final badItem = (id: 'bad', data: {...itemData('rockets'), 'name': ''});

      // Act
      final menu = toMenu(
        categories: [categoryDoc('rockets')],
        items: [badItem, itemDoc('rocket', 'rockets')],
        meals: const [],
      );

      // Assert
      expect(menu.categories.single.items.map((item) => item.id), ['rocket']);
    });

    test('should leave out an item when its category is unknown', () {
      // Act
      final menu = toMenu(
        categories: [categoryDoc('rockets')],
        items: [itemDoc('rocket', 'rockets'), itemDoc('lost', 'unknown')],
        meals: const [],
      );

      // Assert
      expect(menu.itemById('lost'), isNull);
    });

    test('should leave out a category when it has no items', () {
      // Act
      final ids = categoryIds(
        [categoryDoc('rockets'), categoryDoc('empty')],
        [itemDoc('rocket', 'rockets')],
      );

      // Assert
      expect(ids, ['rockets']);
    });

    test('should leave out a bad meal doc and keep the others', () {
      // Arrange
      final badMeal = (id: 'bad', data: {...mealDoc('bad').data, 'price': 'x'});

      // Act
      final menu = toMenu(
        categories: [categoryDoc('rockets')],
        items: [itemDoc('rocket', 'rockets')],
        meals: [badMeal, mealDoc('single')],
      );

      // Assert
      expect(menu.meals.map((meal) => meal.id), ['single']);
    });

    test(
      'should resolve meal options to the menu items when every option matches',
      () {
        // Act
        final menu = toMenu(
          categories: [categoryDoc('rockets')],
          items: [itemDoc('rocket', 'rockets')],
          meals: [mealDoc('single')],
        );

        // Assert
        final slot = menu.meals.single.slots.single;
        expect(slot.defaultOption.item, menu.itemById('rocket'));
        expect(slot.options, [slot.defaultOption]);
      },
    );

    test('should drop a meal option when its item is missing', () {
      // Arrange
      final meal = mealDoc(
        'single',
        slots: [
          slotData('rocket', [optionData('rocket'), optionData('missing')]),
        ],
      );

      // Act
      final menu = toMenu(
        categories: [categoryDoc('rockets')],
        items: [itemDoc('rocket', 'rockets')],
        meals: [meal],
      );

      // Assert
      final options = menu.meals.single.slots.single.options;
      expect(options.map((option) => option.item.id), ['rocket']);
    });

    test('should drop a meal option when the item does not have its size', () {
      // Arrange
      final meal = mealDoc(
        'single',
        slots: [
          slotData('rocket', [
            optionData('rocket'),
            optionData('margherita', sizeKey: 'large'),
          ]),
        ],
      );

      // Act
      final menu = toMenu(
        categories: [categoryDoc('rockets')],
        items: [
          itemDoc('rocket', 'rockets'),
          sizedItemDoc('margherita', 'rockets'),
        ],
        meals: [meal],
      );

      // Assert
      final options = menu.meals.single.slots.single.options;
      expect(options.map((option) => option.item.id), ['rocket']);
    });

    test('should drop a meal option when a fixed price item has a size', () {
      // Arrange
      final meal = mealDoc(
        'single',
        slots: [
          slotData('margherita', [
            optionData('margherita', sizeKey: 'small'),
            optionData('rocket', sizeKey: 'small'),
          ]),
        ],
      );

      // Act
      final menu = toMenu(
        categories: [categoryDoc('rockets')],
        items: [
          itemDoc('rocket', 'rockets'),
          sizedItemDoc('margherita', 'rockets'),
        ],
        meals: [meal],
      );

      // Assert
      final options = menu.meals.single.slots.single.options;
      expect(options.map((option) => option.item.id), ['margherita']);
    });

    test('should drop a meal option when a sized item has no size key', () {
      // Arrange
      final meal = mealDoc(
        'single',
        slots: [
          slotData('rocket', [optionData('rocket'), optionData('margherita')]),
        ],
      );

      // Act
      final menu = toMenu(
        categories: [categoryDoc('rockets')],
        items: [
          itemDoc('rocket', 'rockets'),
          sizedItemDoc('margherita', 'rockets'),
        ],
        meals: [meal],
      );

      // Assert
      final options = menu.meals.single.slots.single.options;
      expect(options.map((option) => option.item.id), ['rocket']);
    });

    test('should set the item size when a sized option matches', () {
      // Arrange
      final meal = mealDoc(
        'single',
        slots: [
          slotData('margherita', [optionData('margherita', sizeKey: 'medium')]),
        ],
      );

      // Act
      final menu = toMenu(
        categories: [categoryDoc('pizza')],
        items: [sizedItemDoc('margherita', 'pizza')],
        meals: [meal],
      );

      // Assert
      final size = menu.meals.single.slots.single.defaultOption.size;
      expect(
        size,
        const ItemSize(key: SizeKey.medium, price: 110, soldOut: false),
      );
    });

    test('should leave out a meal when its default option is dropped', () {
      // Arrange
      final meal = mealDoc(
        'single',
        slots: [
          slotData('missing', [optionData('missing'), optionData('rocket')]),
        ],
      );

      // Act
      final menu = toMenu(
        categories: [categoryDoc('rockets')],
        items: [itemDoc('rocket', 'rockets')],
        meals: [meal],
      );

      // Assert
      expect(menu.meals, isEmpty);
    });

    test('should leave out a meal when a slot loses all its options', () {
      // Arrange
      final meal = mealDoc(
        'single',
        slots: [
          slotData('rocket', [optionData('rocket')]),
          slotData('fries', [optionData('fries')]),
        ],
      );

      // Act
      final menu = toMenu(
        categories: [categoryDoc('rockets')],
        items: [itemDoc('rocket', 'rockets')],
        meals: [meal],
      );

      // Assert
      expect(menu.meals, isEmpty);
    });
  });
}
