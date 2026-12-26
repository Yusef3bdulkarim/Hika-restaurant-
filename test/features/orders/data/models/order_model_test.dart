import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/orders/data/models/order_model.dart';
import 'package:hika_app/features/orders/domain/entities/order.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';

void main() {
  // The fixtures keep instants as ISO strings, since JSON has none. The data
  // source gives the model DateTime values, so the loader turns the strings
  // under the instant keys into DateTime first.
  const instantKeys = {
    'createdAt',
    'expectedAt',
    'from',
    'to',
    'holdUntil',
    'sentAt',
    'at',
  };

  Object? withDates(Object? json) => switch (json) {
    final Map<String, dynamic> map => <String, dynamic>{
      for (final MapEntry(:key, :value) in map.entries)
        key: value is String && instantKeys.contains(key)
            ? DateTime.parse(value)
            : withDates(value),
    },
    final List<Object?> list => [for (final value in list) withDates(value)],
    _ => json,
  };

  Map<String, dynamic> fixture(String name) => withDates(
    jsonDecode(File('test/fixtures/orders/$name.json').readAsStringSync()),
  ) as Map<String, dynamic>;

  Map<String, dynamic> cash() => fixture('cash');
  Map<String, dynamic> transfer() => fixture('transfer');
  Map<String, dynamic> pickup() => fixture('pickup');
  Map<String, dynamic> byPhone() => fixture('by_phone');

  Order parse(Map<String, dynamic> json) => orderFromJson('order-1', json);

  Map<String, dynamic> payment(Map<String, dynamic> json) =>
      json['payment'] as Map<String, dynamic>;

  Map<String, dynamic> firstLine(Map<String, dynamic> json) =>
      (json['lines'] as List<Object?>).first as Map<String, dynamic>;

  /// [json] with its payment changed by [changes].
  Map<String, dynamic> withPayment(
    Map<String, dynamic> json,
    Map<String, dynamic> changes,
  ) => json..['payment'] = {...payment(json), ...changes};

  final createdAt = DateTime.parse('2026-01-15T19:00:00.000Z');
  final receipt = {
    'file': 'receipt-1.jpg',
    'sender': null,
    'sentAt': DateTime.parse('2026-01-15T19:30:00.000Z'),
    'attempt': 1,
  };

  group('orderFromJson', () {
    group('order', () {
      test('should read the id number and creation time', () {
        final order = parse(cash());

        expect(order.id, 'order-1');
        expect(order.number, 1001);
        expect(order.createdAt, createdAt);
      });

      for (final status in OrderStatus.values) {
        test('should read the status when it is ${status.name}', () {
          final order = parse(cash()..['status'] = status.name);

          expect(order.status, status);
        });
      }

      test('should throw FormatException when the status is unknown', () {
        expect(() => parse(cash()..['status'] = 'paid'), throwsFormatException);
      });

      test('should throw TypeError when a required field is missing', () {
        expect(
          () => parse(cash()..remove('number')),
          throwsA(isA<TypeError>()),
        );
      });

      test('should ignore a key it does not know', () {
        final order = parse(cash()..['restaurantNote'] = 'عاجل');

        expect(order.number, 1001);
      });
    });

    group('place', () {
      test('should read the area name and description when delivered', () {
        final order = parse(cash());

        expect(
          order.place,
          const DeliveredTo(areaName: 'وسط البلد', description: 'شارع المدرسة'),
        );
      });

      test('should read a pickup when the type is pickup', () {
        final order = parse(pickup());

        expect(order.place, const PickedUp());
      });

      test('should throw FormatException when the type is unknown', () {
        expect(() => parse(cash()..['type'] = 'dineIn'), throwsFormatException);
      });
    });

    group('time', () {
      test('should read the expected time when as soon as possible', () {
        final order = parse(cash());

        expect(
          order.time,
          ExpectedAt(at: DateTime.parse('2026-01-15T19:45:00.000Z')),
        );
      });

      test('should read the slot when booked', () {
        final order = parse(transfer());

        expect(
          order.time,
          BookedFor(
            from: DateTime.parse('2026-01-15T20:00:00.000Z'),
            to: DateTime.parse('2026-01-15T20:30:00.000Z'),
          ),
        );
      });

      test('should read no time when it is null', () {
        final order = parse(byPhone());

        expect(order.time, isNull);
      });

      test('should throw FormatException when the time is missing', () {
        expect(() => parse(cash()..remove('time')), throwsFormatException);
      });

      test('should throw FormatException when the time kind is unknown', () {
        expect(
          () => parse(cash()..['time'] = {'kind': 'later'}),
          throwsFormatException,
        );
      });
    });

    group('lines', () {
      test('should give the same key as the sent item line when it has a size add-ons and a note', () {
        final sent = ItemLine(
          itemId: 'pizza-mixed-meat',
          name: 'بيتزا ميكس لحوم',
          size: SizeKey.medium,
          addonIds: const ['extra-olives', 'ranch-sauce'],
          note: 'من غير بصل',
          qty: 2,
          unitPrice: 180,
        );

        final order = parse(cash());

        expect(order.lines[0], sent);
        expect(order.lines[0].key, sent.key);
      });

      test('should give the same key as the sent item line when a flavor is picked twice', () {
        final sent = ItemLine(
          itemId: 'sweet-feteer-four-seasons',
          name: 'فطير حلو اربع فصول',
          flavorCounts: const {'custard': 2, 'lotus': 1},
          qty: 1,
          unitPrice: 150,
        );

        final order = parse(cash());

        expect(order.lines[1], sent);
        expect(order.lines[1].key, sent.key);
      });

      test('should give the same key as the sent meal line', () {
        final sent = MealLine(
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

        final order = parse(cash());

        expect(order.lines[2], sent);
        expect(order.lines[2].key, sent.key);
      });

      test('should keep the note of a meal line', () {
        final order = parse(byPhone());

        expect(order.lines.single.note, 'بدون صوص');
      });

      test('should not read the add-on name', () {
        final json = cash();
        final addons = firstLine(json)['addons'] as List<Object?>;
        addons[0] = {'id': 'ranch-sauce'};

        final order = parse(json);

        expect((order.lines[0] as ItemLine).addonIds, [
          'extra-olives',
          'ranch-sauce',
        ]);
      });

      test('should throw ArgumentError when the quantity is 21', () {
        final json = cash();
        firstLine(json)['qty'] = 21;

        expect(() => parse(json), throwsArgumentError);
      });

      test('should throw FormatException when the size is unknown', () {
        final json = cash();
        firstLine(json)['size'] = 'family';

        expect(() => parse(json), throwsFormatException);
      });

      test('should throw FormatException when the note is missing', () {
        final json = cash();
        firstLine(json).remove('note');

        expect(() => parse(json), throwsFormatException);
      });

      test('should throw FormatException when a flavor repeats', () {
        final json = cash();
        final line =
            (json['lines'] as List<Object?>)[1] as Map<String, dynamic>;
        line['flavors'] = [
          {'id': 'custard', 'name': 'كاسترد', 'count': 1},
          {'id': 'custard', 'name': 'كاسترد', 'count': 1},
        ];

        expect(() => parse(json), throwsFormatException);
      });

      test('should throw FormatException when there are no lines', () {
        expect(
          () => parse(cash()..['lines'] = <Object?>[]),
          throwsFormatException,
        );
      });

      test('should throw FormatException when the line type is unknown', () {
        final json = cash();
        firstLine(json)['type'] = 'drink';

        expect(() => parse(json), throwsFormatException);
      });
    });

    group('bill code and points', () {
      test('should read the code total fee and points when they are there', () {
        final order = parse(cash());

        expect(order.promoCode, 'HIKA50');
        expect(order.total, 733);
        expect(order.deliveryFee, 25);
        expect(order.points, const Points(points: 70, value: 7));
      });

      test('should read null code fee and points when they are null', () {
        final order = parse(byPhone());

        expect(order.promoCode, isNull);
        expect(order.deliveryFee, isNull);
        expect(order.points, isNull);
      });

      test('should throw FormatException when the code is empty', () {
        expect(() => parse(cash()..['code'] = ' '), throwsFormatException);
      });

      test('should throw FormatException when the code is missing', () {
        expect(() => parse(cash()..remove('code')), throwsFormatException);
      });

      test('should throw FormatException when the points are missing', () {
        expect(() => parse(cash()..remove('points')), throwsFormatException);
      });

      test('should throw FormatException when the fee is missing', () {
        final json = cash();
        (json['bill'] as Map<String, dynamic>).remove('deliveryFee');

        expect(() => parse(json), throwsFormatException);
      });
    });

    group('payment', () {
      test('should read a cash payment', () {
        final order = parse(cash());

        expect(order.payment, const CashPayment());
      });

      test('should read a Vodafone Cash transfer that was just placed', () {
        final order = parse(transfer());

        expect(
          order.payment,
          TransferPayment(
            method: PaymentMethod.vodafoneCash,
            account: const VodafoneCashAccount(
              number: '01012345678',
              name: 'احمد محمد',
            ),
            holdUntil: DateTime.parse('2026-01-15T20:00:00.000Z'),
            reviewMinutes: 10,
            isHoldExtended: false,
            uploadFile: null,
            isReceiptSent: false,
          ),
        );
      });

      test('should read an InstaPay account with its link', () {
        final order = parse(pickup());

        expect(
          (order.payment as TransferPayment).account,
          const InstapayAccount(
            address: 'hika@instapay',
            name: 'محمد علي',
            link: 'https://ipn.eg/S/hika/instapay/abc',
          ),
        );
        expect(
          (order.payment as TransferPayment).method,
          PaymentMethod.instapay,
        );
      });

      test(
        'should read an InstaPay account without a link when it is null',
        () {
          final json = pickup();
          (payment(json)['to'] as Map<String, dynamic>)['link'] = null;

          final order = parse(json);

          expect(
            (order.payment as TransferPayment).account,
            const InstapayAccount(address: 'hika@instapay', name: 'محمد علي'),
          );
        },
      );

      test('should throw FormatException when the link is not https', () {
        final json = pickup();
        (payment(json)['to'] as Map<String, dynamic>)['link'] =
            'http://ipn.eg/S/hika/instapay/abc';

        expect(() => parse(json), throwsFormatException);
      });

      test('should throw FormatException when the link is missing', () {
        final json = pickup();
        (payment(json)['to'] as Map<String, dynamic>).remove('link');

        expect(() => parse(json), throwsFormatException);
      });

      test('should read the upload file when it is there', () {
        final order = parse(
          withPayment(transfer(), {'uploadFile': 'receipt-1.jpg'}),
        );

        expect((order.payment as TransferPayment).uploadFile, 'receipt-1.jpg');
      });

      test('should throw TypeError when the upload file is null', () {
        expect(
          () => parse(withPayment(transfer(), {'uploadFile': null})),
          throwsA(isA<TypeError>()),
        );
      });

      test('should read an extended hold when holdExtended is true', () {
        final order = parse(withPayment(transfer(), {'holdExtended': true}));

        expect((order.payment as TransferPayment).isHoldExtended, isTrue);
      });

      test('should throw FormatException when holdExtended is false', () {
        expect(
          () => parse(withPayment(transfer(), {'holdExtended': false})),
          throwsFormatException,
        );
      });

      test('should throw FormatException when holdExtended is null', () {
        expect(
          () => parse(withPayment(transfer(), {'holdExtended': null})),
          throwsFormatException,
        );
      });

      test('should read a sent receipt when the receipt is there', () {
        final order = parse(withPayment(transfer(), {'receipt': receipt}));

        expect((order.payment as TransferPayment).isReceiptSent, isTrue);
      });

      test('should throw TypeError when the receipt is null', () {
        expect(
          () => parse(withPayment(transfer(), {'receipt': null})),
          throwsA(isA<TypeError>()),
        );
      });

      test('should throw FormatException when the method is unknown', () {
        expect(
          () => parse(withPayment(cash(), {'method': 'card'})),
          throwsFormatException,
        );
      });

      test('should throw TypeError when a transfer has no hold end', () {
        final json = transfer();
        payment(json).remove('holdUntil');

        expect(() => parse(json), throwsA(isA<TypeError>()));
      });
    });

    group('cancel', () {
      final cancelledAt = DateTime.parse('2026-01-15T20:00:00.000Z');

      test('should read no canceller when the order is not cancelled', () {
        final order = parse(cash());

        expect(order.cancelledBy, isNull);
      });

      test('should read the customer when the customer cancelled', () {
        final order = parse(
          cash()
            ..['status'] = 'cancelled'
            ..['cancel'] = {'by': 'customer', 'at': cancelledAt},
        );

        expect(order.cancelledBy, CancelledBy.customer);
      });

      test('should read the hold when the hold ended', () {
        final order = parse(
          transfer()
            ..['status'] = 'cancelled'
            ..['cancel'] = {'by': 'hold', 'at': cancelledAt},
        );

        expect(order.cancelledBy, CancelledBy.hold);
      });

      test('should throw FormatException when the canceller is unknown', () {
        expect(
          () => parse(
            cash()..['cancel'] = {'by': 'restaurant', 'at': cancelledAt},
          ),
          throwsFormatException,
        );
      });

      test('should throw TypeError when the cancel is null', () {
        expect(
          () => parse(cash()..['cancel'] = null),
          throwsA(isA<TypeError>()),
        );
      });
    });

    group('waits for opening', () {
      final opensAt = DateTime.parse('2026-01-16T09:00:00.000Z');

      test('should read the opening time when it is there', () {
        final order = parse(
          byPhone()..['waitsForOpening'] = {'opensAt': opensAt},
        );

        expect(order.waitsForOpening, WaitsForOpening(opensAt: opensAt));
      });

      test('should read no opening time when it is null', () {
        final order = parse(byPhone()..['waitsForOpening'] = {'opensAt': null});

        expect(order.waitsForOpening, const WaitsForOpening(opensAt: null));
      });

      test('should read no wait when the field is null', () {
        final order = parse(byPhone()..['waitsForOpening'] = null);

        expect(order.waitsForOpening, isNull);
      });

      test('should read no wait when the field is missing', () {
        final order = parse(byPhone()..remove('waitsForOpening'));

        expect(order.waitsForOpening, isNull);
      });

      test('should throw TypeError when the field is not a map', () {
        expect(
          () => parse(byPhone()..['waitsForOpening'] = true),
          throwsA(isA<TypeError>()),
        );
      });

      test('should throw FormatException when the opening is missing', () {
        expect(
          () => parse(byPhone()..['waitsForOpening'] = <String, dynamic>{}),
          throwsFormatException,
        );
      });

      test('should throw TypeError when the opening is not a date', () {
        expect(
          () => parse(byPhone()..['waitsForOpening'] = {'opensAt': '11:00'}),
          throwsA(isA<TypeError>()),
        );
      });
    });
  });
}
