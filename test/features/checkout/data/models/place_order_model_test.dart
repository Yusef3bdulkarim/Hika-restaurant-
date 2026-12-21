import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/data/models/cart_preview_model.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/checkout/data/models/place_order_model.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_options.dart';
import 'package:hika_app/features/checkout/domain/entities/order_request.dart';
import 'package:hika_app/features/checkout/domain/entities/place_order_result.dart';
import 'package:hika_app/features/checkout/domain/utils/draft_rules.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/orders/domain/entities/order.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';

void main() {
  // The lines of the `preview_response` fixture, with the ids of the dev menu.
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
  final sentKeys = [pizza.key, meal.key];

  final slot = TimeSlot(
    start: DateTime.utc(2026, 12, 22, 20),
    from: 1320,
    to: 1350,
    transfer: true,
  );

  OrderRequest request({
    List<CartLine>? lines,
    CheckoutMethod method = CheckoutMethod.delivery,
    String? addressId = 'addr-1',
    TimeChoice? time,
    int? deliveryFee = 25,
  }) => OrderRequest(
    id: 'order-1',
    lines: lines ?? [pizza, meal],
    promoCode: 'HIKA20',
    useBalance: true,
    method: method,
    addressId: addressId,
    time: time ?? SlotChoice(slot),
    phone: '01012345678',
    payment: PaymentMethod.vodafoneCash,
    seen: SeenBill(discount: 50, deliveryFee: deliveryFee, balance: 17),
  );

  Map<String, dynamic> fixture() => jsonDecode(
    File('test/fixtures/cart/preview_response.json').readAsStringSync(),
  ) as Map<String, dynamic>;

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

  Map<String, dynamic> placed({Object? status = 'received'}) => {
    'result': 'placed',
    'number': 1042,
    'status': status,
  };

  Map<String, dynamic> changed({
    Object? bill,
    Object? time,
    Object? transferOff,
  }) => {
    'result': 'changed',
    'bill': bill ?? fixture(),
    'time': time,
    'transferOff': transferOff,
  };

  PlaceOrderResult read(Object? json) =>
      placeOrderResultFromJson(json, sentKeys: sentKeys);

  group('placeOrderRequestToJson', () {
    test('should send the exact map when delivering at a slot', () {
      // Act
      final json = placeOrderRequestToJson(request(), appVersion: '1.2.0');

      // Assert
      expect(json, {
        'id': 'order-1',
        'lines': [
          {
            'key': pizza.key,
            'type': 'item',
            'itemId': 'pizza-tuna',
            'size': 'medium',
            'addonIds': ['extra-olives', 'ranch-sauce'],
            'flavors': <String, int>{},
            'qty': 2,
            'unitPrice': 185,
            'note': 'من غير بصل',
          },
          {
            'key': meal.key,
            'type': 'meal',
            'mealId': 'combo-night',
            'picks': [
              {'itemId': 'pizza-mixed-meat', 'size': 'medium'},
              {'itemId': 'extra-cheese-fries', 'size': null},
              {'itemId': 'extra-ranch-sauce', 'size': null},
            ],
            'qty': 1,
            'unitPrice': 265,
            'note': null,
          },
        ],
        'promoCode': 'HIKA20',
        'useBalance': true,
        'type': 'delivery',
        'addressId': 'addr-1',
        'time': {'kind': 'slot', 'start': '2026-12-22T20:00:00.000Z'},
        'phone': '01012345678',
        'payment': 'vodafoneCash',
        'seen': {'discount': 50, 'deliveryFee': 25, 'balance': 17},
        'appVersion': '1.2.0',
      });
    });

    test('should send pickup with a null address and no fee when picking up '
        'as soon as possible', () {
      // Act
      final json = placeOrderRequestToJson(
        request(
          method: CheckoutMethod.pickup,
          addressId: null,
          time: const AsapChoice(),
          deliveryFee: null,
        ),
        appVersion: '1.2.0',
      );

      // Assert
      expect(json['type'], 'pickup');
      expect(json.containsKey('addressId'), isTrue);
      expect(json['addressId'], isNull);
      expect(json['time'], {'kind': 'asap'});
      expect(json['seen'], {
        'discount': 50,
        'deliveryFee': null,
        'balance': 17,
      });
    });

    test(
      'should send the slot start in UTC when the slot is in local time',
      () {
        // Arrange
        final local = TimeSlot(
          start: DateTime.utc(2026, 12, 22, 20).toLocal(),
          from: 1320,
          to: 1350,
          transfer: true,
        );

        // Act
        final json = placeOrderRequestToJson(
          request(time: SlotChoice(local)),
          appVersion: '1.2.0',
        );

        // Assert
        expect(json['time'], {
          'kind': 'slot',
          'start': '2026-12-22T20:00:00.000Z',
        });
      },
    );

    test('should send the note of a line when it has one', () {
      // Arrange
      final noted = MealLine(
        mealId: 'combo-night',
        name: 'كومبو السهرة',
        picks: const [MealPick(itemId: 'pizza-mixed-meat')],
        qty: 1,
        unitPrice: 265,
        note: 'زيادة جبنة',
      );

      // Act
      final json = placeOrderRequestToJson(
        request(lines: [noted]),
        appVersion: '1.2.0',
      );

      // Assert
      final line = (json['lines'] as List<Object?>).single as Map;
      expect(line['note'], 'زيادة جبنة');
    });

    test(
      'should send null promo code and no balance when the bill had none',
      () {
        // Arrange
        final bare = OrderRequest(
          id: 'order-1',
          lines: [meal],
          promoCode: null,
          useBalance: false,
          method: CheckoutMethod.pickup,
          addressId: null,
          time: const AsapChoice(),
          phone: '01012345678',
          payment: PaymentMethod.cash,
          seen: const SeenBill(discount: 0, deliveryFee: null, balance: 0),
        );

        // Act
        final json = placeOrderRequestToJson(bare, appVersion: '1.2.0');

        // Assert
        expect(json.containsKey('promoCode'), isTrue);
        expect(json['promoCode'], isNull);
        expect(json['useBalance'], isFalse);
        expect(json['payment'], 'cash');
      },
    );

    test('should throw ArgumentError when the request has no time', () {
      // Act + Assert
      expect(
        () => placeOrderRequestToJson(
          request(time: const NoTime(lost: null)),
          appVersion: '1.2.0',
        ),
        throwsArgumentError,
      );
    });
  });

  group('placeOrderResultFromJson', () {
    group('placed', () {
      for (final status in OrderStatus.values) {
        test('should return OrderPlaced when the status is ${status.name}', () {
          // Act
          final result = read(asPluginValue(placed(status: status.name)));

          // Assert
          expect(result, OrderPlaced(number: 1042, status: status));
        });
      }

      test('should throw FormatException when the status is unknown', () {
        // Act + Assert
        expect(() => read(placed(status: 'cooking')), throwsFormatException);
      });

      test('should throw TypeError when the number is missing', () {
        // Act + Assert
        expect(
          () => read(placed()..remove('number')),
          throwsA(isA<TypeError>()),
        );
      });

      test('should throw FormatException when the number is a fraction', () {
        // Act + Assert
        expect(() => read(placed()..['number'] = 10.5), throwsFormatException);
      });
    });

    group('changed', () {
      test('should return the bill with nothing lost when time and transferOff '
          'are null', () {
        // Act
        final result = read(asPluginValue(changed()));

        // Assert
        expect(
          result,
          OrderChanged(
            preview: cartPreviewFromJson(fixture()),
            time: null,
            transferOff: null,
          ),
        );
      });

      for (final (name, reason) in <(String, TimeLostReason)>[
        ('ended', TimeLostReason.asapEnded),
        ('closed', TimeLostReason.closed),
        ('slotGone', TimeLostReason.slotGone),
      ]) {
        test('should read time $name as ${reason.name}', () {
          // Act
          final result = read(changed(time: name)) as OrderChanged;

          // Assert
          expect(result.time, reason);
        });
      }

      for (final reason in TransferLostReason.values) {
        test('should read transferOff ${reason.name}', () {
          // Act
          final result =
              read(changed(transferOff: reason.name)) as OrderChanged;

          // Assert
          expect(result.transferOff, reason);
        });
      }

      test('should throw FormatException when the time reason is unknown', () {
        // Act + Assert
        expect(() => read(changed(time: 'late')), throwsFormatException);
      });

      test(
        'should throw FormatException when the transfer reason is unknown',
        () {
          // Act + Assert
          expect(
            () => read(changed(transferOff: 'off')),
            throwsFormatException,
          );
        },
      );

      test('should throw FormatException when time is missing', () {
        // Act + Assert
        expect(() => read(changed()..remove('time')), throwsFormatException);
      });

      test('should throw FormatException when transferOff is missing', () {
        // Act + Assert
        expect(
          () => read(changed()..remove('transferOff')),
          throwsFormatException,
        );
      });

      test('should throw FormatException when the bill misses a sent line', () {
        // Arrange
        final bill = fixture();
        (bill['lines'] as List<Object?>).removeLast();

        // Act + Assert
        expect(() => read(changed(bill: bill)), throwsFormatException);
      });

      test('should throw FormatException when the bill has a line more', () {
        // Arrange
        final bill = fixture();
        (bill['lines'] as List<Object?>).add({
          'key': '["item","fries",null,[],[],null]',
          'status': 'ok',
          'unitPrice': 40,
          'oldUnitPrice': null,
          'outItemId': null,
        });

        // Act + Assert
        expect(() => read(changed(bill: bill)), throwsFormatException);
      });

      test('should throw FormatException when a bill line has another key', () {
        // Arrange
        final bill = fixture();
        ((bill['lines'] as List<Object?>).first
                as Map<String, dynamic>)['key'] =
            '["item","fries",null,[],[],null]';

        // Act + Assert
        expect(() => read(changed(bill: bill)), throwsFormatException);
      });

      test('should throw TypeError when the bill is not a map', () {
        // Act + Assert
        expect(() => read(changed(bill: 'bill')), throwsA(isA<TypeError>()));
      });
    });

    test('should throw FormatException when the result is unknown', () {
      // Act + Assert
      expect(
        () => read({'result': 'queued', 'number': 1}),
        throwsFormatException,
      );
    });

    test('should throw TypeError when the answer is not a map', () {
      // Act + Assert
      expect(() => read('placed'), throwsA(isA<TypeError>()));
    });
  });
}
