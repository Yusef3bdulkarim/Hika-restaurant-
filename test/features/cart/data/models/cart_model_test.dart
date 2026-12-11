import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/data/models/cart_model.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

void main() {
  /// What `LocalStorage` gives back after a write.
  Object? stored(Map<String, dynamic> json) => jsonDecode(jsonEncode(json));

  Map<String, dynamic> itemJson() => {
    'type': 'item',
    'itemId': 'margherita',
    'name': 'بيتزا مارجريتا',
    'addonIds': <String>[],
    'flavors': <String, int>{},
    'qty': 1,
    'unitPrice': 130,
  };

  Map<String, dynamic> mealJson() => {
    'type': 'meal',
    'mealId': 'family',
    'name': 'وجبة العيلة',
    'picks': [
      {'itemId': 'margherita'},
    ],
    'qty': 1,
    'unitPrice': 300,
  };

  Map<String, dynamic> cartJson(Map<String, dynamic> line) => {
    'lines': [line],
  };

  group('cartToJson and cartFromJson', () {
    test('should keep an item line with every choice when round tripped', () {
      // Arrange
      final cart = Cart(
        lines: [
          ItemLine(
            itemId: 'feteer',
            name: 'فطير مشكل',
            size: SizeKey.large,
            addonIds: const ['honey', 'cheese'],
            flavorCounts: const {'nutella': 2, 'lotus': 1},
            note: 'من غير سكر',
            qty: 3,
            unitPrice: 180,
          ),
        ],
      );

      // Act
      final result = cartFromJson(stored(cartToJson(cart)));

      // Assert
      expect(result, cart);
    });

    test('should keep a meal line with picks with and without size', () {
      // Arrange
      final cart = Cart(
        lines: [
          MealLine(
            mealId: 'family',
            name: 'وجبة العيلة',
            picks: const [
              MealPick(itemId: 'margherita', size: SizeKey.medium),
              MealPick(itemId: 'cola'),
            ],
            qty: 2,
            unitPrice: 300,
          ),
        ],
      );

      // Act
      final result = cartFromJson(stored(cartToJson(cart)));

      // Assert
      expect(result, cart);
    });

    test('should keep the promo code and line order when round tripped', () {
      // Arrange
      final cart = Cart(
        lines: [
          ItemLine(itemId: 'a', name: 'صنف ا', qty: 1, unitPrice: 10),
          ItemLine(itemId: 'b', name: 'صنف ب', qty: 1, unitPrice: 20),
        ],
        promoCode: 'HIKA20',
      );

      // Act
      final result = cartFromJson(stored(cartToJson(cart)));

      // Assert
      expect(result, cart);
    });

    test('should keep an empty cart when round tripped', () {
      // Act
      final result = cartFromJson(stored(cartToJson(Cart.empty)));

      // Assert
      expect(result, Cart.empty);
    });
  });

  group('cartToJson', () {
    test('should leave out size note and promo code when they are null', () {
      // Arrange
      final cart = Cart(
        lines: [
          ItemLine(itemId: 'margherita', name: 'بيتزا', qty: 1, unitPrice: 1),
          MealLine(
            mealId: 'family',
            name: 'وجبة',
            picks: const [MealPick(itemId: 'cola')],
            qty: 1,
            unitPrice: 1,
          ),
        ],
      );

      // Act
      final json = cartToJson(cart);

      // Assert
      final lines = json['lines'] as List<Map<String, dynamic>>;
      final pick = (lines[1]['picks'] as List<Map<String, dynamic>>).single;
      expect(json.containsKey('promoCode'), isFalse);
      expect(lines[0].containsKey('size'), isFalse);
      expect(lines[0].containsKey('note'), isFalse);
      expect(lines[1].containsKey('note'), isFalse);
      expect(pick.containsKey('size'), isFalse);
    });
  });

  group('cartFromJson', () {
    test('should give null size note and promo code when they are absent', () {
      // Act
      final cart = cartFromJson(stored(cartJson(itemJson())));

      // Assert
      final line = cart.lines.single as ItemLine;
      expect(cart.promoCode, isNull);
      expect(line.size, isNull);
      expect(line.note, isNull);
    });

    test('should give a null pick size when it is absent', () {
      // Act
      final cart = cartFromJson(stored(cartJson(mealJson())));

      // Assert
      final line = cart.lines.single as MealLine;
      expect(line.picks.single.size, isNull);
    });

    test('should throw TypeError when the value is not a map', () {
      expect(() => cartFromJson(const ['lines']), throwsA(isA<TypeError>()));
    });

    test('should throw TypeError when lines is missing', () {
      expect(() => cartFromJson(stored({})), throwsA(isA<TypeError>()));
    });

    for (final field in [
      'type',
      'itemId',
      'name',
      'addonIds',
      'flavors',
      'qty',
      'unitPrice',
    ]) {
      test('should throw TypeError when item $field is missing', () {
        // Arrange
        final json = cartJson(itemJson()..remove(field));

        // Act and Assert
        expect(() => cartFromJson(stored(json)), throwsA(isA<TypeError>()));
      });
    }

    for (final field in ['mealId', 'name', 'picks', 'qty', 'unitPrice']) {
      test('should throw TypeError when meal $field is missing', () {
        // Arrange
        final json = cartJson(mealJson()..remove(field));

        // Act and Assert
        expect(() => cartFromJson(stored(json)), throwsA(isA<TypeError>()));
      });
    }

    test('should throw TypeError when a pick itemId is missing', () {
      // Arrange
      final json = cartJson(
        mealJson()
          ..['picks'] = [
            {'size': 'small'},
          ],
      );

      // Act and Assert
      expect(() => cartFromJson(stored(json)), throwsA(isA<TypeError>()));
    });

    test('should throw TypeError when qty is not a whole number', () {
      // Arrange
      final json = cartJson(itemJson()..['qty'] = 1.5);

      // Act and Assert
      expect(() => cartFromJson(stored(json)), throwsA(isA<TypeError>()));
    });

    test('should throw TypeError when a flavor count is not a number', () {
      // Arrange
      final json = cartJson(itemJson()..['flavors'] = {'nutella': 'two'});

      // Act and Assert
      expect(() => cartFromJson(stored(json)), throwsA(isA<TypeError>()));
    });

    test('should throw FormatException when the line type is unknown', () {
      // Arrange
      final json = cartJson(itemJson()..['type'] = 'drink');

      // Act and Assert
      expect(() => cartFromJson(stored(json)), throwsA(isA<FormatException>()));
    });

    test('should throw ArgumentError when the item size is unknown', () {
      // Arrange
      final json = cartJson(itemJson()..['size'] = 'huge');

      // Act and Assert
      expect(() => cartFromJson(stored(json)), throwsArgumentError);
    });

    test('should throw ArgumentError when a pick size is unknown', () {
      // Arrange
      final json = cartJson(
        mealJson()
          ..['picks'] = [
            {'itemId': 'margherita', 'size': 'huge'},
          ],
      );

      // Act and Assert
      expect(() => cartFromJson(stored(json)), throwsArgumentError);
    });

    test('should throw ArgumentError when the stored qty is 0', () {
      // Arrange
      final json = cartJson(itemJson()..['qty'] = 0);

      // Act and Assert
      expect(() => cartFromJson(stored(json)), throwsArgumentError);
    });

    test('should throw ArgumentError when the stored name is empty', () {
      // Arrange
      final json = cartJson(mealJson()..['name'] = '  ');

      // Act and Assert
      expect(() => cartFromJson(stored(json)), throwsArgumentError);
    });
  });
}
