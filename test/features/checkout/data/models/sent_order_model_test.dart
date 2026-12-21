import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/data/models/cart_model.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/checkout/data/models/sent_order_model.dart';
import 'package:hika_app/features/checkout/domain/entities/sent_order.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

void main() {
  /// What `LocalStorage` gives back after a write.
  Object? stored(Map<String, dynamic> json) => jsonDecode(jsonEncode(json));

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
    promoCode: 'HIKA20',
  );
  final sent = SentOrder(id: 'order-1', cart: cart);

  group('sentOrderToJson', () {
    test('should hold only the id and the cart when written', () {
      // Arrange + Act
      final json = sentOrderToJson(sent);

      // Assert
      expect(json.keys, unorderedEquals(['id', 'cart']));
      expect(json['id'], 'order-1');
      expect(json['cart'], cartToJson(cart));
    });
  });

  group('sentOrderFromJson', () {
    test('should keep the id and every line, note and promo code when round '
        'tripped', () {
      // Arrange
      final json = sentOrderToJson(sent);

      // Act
      final result = sentOrderFromJson(stored(json));

      // Assert
      expect(result, sent);
    });

    test('should throw TypeError when the id is missing', () {
      // Arrange
      final json = {'cart': cartToJson(cart)};

      // Act + Assert
      expect(() => sentOrderFromJson(stored(json)), throwsA(isA<TypeError>()));
    });

    test('should throw TypeError when the id is not a string', () {
      // Arrange
      final json = {'id': 7, 'cart': cartToJson(cart)};

      // Act + Assert
      expect(() => sentOrderFromJson(stored(json)), throwsA(isA<TypeError>()));
    });

    test('should throw ArgumentError when the id is empty', () {
      // Arrange
      final json = {'id': '', 'cart': cartToJson(cart)};

      // Act + Assert
      expect(() => sentOrderFromJson(stored(json)), throwsArgumentError);
    });

    test('should throw TypeError when the cart is missing', () {
      // Arrange
      final json = {'id': 'order-1'};

      // Act + Assert
      expect(() => sentOrderFromJson(stored(json)), throwsA(isA<TypeError>()));
    });

    test('should throw FormatException when a cart line type is unknown', () {
      // Arrange
      final json = {
        'id': 'order-1',
        'cart': {
          'lines': [
            {
              'type': 'drink',
              'itemId': 'cola',
              'name': 'كولا',
              'addonIds': <String>[],
              'flavors': <String, int>{},
              'qty': 1,
              'unitPrice': 20,
            },
          ],
        },
      };

      // Act + Assert
      expect(() => sentOrderFromJson(stored(json)), throwsFormatException);
    });

    test('should throw TypeError when the value is not a map', () {
      // Act + Assert
      expect(() => sentOrderFromJson('order-1'), throwsA(isA<TypeError>()));
    });
  });
}
