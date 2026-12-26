import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/data/models/cart_preview_model.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_bill.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

void main() {
  // The cart the fixture answers, with the ids and prices of the dev menu:
  // (200 - 20 %) + 10 + 15 = 185 and 265.
  final pizza = ItemLine(
    itemId: 'pizza-tuna',
    name: 'بيتزا تونة',
    size: SizeKey.medium,
    addonIds: const ['ranch-sauce', 'extra-olives'],
    note: 'من غير بصل',
    qty: 2,
    unitPrice: 185,
  );
  final meal = MealLine(
    mealId: 'combo-night',
    name: 'كومبو السهرة',
    picks: const [
      MealPick(itemId: 'pizza-mixed-meat', size: SizeKey.medium),
      MealPick(itemId: 'extra-cheese-fries'),
      MealPick(itemId: 'extra-ranch-sauce'),
    ],
    qty: 1,
    unitPrice: 265,
  );
  final cart = Cart(lines: [pizza, meal], promoCode: 'HIKA20');

  Map<String, dynamic> readFixture(String name) =>
      jsonDecode(File('test/fixtures/cart/$name.json').readAsStringSync())
          as Map<String, dynamic>;

  Map<String, dynamic> fixture() => readFixture('preview_response');

  /// The answer for a cart priced with an area.
  Map<String, dynamic> deliveryFixture() =>
      readFixture('preview_response_delivery');

  /// [json] with every map as the callable plugin can give it.
  Object? asPluginValue(Object? json) => switch (json) {
    final Map<Object?, Object?> map => <Object?, Object?>{
      for (final MapEntry(:key, :value) in map.entries)
        key: asPluginValue(value),
    },
    final List<Object?> list => <Object?>[
      for (final value in list) asPluginValue(value),
    ],
    _ => json,
  };

  Map<String, dynamic> lineJson({
    String key = 'a',
    Object? status = 'ok',
    Object? unitPrice = 180,
    Object? oldUnitPrice,
    Object? outItemId,
  }) => {
    'key': key,
    'status': status,
    'unitPrice': unitPrice,
    'oldUnitPrice': oldUnitPrice,
    'outItemId': outItemId,
  };

  CartPreview parseLine(Map<String, dynamic> line) =>
      cartPreviewFromJson(fixture()..['lines'] = [line]);

  CartPreview parseCode(Map<String, dynamic> code) =>
      cartPreviewFromJson(fixture()..['code'] = code);

  Map<String, dynamic> pricedJson({bool free = false}) => {
    'areaId': 'city-c',
    'state': 'ok',
    'fee': 25,
    'free': free,
  };

  const byPhoneJson = <String, dynamic>{'areaId': 'city-c', 'state': 'byPhone'};
  const closedJson = <String, dynamic>{'areaId': 'city-c', 'state': 'closed'};
  const missingJson = <String, dynamic>{'areaId': 'city-c', 'state': 'missing'};

  CartPreview parseDelivery(
    Map<String, dynamic>? delivery, {
    required int? deliveryFee,
  }) => cartPreviewFromJson(
    fixture()
      ..['delivery'] = delivery
      ..['deliveryFee'] = deliveryFee,
  );

  final throwsFormat = throwsA(isA<FormatException>());
  final throwsType = throwsA(isA<TypeError>());

  group('previewRequestToJson', () {
    test(
      'should give the contract map when the cart has a pizza and a meal',
      () {
        // Act
        final json = previewRequestToJson(
          cart,
          useBalance: true,
          areaId: 'city-c',
        );

        // Assert
        expect(json, {
          'lines': [
            {
              'key': '["item","pizza-tuna","medium",["extra-olives","ranch-sauce"],[],"من غير بصل"]',
              'type': 'item',
              'itemId': 'pizza-tuna',
              'size': 'medium',
              'addonIds': ['extra-olives', 'ranch-sauce'],
              'flavors': <String, int>{},
              'qty': 2,
              'unitPrice': 185,
            },
            {
              'key': '["meal","combo-night",[["pizza-mixed-meat","medium"],["extra-cheese-fries",null],["extra-ranch-sauce",null]],null]',
              'type': 'meal',
              'mealId': 'combo-night',
              'picks': [
                {'itemId': 'pizza-mixed-meat', 'size': 'medium'},
                {'itemId': 'extra-cheese-fries', 'size': null},
                {'itemId': 'extra-ranch-sauce', 'size': null},
              ],
              'qty': 1,
              'unitPrice': 265,
            },
          ],
          'promoCode': 'HIKA20',
          'useBalance': true,
          'areaId': 'city-c',
        });
      },
    );

    test('should send the flavors and a null size when the item has them', () {
      // Arrange
      final feteer = ItemLine(
        itemId: 'sweet-feteer-four-seasons',
        name: 'فطير حلو فور سيزون',
        flavorCounts: const {'lotus': 3, 'custard': 1},
        qty: 1,
        unitPrice: 180,
      );

      // Act
      final json = previewRequestToJson(
        Cart(lines: [feteer]),
        useBalance: false,
        areaId: null,
      );

      // Assert
      expect(json['lines'], [
        {
          'key': '["item","sweet-feteer-four-seasons",null,[],[["custard",1],["lotus",3]],null]',
          'type': 'item',
          'itemId': 'sweet-feteer-four-seasons',
          'size': null,
          'addonIds': <String>[],
          'flavors': {'lotus': 3, 'custard': 1},
          'qty': 1,
          'unitPrice': 180,
        },
      ]);
    });

    test('should send a null promo code when the cart has none', () {
      // Act
      final json = previewRequestToJson(
        Cart(lines: [meal]),
        useBalance: true,
        areaId: null,
      );

      // Assert
      expect(json, containsPair('promoCode', null));
    });

    test('should send useBalance false when the balance is off', () {
      // Act
      final json = previewRequestToJson(cart, useBalance: false, areaId: null);

      // Assert
      expect(json['useBalance'], isFalse);
    });

    test('should send a null area when none is chosen', () {
      // Act
      final json = previewRequestToJson(cart, useBalance: true, areaId: null);

      // Assert
      expect(json, containsPair('areaId', null));
    });
  });

  group('cartPreviewFromJson', () {
    final parsed = CartPreview(
      lines: {
        pizza.key: const LineOk(unitPrice: 185),
        meal.key: const LineOk(unitPrice: 265),
      },
      subtotal: 635,
      code: const CodeApplied(code: 'HIKA20', discount: 50),
      codeRule: null,
      freeDelivery: const FreeDelivery(minOrder: 300, left: 0),
      balance: const BalanceState(
        available: 100,
        minUse: 15,
        applied: 100,
        left: 0,
      ),
      points: const Points(points: 380, value: 19),
      earn: null,
      deliveryFee: null,
      delivery: null,
      savings: 130,
      total: 485,
    );
    final parsedDelivery = CartPreview(
      lines: {
        '["item","sweet-feteer-four-seasons",null,[],[["custard",1],["lotus",3]],null]':
            const LineOk(unitPrice: 180),
        meal.key: const LineOk(unitPrice: 265),
      },
      subtotal: 445,
      code: const CodeApplied(code: 'HIKA20', discount: 50),
      codeRule: null,
      freeDelivery: const FreeDelivery(minOrder: 470, left: 75),
      balance: const BalanceState(
        available: 17,
        minUse: 15,
        applied: 17,
        left: 0,
      ),
      points: const Points(points: 260, value: 13),
      earn: null,
      deliveryFee: 25,
      delivery: const DeliveryPriced(areaId: 'city-c', fee: 25, isFree: false),
      savings: 50,
      total: 403,
    );

    group('the fixture', () {
      test('should give every field when the answer is full', () {
        // Act
        final preview = cartPreviewFromJson(fixture());

        // Assert
        expect(preview, parsed);
      });

      test('should keep the lines in the answer order', () {
        // Act
        final preview = cartPreviewFromJson(fixture());

        // Assert
        expect(preview.lines.keys, [pizza.key, meal.key]);
      });

      test('should parse when every map is a Map<Object?, Object?>', () {
        // Act
        final preview = cartPreviewFromJson(asPluginValue(fixture()));

        // Assert
        expect(preview, parsed);
      });
    });

    group('the delivery fixture', () {
      test('should give every field when the cart has an area', () {
        // Act
        final preview = cartPreviewFromJson(deliveryFixture());

        // Assert
        expect(preview, parsedDelivery);
      });

      test('should parse when every map is a Map<Object?, Object?>', () {
        // Act
        final preview = cartPreviewFromJson(asPluginValue(deliveryFixture()));

        // Assert
        expect(preview, parsedDelivery);
      });
    });

    group('line status', () {
      for (final (json, expected) in [
        (lineJson(), const LineOk(unitPrice: 180)),
        (
          lineJson(status: 'priceChanged', oldUnitPrice: 170),
          const LinePriceChanged(unitPrice: 180, oldUnitPrice: 170),
        ),
        (lineJson(status: 'soldOut'), const LineSoldOut(unitPrice: 180)),
        (
          lineJson(status: 'mealPartOut', outItemId: 'sarokh-tuna'),
          const LineMealPartOut(unitPrice: 180, outItemId: 'sarokh-tuna'),
        ),
        (lineJson(status: 'removed', unitPrice: null), const LineRemoved()),
      ]) {
        test('should read the status when it is ${json['status']}', () {
          // Act
          final preview = parseLine(json);

          // Assert
          expect(preview.lines, {'a': expected});
        });
      }

      test('should throw FormatException when the status is unknown', () {
        expect(() => parseLine(lineJson(status: 'late')), throwsFormat);
      });

      for (final (reason, json) in [
        ('ok has no price', lineJson(unitPrice: null)),
        ('ok has an old price', lineJson(oldUnitPrice: 170)),
        ('ok has an out item', lineJson(outItemId: 'sarokh-tuna')),
        ('priceChanged has no old price', lineJson(status: 'priceChanged')),
        ('soldOut has no price', lineJson(status: 'soldOut', unitPrice: null)),
        ('mealPartOut has no out item', lineJson(status: 'mealPartOut')),
        ('removed has a price', lineJson(status: 'removed')),
      ]) {
        test('should throw FormatException when $reason', () {
          expect(() => parseLine(json), throwsFormat);
        });
      }

      test('should throw FormatException when a line key is repeated', () {
        // Arrange
        final json = fixture()..['lines'] = [lineJson(), lineJson()];

        // Act and Assert
        expect(() => cartPreviewFromJson(json), throwsFormat);
      });
    });

    group('code', () {
      for (final (json, expected) in <(Map<String, dynamic>, CodeState)>[
        (
          {'code': 'HIKA20', 'state': 'applied', 'discount': 50},
          const CodeApplied(code: 'HIKA20', discount: 50),
        ),
        (
          {'code': 'HIKA20', 'state': 'belowMin', 'minOrder': 200, 'left': 35},
          const CodeBelowMin(code: 'HIKA20', minOrder: 200, left: 35),
        ),
        (
          {'code': 'NOPE', 'state': 'notFound'},
          const CodeNotFound(code: 'NOPE'),
        ),
        (
          {
            'code': 'OLD10',
            'state': 'expired',
            'endsAt': '2026-12-17T22:00:00.000Z',
          },
          CodeExpired(
            code: 'OLD10',
            endsAt: DateTime.utc(2026, 12, 17, 22).toLocal(),
          ),
        ),
        (
          {'code': 'FETEER15', 'state': 'used'},
          const CodeUsed(code: 'FETEER15'),
        ),
      ]) {
        test('should read the state when it is ${json['state']}', () {
          // Act
          final preview = parseCode(json);

          // Assert
          expect(preview.code, expected);
        });
      }

      test('should throw FormatException when the state is unknown', () {
        expect(
          () => parseCode({'code': 'HIKA20', 'state': 'paused'}),
          throwsFormat,
        );
      });

      test('should throw FormatException when endsAt is not a date', () {
        expect(
          () => parseCode({
            'code': 'OLD10',
            'state': 'expired',
            'endsAt': 'yesterday',
          }),
          throwsFormat,
        );
      });

      for (final (state, field, values) in [
        ('applied', 'discount', <String, Object>{}),
        ('belowMin', 'minOrder', <String, Object>{'left': 35}),
        ('belowMin', 'left', <String, Object>{'minOrder': 200}),
        ('expired', 'endsAt', <String, Object>{}),
      ]) {
        test('should throw TypeError when $state has no $field', () {
          expect(
            () => parseCode({'code': 'HIKA20', 'state': state, ...values}),
            throwsType,
          );
        });
      }
    });

    group('delivery', () {
      for (final (name, json, deliveryFee, expected) in [
        (
          'a fee to pay',
          pricedJson(),
          25,
          const DeliveryPriced(areaId: 'city-c', fee: 25, isFree: false),
        ),
        (
          'free',
          pricedJson(free: true),
          0,
          const DeliveryPriced(areaId: 'city-c', fee: 25, isFree: true),
        ),
        (
          'by phone',
          byPhoneJson,
          null,
          const DeliveryByPhone(areaId: 'city-c'),
        ),
        ('closed', closedJson, null, const DeliveryClosed(areaId: 'city-c')),
        (
          'missing',
          missingJson,
          null,
          const DeliveryAreaMissing(areaId: 'city-c'),
        ),
      ]) {
        test('should read the delivery when it is $name', () {
          // Act
          final preview = parseDelivery(json, deliveryFee: deliveryFee);

          // Assert
          expect(
            (preview.delivery, preview.deliveryFee),
            (expected, deliveryFee),
          );
        });
      }

      for (final (reason, json, deliveryFee) in [
        ('a fee to pay is sent as 0', pricedJson(), 0),
        ('a fee to pay is sent as null', pricedJson(), null),
        ('a fee to pay is sent as another fee', pricedJson(), 35),
        ('free delivery is sent with its fee', pricedJson(free: true), 25),
        ('free delivery is sent as null', pricedJson(free: true), null),
        ('a by phone area has a fee', byPhoneJson, 25),
        ('a by phone area is sent as free', byPhoneJson, 0),
        ('a closed area has a fee', closedJson, 25),
        ('a missing area has a fee', missingJson, 25),
        ('no area has a fee', null, 25),
      ]) {
        test('should throw FormatException when $reason', () {
          expect(
            () => parseDelivery(json, deliveryFee: deliveryFee),
            throwsFormat,
          );
        });
      }

      for (final (name, json, deliveryFee, expected) in [
        (
          'a priced area',
          pricedJson(),
          25,
          const DeliveryPriced(areaId: 'city-c', fee: 25, isFree: false),
        ),
        (
          'a by phone area',
          byPhoneJson,
          null,
          const DeliveryByPhone(areaId: 'city-c'),
        ),
      ]) {
        test('should ignore the extra keys when $name has them', () {
          // Act
          final preview = parseDelivery({
            ...json,
            'minOrder': 100,
            'left': 20,
          }, deliveryFee: deliveryFee);

          // Assert
          expect(preview.delivery, expected);
        });
      }

      test('should throw FormatException when the state is unknown', () {
        expect(
          () => parseDelivery({
            'areaId': 'city-c',
            'state': 'paused',
          }, deliveryFee: null),
          throwsFormat,
        );
      });

      for (final (name, json, deliveryFee, fields) in [
        ('a priced area', pricedJson(), 25, ['areaId', 'state', 'fee', 'free']),
        ('a by phone area', byPhoneJson, null, ['areaId', 'state']),
        ('a closed area', closedJson, null, ['areaId', 'state']),
        ('a missing area', missingJson, null, ['areaId', 'state']),
      ]) {
        for (final field in fields) {
          test('should throw TypeError when $name has no $field', () {
            // Arrange
            final delivery = {...json}..remove(field);

            // Act and Assert
            expect(
              () => parseDelivery(delivery, deliveryFee: deliveryFee),
              throwsType,
            );
          });
        }
      }
    });

    group('nullable fields', () {
      for (final (field, read) in <(String, Object? Function(CartPreview))>[
        ('code', (preview) => preview.code),
        ('freeDelivery', (preview) => preview.freeDelivery),
        ('balance', (preview) => preview.balance),
        ('points', (preview) => preview.points),
        ('deliveryFee', (preview) => preview.deliveryFee),
        ('delivery', (preview) => preview.delivery),
      ]) {
        test('should give null when $field is null', () {
          // Arrange
          final json = fixture()..[field] = null;

          // Act
          final preview = cartPreviewFromJson(json);

          // Assert
          expect(read(preview), isNull);
        });

        test('should throw FormatException when $field is missing', () {
          // Arrange
          final json = fixture()..remove(field);

          // Act and Assert
          expect(() => cartPreviewFromJson(json), throwsFormat);
        });

        test('should throw TypeError when $field has a wrong type', () {
          // Arrange
          final json = fixture()..[field] = 'x';

          // Act and Assert
          expect(() => cartPreviewFromJson(json), throwsType);
        });
      }

      for (final field in ['unitPrice', 'oldUnitPrice', 'outItemId']) {
        test('should throw FormatException when line $field is missing', () {
          // Arrange
          final json = lineJson(status: 'removed', unitPrice: null)
            ..remove(field);

          // Act and Assert
          expect(() => parseLine(json), throwsFormat);
        });

        test('should throw TypeError when line $field has a wrong type', () {
          // Arrange
          final json = lineJson()..[field] = true;

          // Act and Assert
          expect(() => parseLine(json), throwsType);
        });
      }
    });

    group('required fields', () {
      for (final field in ['lines', 'subtotal', 'savings', 'total']) {
        test('should throw TypeError when $field is missing', () {
          // Arrange
          final json = fixture()..remove(field);

          // Act and Assert
          expect(() => cartPreviewFromJson(json), throwsType);
        });
      }

      for (final field in ['key', 'status']) {
        test('should throw TypeError when line $field is missing', () {
          // Arrange
          final json = lineJson()..remove(field);

          // Act and Assert
          expect(() => parseLine(json), throwsType);
        });
      }

      for (final (parent, field) in [
        ('code', 'code'),
        ('code', 'state'),
        ('freeDelivery', 'minOrder'),
        ('freeDelivery', 'left'),
        ('balance', 'available'),
        ('balance', 'minUse'),
        ('balance', 'applied'),
        ('balance', 'left'),
        ('points', 'points'),
        ('points', 'value'),
      ]) {
        test('should throw TypeError when $parent $field is missing', () {
          // Arrange
          final json = fixture();
          (json[parent] as Map<String, dynamic>).remove(field);

          // Act and Assert
          expect(() => cartPreviewFromJson(json), throwsType);
        });
      }
    });

    test('should keep balance values apart when they all differ', () {
      // Arrange
      final json = fixture()
        ..['balance'] = {
          'available': 100,
          'minUse': 15,
          'applied': 60,
          'left': 40,
        };

      // Act
      final preview = cartPreviewFromJson(json);

      // Assert
      expect(
        preview.balance,
        const BalanceState(available: 100, minUse: 15, applied: 60, left: 40),
      );
    });

    test('should throw FormatException when an amount is a fraction', () {
      // Arrange
      final json = fixture()..['total'] = 485.5;

      // Act and Assert
      expect(() => cartPreviewFromJson(json), throwsFormat);
    });

    test('should throw TypeError when the answer is null', () {
      expect(() => cartPreviewFromJson(null), throwsType);
    });
  });

  group('pricedCartToJson and pricedCartFromJson', () {
    Map<String, dynamic> stored(Object? response, {String? areaId}) =>
        jsonDecode(jsonEncode(pricedCartToJson(cart, true, areaId, response)))
            as Map<String, dynamic>;

    PricedCart priced() => PricedCart(
      cart: cart,
      useBalance: true,
      areaId: null,
      preview: cartPreviewFromJson(fixture()),
    );

    test('should keep the cart switch and preview when round tripped', () {
      // Act
      final result = pricedCartFromJson(stored(fixture()));

      // Assert
      expect(result, priced());
    });

    test('should keep the area when round tripped with one', () {
      // Act
      final result = pricedCartFromJson(
        stored(deliveryFixture(), areaId: 'city-c'),
      );

      // Assert
      expect(
        result,
        PricedCart(
          cart: cart,
          useBalance: true,
          areaId: 'city-c',
          preview: cartPreviewFromJson(deliveryFixture()),
        ),
      );
    });

    test('should throw FormatException when areaId is missing', () {
      // Arrange
      final json = stored(fixture())..remove('areaId');

      // Act and Assert
      expect(() => pricedCartFromJson(json), throwsFormat);
    });

    test('should keep them when the answer has Map<Object?, Object?>', () {
      // Act
      final result = pricedCartFromJson(stored(asPluginValue(fixture())));

      // Assert
      expect(result, priced());
    });

    for (final field in ['cart', 'useBalance', 'response']) {
      test('should throw TypeError when $field is missing', () {
        // Arrange
        final json = stored(fixture())..remove(field);

        // Act and Assert
        expect(() => pricedCartFromJson(json), throwsType);
      });
    }

    test('should throw ArgumentError when the stored cart is not valid', () {
      // Arrange
      final json = stored(fixture());
      final lines = (json['cart'] as Map<String, dynamic>)['lines'];
      ((lines as List<dynamic>).first as Map<String, dynamic>)['qty'] = 0;

      // Act and Assert
      expect(() => pricedCartFromJson(json), throwsArgumentError);
    });
  });
}
