import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/utils/cairo_time.dart';

// The cases of functions/test/unit/core/cairo-time.test.ts, with the same instants:
// 2026-04-24 00:00 (+2) jumps to 01:00 (+3), so 00:00-00:59 never shows.
// 2026-10-29 24:00 (+3) goes back to 23:00 (+2), so 23:00-23:59 shows twice.

CairoClock _clockAt(String instant) => cairoClock(DateTime.parse(instant));

DateTime _date(int year, int month, int day) => DateTime.utc(year, month, day);

void main() {
  group('cairoClock', () {
    test('should add two hours when it is winter', () {
      expect(_clockAt('2026-01-15T10:00:00Z'), (
        date: _date(2026, 1, 15),
        minute: 720,
      ));
    });

    test('should add three hours when it is summer', () {
      expect(_clockAt('2026-07-15T10:00:00Z'), (
        date: _date(2026, 7, 15),
        minute: 780,
      ));
    });

    test('should return minute 1439 when it is 23:59', () {
      expect(_clockAt('2026-01-15T21:59:00Z'), (
        date: _date(2026, 1, 15),
        minute: 1439,
      ));
    });

    test('should return minute 0 of the next date when it is 00:00', () {
      expect(_clockAt('2026-01-15T22:00:00Z'), (
        date: _date(2026, 1, 16),
        minute: 0,
      ));
    });

    test('should ignore the seconds when the minute is nearly over', () {
      expect(_clockAt('2026-01-15T21:59:59.999Z'), (
        date: _date(2026, 1, 15),
        minute: 1439,
      ));
    });

    test('should return the first of the next month when the month ends', () {
      expect(_clockAt('2026-01-31T22:30:00Z'), (
        date: _date(2026, 2, 1),
        minute: 30,
      ));
    });

    test('should return the first of the next year when the year ends', () {
      expect(_clockAt('2026-12-31T22:00:00Z'), (
        date: _date(2027, 1, 1),
        minute: 0,
      ));
    });

    test('should jump from 23:59 to 01:00 when it is the last Friday of April '
        '2026', () {
      expect(
        [_clockAt('2026-04-23T21:59:00Z'), _clockAt('2026-04-23T22:00:00Z')],
        [
          (date: _date(2026, 4, 23), minute: 1439),
          (date: _date(2026, 4, 24), minute: 60),
        ],
      );
    });

    test('should jump from 23:59 to 01:00 when the last Friday of April is the '
        '30th', () {
      expect(
        [_clockAt('2027-04-29T21:59:00Z'), _clockAt('2027-04-29T22:00:00Z')],
        [
          (date: _date(2027, 4, 29), minute: 1439),
          (date: _date(2027, 4, 30), minute: 60),
        ],
      );
    });

    test('should show 23:30 twice when it is the last Thursday of October', () {
      expect(
        [_clockAt('2026-10-29T20:30:00Z'), _clockAt('2026-10-29T21:30:00Z')],
        [
          (date: _date(2026, 10, 29), minute: 1410),
          (date: _date(2026, 10, 29), minute: 1410),
        ],
      );
    });

    test('should go back from 23:59 to 23:00 when the last Thursday of October '
        'is the 31st', () {
      expect(
        [_clockAt('2030-10-31T20:59:00Z'), _clockAt('2030-10-31T21:00:00Z')],
        [
          (date: _date(2030, 10, 31), minute: 1439),
          (date: _date(2030, 10, 31), minute: 1380),
        ],
      );
    });

    test('should give the same clock when the instant is a local DateTime', () {
      final instant = DateTime.utc(2026, 7, 15, 22, 30);

      expect(cairoClock(instant.toLocal()), cairoClock(instant));
    });
  });

  group('cairoInstant', () {
    test('should take two hours off when it is winter', () {
      expect(
        cairoInstant(_date(2026, 1, 15), 720),
        DateTime.utc(2026, 1, 15, 10),
      );
    });

    test('should take three hours off when it is summer', () {
      expect(
        cairoInstant(_date(2026, 7, 15), 780),
        DateTime.utc(2026, 7, 15, 10),
      );
    });

    test(
      'should return the last minute of the day when the minute is 1439',
      () {
        expect(
          cairoInstant(_date(2026, 1, 15), 1439),
          DateTime.utc(2026, 1, 15, 21, 59),
        );
      },
    );

    test('should return the start of the day when the minute is 0', () {
      expect(
        cairoInstant(_date(2026, 1, 16), 0),
        DateTime.utc(2026, 1, 15, 22),
      );
    });

    test('should fall on 00:00 of the next date when the minute is 1440', () {
      expect(
        cairoInstant(_date(2026, 1, 15), 1440),
        cairoInstant(_date(2026, 1, 16), 0),
      );
    });

    test('should fall on 3:00 of the next date when the minute is 1620', () {
      expect(
        cairoInstant(_date(2026, 1, 15), 1620),
        DateTime.utc(2026, 1, 16, 1),
      );
    });

    test('should fall on the next month when the minute passes the end of the '
        'month', () {
      expect(
        cairoInstant(_date(2026, 1, 31), 1470),
        DateTime.utc(2026, 1, 31, 22, 30),
      );
    });

    test('should fall on the next year when the minute passes the end of the '
        'year', () {
      expect(
        cairoInstant(_date(2026, 12, 31), 1440),
        DateTime.utc(2026, 12, 31, 22),
      );
    });

    test('should move 00:30 forward to 01:30 when the clock skips it', () {
      final instant = cairoInstant(_date(2026, 4, 24), 30);

      expect(instant, DateTime.utc(2026, 4, 23, 22, 30));
      expect(cairoClock(instant), (date: _date(2026, 4, 24), minute: 90));
    });

    test('should move a skipped time forward when it is reached from the day '
        'before', () {
      expect(
        cairoInstant(_date(2026, 4, 23), 1470),
        cairoInstant(_date(2026, 4, 24), 30),
      );
    });

    test('should return 01:00 when it is the first minute after the skip', () {
      expect(
        cairoInstant(_date(2026, 4, 24), 60),
        DateTime.utc(2026, 4, 23, 22),
      );
    });

    test('should return the first showing when the clock shows the time '
        'twice', () {
      expect(
        cairoInstant(_date(2026, 10, 29), 1410),
        DateTime.utc(2026, 10, 29, 20, 30),
      );
    });

    test('should return winter time when it is the midnight after the clock '
        'falls back', () {
      expect(
        cairoInstant(_date(2026, 10, 30), 0),
        DateTime.utc(2026, 10, 29, 22),
      );
    });

    test('should give back every minute when the clock does not skip it', () {
      final springNights = [_date(2026, 4, 24), _date(2027, 4, 30)];
      final autumnNights = [_date(2026, 10, 29), _date(2027, 10, 28)];
      final shown = [
        for (final date in springNights)
          for (var minute = 60; minute < 1440; minute++)
            (date: date, minute: minute),
        for (final date in autumnNights)
          for (var minute = 0; minute < 1440; minute++)
            (date: date, minute: minute),
      ];

      final roundTrip = [
        for (final (:date, :minute) in shown)
          cairoClock(cairoInstant(date, minute)),
      ];

      expect(roundTrip, shown);
    });

    test('should give the same instant when the date is a local DateTime', () {
      expect(
        cairoInstant(DateTime(2026, 7, 15), 780),
        cairoInstant(_date(2026, 7, 15), 780),
      );
    });

    test('should throw RangeError when the minute is negative', () {
      expect(() => cairoInstant(_date(2026, 1, 15), -1), throwsRangeError);
    });
  });

  group('addDays', () {
    test('should return the next date when one day is added', () {
      expect(addDays(_date(2026, 1, 15), 1), _date(2026, 1, 16));
    });

    test('should return the same date when no day is added', () {
      expect(addDays(_date(2026, 1, 15), 0), _date(2026, 1, 15));
    });

    test('should return the first of the next month when the month ends', () {
      expect(addDays(_date(2026, 1, 31), 1), _date(2026, 2, 1));
    });

    test('should return the first of the next year when the year ends', () {
      expect(addDays(_date(2026, 12, 31), 1), _date(2027, 1, 1));
    });

    test('should return the day before when the days are negative', () {
      expect(addDays(_date(2026, 3, 1), -1), _date(2026, 2, 28));
    });

    test('should return 29 February when it is a leap year', () {
      expect(addDays(_date(2028, 2, 28), 1), _date(2028, 2, 29));
    });

    test('should return the next date when the clock springs forward that '
        'night', () {
      expect(addDays(_date(2026, 4, 23), 1), _date(2026, 4, 24));
    });
  });
}
