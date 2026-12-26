import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/notifications/presentation/widgets/push_sample_cards.dart';
import 'package:hika_app/features/orders/domain/entities/order.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:hika_app/features/orders/presentation/order_placed_text.dart';
import 'package:intl/date_symbol_data_local.dart';

const _delivered = DeliveredTo(
  areaName: 'منطقة ج',
  description: 'بجوار مسجد النور',
);

/// Tuesday 22 December 2026, 9:00 م.
final _now = DateTime(2026, 12, 22, 21);

final _asap = ExpectedAt(at: DateTime(2026, 12, 22, 21, 40));
final _pickupAsap = ExpectedAt(at: DateTime(2026, 12, 22, 21, 20));
final _tomorrowSlot = BookedFor(
  from: DateTime(2026, 12, 23, 22),
  to: DateTime(2026, 12, 23, 22, 30),
);

final _vodafone = TransferPayment(
  method: PaymentMethod.vodafoneCash,
  account: const VodafoneCashAccount(number: '01012345678', name: 'هيكا'),
  holdUntil: DateTime(2026, 12, 22, 21, 30),
  reviewMinutes: 10,
  isHoldExtended: false,
  uploadFile: null,
  isReceiptSent: false,
);

Order _order({
  required OrderPlace place,
  required OrderTime? time,
  Points? points = const Points(points: 260, value: 13),
  OrderPayment payment = const CashPayment(),
  OrderStatus status = OrderStatus.received,
  WaitsForOpening? waitsForOpening,
}) => Order(
  id: 'o1',
  number: 1024,
  status: status,
  createdAt: DateTime(2026, 12, 22, 21),
  place: place,
  time: time,
  lines: [ItemLine(itemId: 'i1', name: 'بيتزا', qty: 1, unitPrice: 100)],
  promoCode: null,
  total: 403,
  deliveryFee: time == null ? null : 20,
  points: points,
  payment: payment,
  cancelledBy: null,
  waitsForOpening: waitsForOpening,
);

