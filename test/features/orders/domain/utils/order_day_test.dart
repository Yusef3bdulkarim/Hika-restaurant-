import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/orders/domain/utils/order_day.dart';

void main() {
  group('orderDayOf', () {
    group('at 9:00 م', () {
      final now = DateTime(2026, 12, 22, 21);

      test('should be today when the slot is tonight at 10:00 م', () {
        expect(
          orderDayOf(DateTime(2026, 12, 22, 22), now),
          const OrderDayToday(),
        );
      });

      test('should be today when the slot is at 1:00 ص after midnight', () {
        expect(
          orderDayOf(DateTime(2026, 12, 23, 1), now),
          const OrderDayToday(),
        );
      });

      test('should be tomorrow when the slot is tomorrow at 10:00 م', () {
        expect(
          orderDayOf(DateTime(2026, 12, 23, 22), now),
          const OrderDayTomorrow(),
        );
      });

      test(
        'should be tomorrow when the slot is at 1:00 ص after tomorrow night',
        () {
          expect(
            orderDayOf(DateTime(2026, 12, 24, 1), now),
            const OrderDayTomorrow(),
          );
        },
      );

      test('should be tomorrow when the slot starts at 6:00 ص tomorrow', () {
        expect(
          orderDayOf(DateTime(2026, 12, 23, 6), now),
          const OrderDayTomorrow(),
        );
      });

      test('should be the date when the slot is two days ahead', () {
        expect(
          orderDayOf(DateTime(2026, 12, 24, 22), now),
          OrderDayDate(DateTime(2026, 12, 24)),
        );
      });

      test('should be the date when the slot was yesterday', () {
        expect(
          orderDayOf(DateTime(2026, 12, 21, 22), now),
          OrderDayDate(DateTime(2026, 12, 21)),
        );
      });

      test('should be the date of the evening before when a slot after '
          'midnight is two days ahead', () {
        expect(
          orderDayOf(DateTime(2026, 12, 25, 1), now),
          OrderDayDate(DateTime(2026, 12, 24)),
        );
      });
    });

    group('at 1:00 ص', () {
      final now = DateTime(2026, 12, 23, 1);

      test('should be tonight when the slot is at 1:30 ص', () {
        expect(
          orderDayOf(DateTime(2026, 12, 23, 1, 30), now),
          const OrderDayTonight(),
        );
      });

      test('should be today when the slot is at 12:00 م', () {
        expect(
          orderDayOf(DateTime(2026, 12, 23, 12), now),
          const OrderDayToday(),
        );
      });

      test('should be the date when the slot was two nights ago', () {
        expect(
          orderDayOf(DateTime(2026, 12, 21, 22), now),
          OrderDayDate(DateTime(2026, 12, 21)),
        );
      });
    });

    test(
      'should be the date when the slot was last night and now is 6:00 ص',
      () {
        expect(
          orderDayOf(DateTime(2026, 12, 23, 1, 30), DateTime(2026, 12, 23, 6)),
          OrderDayDate(DateTime(2026, 12, 22)),
        );
      },
    );

    group('at the end of a month', () {
      final now = DateTime(2026, 1, 31, 21);

      test('should be tomorrow when the slot is on the 1st at 10:00 م', () {
        expect(
          orderDayOf(DateTime(2026, 2, 1, 22), now),
          const OrderDayTomorrow(),
        );
      });

      test('should be today when the slot is on the 1st at 1:00 ص', () {
        expect(orderDayOf(DateTime(2026, 2, 1, 1), now), const OrderDayToday());
      });

      test('should be tonight when now is on the 1st at 1:00 ص', () {
        expect(
          orderDayOf(DateTime(2026, 2, 1, 1, 30), DateTime(2026, 2, 1, 1)),
          const OrderDayTonight(),
        );
      });
    });

    group('at the end of a year', () {
      final now = DateTime(2026, 12, 31, 21);

      test('should be tomorrow when the slot is on 1 January at 10:00 م', () {
        expect(
          orderDayOf(DateTime(2027, 1, 1, 22), now),
          const OrderDayTomorrow(),
        );
      });

      test('should be today when the slot is on 1 January at 1:00 ص', () {
        expect(orderDayOf(DateTime(2027, 1, 1, 1), now), const OrderDayToday());
      });

      test('should be the date of 31 December when the slot is at 1:00 ص '
          'on 1 January seen two days later', () {
        expect(
          orderDayOf(DateTime(2027, 1, 1, 1), DateTime(2027, 1, 2, 21)),
          OrderDayDate(DateTime(2026, 12, 31)),
        );
      });
    });
  });

  group('OrderDay', () {
    test('should be equal when the date is the same', () {
      expect(
        OrderDayDate(DateTime(2026, 12, 24)),
        OrderDayDate(DateTime(2026, 12, 24)),
      );
    });

    test('should differ when the date differs', () {
      expect(
        OrderDayDate(DateTime(2026, 12, 24)),
        isNot(OrderDayDate(DateTime(2026, 12, 25))),
      );
    });
  });
}
