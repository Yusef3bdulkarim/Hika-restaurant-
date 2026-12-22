import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_options.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';

void main() {
  final date = DateTime(2026, 12, 22);

  TimeSlot slot({
    DateTime? start,
    int from = 21 * 60,
    int to = 21 * 60 + 30,
    bool transfer = true,
  }) => TimeSlot(
    start: start ?? DateTime.utc(2026, 12, 22, 19),
    from: from,
    to: to,
    transfer: transfer,
  );

  SlotDay day({
    SlotDayKind day = SlotDayKind.today,
    DateTime? date,
    List<TimeSlot>? slots,
  }) => SlotDay(
    day: day,
    date: date ?? DateTime(2026, 12, 22),
    slots: slots ?? [slot()],
  );

  CheckoutOptions options({
    PlaceState place = PlaceState.ok,
    AsapState asap = const AsapOk(minutes: 45, transfer: true),
    List<SlotDay>? days,
    List<PaymentMethod> transfers = const [PaymentMethod.vodafoneCash],
  }) => CheckoutOptions(
    place: place,
    asap: asap,
    days: days ?? [day()],
    transfers: transfers,
  );

  group('AsapOk', () {
    test('should be equal when minutes and transfer are the same', () {
      // Arrange
      const a = AsapOk(minutes: 45, transfer: true);
      const b = AsapOk(minutes: 45, transfer: true);

      // Assert
      expect(a, b);
    });

    test('should not be equal when transfer differs', () {
      // Arrange
      const a = AsapOk(minutes: 45, transfer: true);
      const b = AsapOk(minutes: 45, transfer: false);

      // Assert
      expect(a, isNot(b));
    });

    test('should not be equal when minutes differ', () {
      // Arrange
      const a = AsapOk(minutes: 45, transfer: true);
      const b = AsapOk(minutes: null, transfer: true);

      // Assert
      expect(a, isNot(b));
    });
  });

  group('AsapEnded', () {
    test('should be equal to another AsapEnded', () {
      // Assert
      expect(const AsapEnded(), const AsapEnded());
    });

    test('should not be equal to another asap state', () {
      // Assert
      expect(const AsapEnded(), isNot(const AsapClosed(opensAt: null)));
    });
  });

  group('AsapClosed', () {
    test('should be equal when opensAt is the same', () {
      // Assert
      expect(const AsapClosed(opensAt: 600), const AsapClosed(opensAt: 600));
    });

    test('should not be equal when opensAt differs', () {
      // Assert
      expect(
        const AsapClosed(opensAt: 600),
        isNot(const AsapClosed(opensAt: null)),
      );
    });
  });

  group('TimeSlot', () {
    test('should be equal when all props are the same', () {
      // Assert
      expect(slot(), slot());
    });

    test('should not be equal when start differs', () {
      // Assert
      expect(slot(), isNot(slot(start: DateTime.utc(2026, 12, 22, 19, 30))));
    });

    test('should not be equal when from differs', () {
      // Assert
      expect(slot(), isNot(slot(from: 21 * 60 + 30)));
    });

    test('should not be equal when to differs', () {
      // Assert
      expect(slot(), isNot(slot(to: 0)));
    });

    test('should not be equal when transfer differs', () {
      // Assert
      expect(slot(), isNot(slot(transfer: false)));
    });
  });

  group('SlotDay', () {
    test('should be equal when all props are the same', () {
      // Assert
      expect(day(), day());
    });

    test('should not be equal when day differs', () {
      // Assert
      expect(day(), isNot(day(day: SlotDayKind.tomorrow)));
    });

    test('should not be equal when date differs', () {
      // Assert
      expect(day(), isNot(day(date: date.add(const Duration(days: 1)))));
    });

    test('should not be equal when slots differ', () {
      // Assert
      expect(day(), isNot(day(slots: [])));
    });

    test('should throw UnsupportedError when slots are changed', () {
      // Arrange
      final value = day();

      // Act & Assert
      expect(() => value.slots.add(slot()), throwsUnsupportedError);
    });

    test('should not see a later change of the passed slots list', () {
      // Arrange
      final passed = [slot()];
      final value = SlotDay(day: SlotDayKind.today, date: date, slots: passed);

      // Act
      passed.add(slot(from: 22 * 60));

      // Assert
      expect(value.slots, hasLength(1));
    });
  });

  group('dayPartOf', () {
    test('should be noon when the slot starts at 11:30 ص', () {
      // Assert
      expect(dayPartOf(slot(from: 690)), DayPart.noon);
    });

    test('should be noon when the slot starts at 12:00', () {
      // Assert
      expect(dayPartOf(slot(from: 720)), DayPart.noon);
    });

    test('should be noon when the slot starts at 4:30 م', () {
      // Assert
      expect(dayPartOf(slot(from: 990)), DayPart.noon);
    });

    test('should be evening when the slot starts at 5:00 م', () {
      // Assert
      expect(dayPartOf(slot(from: 1020)), DayPart.evening);
    });

    test('should be evening when the slot starts at 11:30 م', () {
      // Assert
      expect(dayPartOf(slot(from: 1410)), DayPart.evening);
    });

    test('should be afterMidnight when the slot starts at 12:00 ص', () {
      // Assert
      expect(dayPartOf(slot(from: 0)), DayPart.afterMidnight);
    });

    test('should be afterMidnight when the slot starts at 2:30 ص', () {
      // Assert
      expect(dayPartOf(slot(from: 150)), DayPart.afterMidnight);
    });
  });

  group('CheckoutOptions', () {
    test('should be equal when all props are the same', () {
      // Assert
      expect(options(), options());
    });

    test('should not be equal when place differs', () {
      // Assert
      expect(options(), isNot(options(place: PlaceState.byPhone)));
    });

    test('should not be equal when asap differs', () {
      // Assert
      expect(options(), isNot(options(asap: const AsapEnded())));
    });

    test('should not be equal when days differ', () {
      // Assert
      expect(options(), isNot(options(days: [])));
    });

    test('should not be equal when transfers differ', () {
      // Assert
      expect(options(), isNot(options(transfers: const [])));
    });

    test('should throw UnsupportedError when days are changed', () {
      // Arrange
      final value = options();

      // Act & Assert
      expect(() => value.days.add(day()), throwsUnsupportedError);
    });

    test('should throw UnsupportedError when transfers are changed', () {
      // Arrange
      final value = options();

      // Act & Assert
      expect(
        () => value.transfers.add(PaymentMethod.instapay),
        throwsUnsupportedError,
      );
    });

    test('should not see a later change of the passed days list', () {
      // Arrange
      final passed = [day()];
      final value = options(days: passed);

      // Act
      passed.add(day(day: SlotDayKind.tomorrow));

      // Assert
      expect(value.days, hasLength(1));
    });

    test('should not see a later change of the passed transfers list', () {
      // Arrange
      final passed = [PaymentMethod.vodafoneCash];
      final value = options(transfers: passed);

      // Act
      passed.add(PaymentMethod.instapay);

      // Assert
      expect(value.transfers, hasLength(1));
    });
  });
}