void main() {
  final nbsp = String.fromCharCode(0xA0);
  final l10n = lookupAppLocalizations(const Locale('ar'));

  setUpAll(() => initializeDateFormatting('ar'));

  group('placedTitleOf', () {
    test('should say registered when the order is as soon as possible', () {
      final title = placedTitleOf(l10n, _order(place: _delivered, time: _asap));

      expect(title, 'تم تسجيل طلبك');
    });

    test('should say booked when the delivery has a set time', () {
      final order = _order(place: _delivered, time: _tomorrowSlot);

      expect(placedTitleOf(l10n, order), 'تم حجز طلبك');
    });

    test('should say booked when the pickup has a set time', () {
      final order = _order(place: const PickedUp(), time: _tomorrowSlot);

      expect(placedTitleOf(l10n, order), 'تم حجز طلبك');
    });

    test('should say registered when the time is told by phone', () {
      final title = placedTitleOf(l10n, _order(place: _delivered, time: null));

      expect(title, 'تم تسجيل طلبك');
    });
  });

  group('placedLineOf', () {
    test('should give the expected time when the delivery is asap', () {
      final order = _order(place: _delivered, time: _asap);

      final line = placedLineOf(l10n, order, _now);

      expect(line, 'جار التحضير والوصول المتوقع 9:40$nbspم');
    });

    test('should give the ready time when the pickup is asap', () {
      final order = _order(place: const PickedUp(), time: _pickupAsap);

      final line = placedLineOf(l10n, order, _now);

      expect(line, 'سيكون جاهزا حوالي 9:20$nbspم وسيصلك إشعار عند تجهيزه');
    });

    test('should give the day and the slot when the delivery is booked', () {
      final order = _order(place: _delivered, time: _tomorrowSlot);

      final line = placedLineOf(l10n, order, _now);

      expect(line, 'موعد الوصول غدا بين 10:00 و 10:30$nbspم');
    });

    test('should give the pickup slot when the pickup is booked', () {
      final order = _order(place: const PickedUp(), time: _tomorrowSlot);

      final line = placedLineOf(l10n, order, _now);

      expect(line, 'موعد الاستلام غدا بين 10:00 و 10:30$nbspم');
    });

    test('should say the restaurant calls when the time is told by phone', () {
      final order = _order(place: _delivered, time: null);

      final line = placedLineOf(l10n, order, _now);

      expect(line, 'يتواصل المطعم معك لتحديد رسوم التوصيل ووقت الوصول');
    });

    test('should say after which hour when it waits for the opening', () {
      final order = _order(
        place: _delivered,
        time: null,
        waitsForOpening: WaitsForOpening(opensAt: DateTime(2026, 12, 23, 11)),
      );

      final line = placedLineOf(l10n, order, _now);

      expect(
        line,
        'يتصل بك المطعم بعد الساعة 11:00$nbspص لتحديد رسوم التوصيل '
        'ووقت الوصول',
      );
    });

    test('should name no hour when it was sent while closed by hand', () {
      final order = _order(
        place: _delivered,
        time: null,
        waitsForOpening: const WaitsForOpening(opensAt: null),
      );

      final line = placedLineOf(l10n, order, _now);

      expect(line, 'يتصل بك المطعم بعد الفتح لتحديد رسوم التوصيل ووقت الوصول');
    });

    test('should keep the hour when the opening has passed', () {
      final order = _order(
        place: _delivered,
        time: null,
        waitsForOpening: WaitsForOpening(opensAt: DateTime(2026, 12, 23, 11)),
      );

      final line = placedLineOf(l10n, order, DateTime(2026, 12, 23, 12));

      expect(
        line,
        'يتصل بك المطعم بعد الساعة 11:00$nbspص لتحديد رسوم التوصيل '
        'ووقت الوصول',
      );
    });

    test('should give nothing when a pickup has no time', () {
      final order = _order(place: const PickedUp(), time: null);

      expect(placedLineOf(l10n, order, _now), isNull);
    });

    test('should say today when the slot is later today', () {
      final order = _order(
        place: _delivered,
        time: BookedFor(
          from: DateTime(2026, 12, 22, 22),
          to: DateTime(2026, 12, 22, 22, 30),
        ),
      );

      final line = placedLineOf(l10n, order, _now);

      expect(line, 'موعد الوصول اليوم بين 10:00 و 10:30$nbspم');
    });

    test('should say tonight when the slot is after midnight of tonight', () {
      final order = _order(
        place: _delivered,
        time: BookedFor(
          from: DateTime(2026, 12, 23, 1, 30),
          to: DateTime(2026, 12, 23, 2),
        ),
      );

      final line = placedLineOf(l10n, order, DateTime(2026, 12, 23, 1));

      expect(line, 'موعد الوصول الليلة بين 1:30 و 2:00$nbspص');
    });

    test('should give the date when the slot is two days ahead', () {
      final order = _order(
        place: _delivered,
        time: BookedFor(
          from: DateTime(2026, 12, 24, 22),
          to: DateTime(2026, 12, 24, 22, 30),
        ),
      );

      final line = placedLineOf(l10n, order, _now);

      expect(line, 'موعد الوصول الخميس 24$nbspديسمبر بين 10:00 و 10:30$nbspم');
    });

    test('should write both periods when the slot ends at midnight', () {
      final order = _order(
        place: _delivered,
        time: BookedFor(
          from: DateTime(2026, 12, 22, 23, 30),
          to: DateTime(2026, 12, 23),
        ),
      );

      final line = placedLineOf(l10n, order, _now);

      expect(line, 'موعد الوصول اليوم بين 11:30$nbspم و 12:00$nbspص');
    });
  });

  group('placedTimeRowOf', () {
    test('should give the expected arrival when the delivery is asap', () {
      final order = _order(place: _delivered, time: _asap);

      final row = placedTimeRowOf(l10n, order, _now);

      expect(row, (
        label: 'وقت الوصول المتوقع',
        day: null,
        value: '9:40$nbspم',
      ));
    });

    test('should give the expected pickup when the pickup is asap', () {
      final order = _order(place: const PickedUp(), time: _pickupAsap);

      final row = placedTimeRowOf(l10n, order, _now);

      expect(row, (
        label: 'وقت الاستلام المتوقع',
        day: null,
        value: '9:20$nbspم',
      ));
    });

    test('should give the day and the range when the delivery is booked', () {
      final order = _order(place: _delivered, time: _tomorrowSlot);

      final row = placedTimeRowOf(l10n, order, _now);

      expect(row, (
        label: 'موعد الوصول',
        day: 'غدا',
        value: '10:00 \u2013 10:30$nbspم',
      ));
    });

    test('should give the pickup slot when the pickup is booked', () {
      final order = _order(place: const PickedUp(), time: _tomorrowSlot);

      final row = placedTimeRowOf(l10n, order, _now);

      expect(row, (
        label: 'موعد الاستلام',
        day: 'غدا',
        value: '10:00 \u2013 10:30$nbspم',
      ));
    });

    test('should give no row when the time is told by phone', () {
      final order = _order(place: _delivered, time: null);

      expect(placedTimeRowOf(l10n, order, _now), isNull);
    });
  });

  group('placedFeeOf', () {
    test('should say the restaurant sets it when told by phone', () {
      final order = _order(place: _delivered, time: null);

      expect(placedFeeOf(l10n, order), 'يحددها المطعم عند التواصل');
    });

    test('should give no fee row when the delivery has a time', () {
      final order = _order(place: _delivered, time: _asap);

      expect(placedFeeOf(l10n, order), isNull);
    });

    test('should give no fee row when the order is a pickup', () {
      final order = _order(place: const PickedUp(), time: _pickupAsap);

      expect(placedFeeOf(l10n, order), isNull);
    });
  });

  group('placedPaymentOf', () {
    test('should say cash when a delivery is paid in cash', () {
      final order = _order(place: _delivered, time: _asap);

      expect(placedPaymentOf(l10n, order), 'الدفع نقدا');
    });

    test('should say cash at the branch when a pickup is paid in cash', () {
      final order = _order(place: const PickedUp(), time: _pickupAsap);

      expect(placedPaymentOf(l10n, order), 'نقدا في الفرع');
    });

    test('should name Vodafone Cash when the order is a Vodafone transfer', () {
      final order = _order(place: _delivered, time: _asap, payment: _vodafone);

      expect(placedPaymentOf(l10n, order), 'Vodafone Cash');
    });

    test('should name InstaPay when the order is an InstaPay transfer', () {
      final order = _order(
        place: _delivered,
        time: _asap,
        payment: TransferPayment(
          method: PaymentMethod.instapay,
          account: const InstapayAccount(
            address: 'hika@instapay',
            name: 'هيكا',
          ),
          holdUntil: DateTime(2026, 12, 22, 21, 30),
          reviewMinutes: 10,
          isHoldExtended: false,
          uploadFile: null,
          isReceiptSent: false,
        ),
      );

      expect(placedPaymentOf(l10n, order), 'InstaPay');
    });
  });

  group('placedPointsOf', () {
    test('should say after the delivery when a delivery earns points', () {
      final order = _order(place: _delivered, time: _asap);

      final line = placedPointsOf(l10n, order);

      expect(line, 'ستكسب 260 نقطة بقيمة 13$nbspج.م بعد التوصيل');
    });

    test('should say after the pickup when a pickup earns points', () {
      final order = _order(place: const PickedUp(), time: _pickupAsap);

      final line = placedPointsOf(l10n, order);

      expect(line, 'ستكسب 260 نقطة بقيمة 13$nbspج.م بعد الاستلام');
    });

    test('should give no line when the order earns no points', () {
      final order = _order(place: _delivered, time: _asap, points: null);

      expect(placedPointsOf(l10n, order), isNull);
    });
  });

  group('transfer', () {
    Order transfer({
      required OrderPlace place,
      required OrderTime time,
      int reviewMinutes = 10,
    }) => _order(
      place: place,
      time: time,
      payment: TransferPayment(
        method: PaymentMethod.vodafoneCash,
        account: const VodafoneCashAccount(number: '01012345678', name: 'هيكا'),
        holdUntil: DateTime(2026, 12, 22, 21, 30),
        reviewMinutes: reviewMinutes,
        isHoldExtended: false,
        uploadFile: 'r1.jpg',
        isReceiptSent: true,
      ),
    );

    for (final (name, place, time) in [
      ('a delivery is asap', _delivered, _asap),
      ('a delivery is booked', _delivered, _tomorrowSlot),
      ('a pickup is asap', const PickedUp(), _pickupAsap),
      ('a pickup is booked', const PickedUp(), _tomorrowSlot),
    ]) {
      test('should say the receipt came when $name', () {
        final order = transfer(place: place, time: time);

        expect(placedTitleOf(l10n, order), 'تم استلام الإيصال');
      });

      test('should give the minutes of the review when $name', () {
        final order = transfer(place: place, time: time);

        final line = placedLineOf(l10n, order, _now);

        expect(line, 'نراجع الدفع خلال 10 دقائق عادة وسيصلك إشعار عند التأكيد');
      });
    }

    for (final (minutes, text) in [
      (1, 'دقيقة'),
      (2, 'دقيقتين'),
      (15, '15 دقيقة'),
    ]) {
      test('should say $text when the review takes $minutes minutes', () {
        final order = transfer(
          place: _delivered,
          time: _asap,
          reviewMinutes: minutes,
        );

        final line = placedLineOf(l10n, order, _now);

        expect(line, 'نراجع الدفع خلال $text عادة وسيصلك إشعار عند التأكيد');
      });
    }

    test('should give after the payment when a delivery is asap', () {
      final order = transfer(place: _delivered, time: _asap);

      final row = placedTimeRowOf(l10n, order, _now);

      expect(row, (
        label: 'وقت الوصول المتوقع',
        day: null,
        value: 'بعد تأكيد الدفع',
      ));
    });

    test('should give after the payment when a pickup is asap', () {
      final order = transfer(place: const PickedUp(), time: _pickupAsap);

      final row = placedTimeRowOf(l10n, order, _now);

      expect(row, (
        label: 'وقت الاستلام المتوقع',
        day: null,
        value: 'بعد تأكيد الدفع',
      ));
    });

    test('should give the booked slot when a delivery is booked', () {
      final order = transfer(place: _delivered, time: _tomorrowSlot);

      final row = placedTimeRowOf(l10n, order, _now);

      expect(row, (
        label: 'موعد الوصول',
        day: 'غدا',
        value: '10:00 \u2013 10:30$nbspم',
      ));
    });

    test('should give the booked slot when a pickup is booked', () {
      final order = transfer(place: const PickedUp(), time: _tomorrowSlot);

      final row = placedTimeRowOf(l10n, order, _now);

      expect(row, (
        label: 'موعد الاستلام',
        day: 'غدا',
        value: '10:00 \u2013 10:30$nbspم',
      ));
    });
  });

  group('placedReviewOf', () {
    test('should say under review when the order is a transfer', () {
      final order = _order(place: _delivered, time: _asap, payment: _vodafone);

      expect(placedReviewOf(l10n, order), 'قيد المراجعة');
    });

    test('should give nothing when the order is paid in cash', () {
      final order = _order(place: _delivered, time: _asap);

      expect(placedReviewOf(l10n, order), isNull);
    });
  });

  group('pushPromptKindOf', () {
    for (final (name, place) in [
      ('delivery', _delivered),
      ('pickup', const PickedUp()),
    ]) {
      test('should be of the payment when the transfer of a $name is under '
          'review', () {
        final order = _order(
          place: place,
          time: _asap,
          payment: _vodafone,
          status: OrderStatus.underReview,
        );

        expect(pushPromptKindOf(order), PushPromptKind.transfer);
      });
    }

    for (final status in [
      OrderStatus.received,
      OrderStatus.preparing,
      OrderStatus.onTheWay,
      OrderStatus.ready,
    ]) {
      for (final (name, place, kind) in [
        ('delivery', _delivered, PushPromptKind.delivery),
        ('pickup', const PickedUp(), PushPromptKind.pickup),
      ]) {
        test('should be of the $name when it is ${status.name}', () {
          final order = _order(place: place, time: _asap, status: status);

          expect(pushPromptKindOf(order), kind);
        });
      }
    }

    test('should be of the delivery when its transfer was confirmed', () {
      final order = _order(place: _delivered, time: _asap, payment: _vodafone);

      expect(pushPromptKindOf(order), PushPromptKind.delivery);
    });

    test('should be of the delivery when the time is told by phone', () {
      final order = _order(place: _delivered, time: null);

      expect(pushPromptKindOf(order), PushPromptKind.delivery);
    });

    for (final status in [
      OrderStatus.awaitingReceipt,
      OrderStatus.receiptRejected,
      OrderStatus.delivered,
      OrderStatus.cancelled,
    ]) {
      test('should be null when the order is ${status.name}', () {
        final order = _order(
          place: _delivered,
          time: _asap,
          payment: _vodafone,
          status: status,
        );

        expect(pushPromptKindOf(order), isNull);
      });
    }
  });
}
