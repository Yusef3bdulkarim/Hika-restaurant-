import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/menu/data/models/menu_item_model.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

void main() {
  final endsAt = DateTime(2026, 12, 31);

  Map<String, dynamic> fixedItemJson() => {
    'categoryId': 'pizza',
    'name': 'بيتزا مارجريتا',
    'order': 1,
    'price': 130,
    'isBestSeller': false,
    'isNew': false,
    'soldOut': false,
    'showInCart': false,
  };

  Map<String, dynamic> sizedItemJson() => {
    ...fixedItemJson()..remove('price'),
    'sizes': [
      {'key': 'small', 'price': 170, 'soldOut': false},
      {'key': 'medium', 'price': 220, 'soldOut': true},
      {'key': 'large', 'price': 270, 'soldOut': false},
    ],
  };

  final throwsBadDoc = throwsA(anyOf(isA<FormatException>(), isA<TypeError>()));

  group('menuItemFromJson', () {
    test('should parse every field when the doc is full', () {
      // Arrange
      final json = {
        ...sizedItemJson(),
        'description': 'صوص طماطم وجبنة موتزاريلا',
        'imageUrl': 'https://example.com/pizza.png',
        'addons': [
          {'id': 'cheese', 'name': 'جبنة زيادة', 'price': 25},
        ],
        'flavors': {
          'count': 4,
          'options': [
            {'id': 'nutella', 'name': 'نوتيلا'},
          ],
        },
        'discount': {'percent': 20, 'endsAt': endsAt},
        'isBestSeller': true,
        'isNew': true,
      };

      // Act
      final result = menuItemFromJson('margherita', json);

      // Assert
      expect(result.order, 1);
      expect(
        result.item,
        MenuItem(
          id: 'margherita',
          categoryId: 'pizza',
          name: 'بيتزا مارجريتا',
          description: 'صوص طماطم وجبنة موتزاريلا',
          imageUrl: 'https://example.com/pizza.png',
          sizes: const [
            ItemSize(key: SizeKey.small, price: 170, soldOut: false),
            ItemSize(key: SizeKey.medium, price: 220, soldOut: true),
            ItemSize(key: SizeKey.large, price: 270, soldOut: false),
          ],
          addons: const [Addon(id: 'cheese', name: 'جبنة زيادة', price: 25)],
          flavors: const FlavorGroup(
            count: 4,
            options: [FlavorOption(id: 'nutella', name: 'نوتيلا')],
          ),
          discount: ItemDiscount(percent: 20, endsAt: endsAt),
          isBestSeller: true,
          isNew: true,
          soldOut: false,
        ),
      );
    });

    test('should read a fixed price with no sizes when price is set', () {
      final item = menuItemFromJson('m', fixedItemJson()).item;

      expect(item.price, 130);
      expect(item.sizes, isEmpty);
    });

    test('should read the sizes with no price when sizes are set', () {
      final item = menuItemFromJson('m', sizedItemJson()).item;

      expect(item.price, isNull);
      expect(item.sizes.map((size) => size.key), SizeKey.values);
    });

    test('should accept a whole double when the price is 130.0', () {
      final json = fixedItemJson()..['price'] = 130.0;

      expect(menuItemFromJson('m', json).item.price, 130);
    });

    test('should throw when the price is a fraction', () {
      final json = fixedItemJson()..['price'] = 130.5;

      expect(() => menuItemFromJson('m', json), throwsFormatException);
    });

    test('should throw when both price and sizes are set', () {
      final json = sizedItemJson()..['price'] = 130;

      expect(() => menuItemFromJson('m', json), throwsFormatException);
    });

    test('should throw when neither price nor sizes is set', () {
      final json = fixedItemJson()..remove('price');

      expect(() => menuItemFromJson('m', json), throwsFormatException);
    });

    test('should throw when sizes is an empty list', () {
      final json = sizedItemJson()..['sizes'] = <Object>[];

      expect(() => menuItemFromJson('m', json), throwsFormatException);
    });

    test('should throw when a size key is unknown', () {
      final json = sizedItemJson()
        ..['sizes'] = [
          {'key': 'family', 'price': 300, 'soldOut': false},
        ];

      expect(() => menuItemFromJson('m', json), throwsFormatException);
    });

    test('should throw when a size key repeats', () {
      final json = sizedItemJson()
        ..['sizes'] = [
          {'key': 'small', 'price': 170, 'soldOut': false},
          {'key': 'small', 'price': 180, 'soldOut': false},
        ];

      expect(() => menuItemFromJson('m', json), throwsFormatException);
    });

    test('should throw when the discount percent is 0', () {
      final json = fixedItemJson()
        ..['discount'] = {'percent': 0, 'endsAt': endsAt};

      expect(() => menuItemFromJson('m', json), throwsFormatException);
    });

    test('should throw when the discount percent is 100', () {
      final json = fixedItemJson()
        ..['discount'] = {'percent': 100, 'endsAt': endsAt};

      expect(() => menuItemFromJson('m', json), throwsFormatException);
    });

    test('should throw when the flavor count is 0', () {
      final json = fixedItemJson()
        ..['flavors'] = {
          'count': 0,
          'options': [
            {'id': 'nutella', 'name': 'نوتيلا'},
          ],
        };

      expect(() => menuItemFromJson('m', json), throwsFormatException);
    });

    test('should throw when the flavor options are empty', () {
      final json = fixedItemJson()
        ..['flavors'] = {'count': 4, 'options': <Object>[]};

      expect(() => menuItemFromJson('m', json), throwsFormatException);
    });

    test('should throw when an addon id repeats', () {
      final json = fixedItemJson()
        ..['addons'] = [
          {'id': 'cheese', 'name': 'جبنة زيادة', 'price': 25},
          {'id': 'cheese', 'name': 'جبنة شيدر', 'price': 30},
        ];

      expect(() => menuItemFromJson('m', json), throwsFormatException);
    });

    test('should throw when soldOut is missing', () {
      final json = fixedItemJson()..remove('soldOut');

      expect(() => menuItemFromJson('m', json), throwsBadDoc);
    });

    test('should read showInCart as true when the doc has true', () {
      final json = fixedItemJson()..['showInCart'] = true;

      expect(menuItemFromJson('m', json).item.showInCart, isTrue);
    });

    test('should read showInCart as false when the doc has false', () {
      final json = fixedItemJson()..['showInCart'] = false;

      expect(menuItemFromJson('m', json).item.showInCart, isFalse);
    });

    test('should throw when showInCart is missing', () {
      final json = fixedItemJson()..remove('showInCart');

      expect(() => menuItemFromJson('m', json), throwsBadDoc);
    });

    test('should throw when showInCart is not a bool', () {
      final json = fixedItemJson()..['showInCart'] = 'true';

      expect(() => menuItemFromJson('m', json), throwsBadDoc);
    });

    test('should throw when the name is blank', () {
      final json = fixedItemJson()..['name'] = '  ';

      expect(() => menuItemFromJson('m', json), throwsFormatException);
    });

    test(
      'should give null and empty values when optional fields are absent',
      () {
        final item = menuItemFromJson('m', fixedItemJson()).item;

        expect(item.description, isNull);
        expect(item.imageUrl, isNull);
        expect(item.addons, isEmpty);
        expect(item.flavors, isNull);
        expect(item.discount, isNull);
      },
    );
  });

  group('categoryFromJson', () {
    test('should parse every field when the doc is full', () {
      final category = categoryFromJson('pizza', {
        'name': 'بيتزا',
        'order': 2,
        'imageUrl': 'https://example.com/pizza.png',
      });

      expect(category, (
        id: 'pizza',
        name: 'بيتزا',
        order: 2,
        imageUrl: 'https://example.com/pizza.png',
      ));
    });

    test('should give a null imageUrl when it is absent', () {
      final category = categoryFromJson('pizza', {'name': 'بيتزا', 'order': 2});

      expect(category.imageUrl, isNull);
    });

    test('should throw when order is missing', () {
      expect(() => categoryFromJson('pizza', {'name': 'بيتزا'}), throwsBadDoc);
    });
  });
}
