import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/offers/domain/utils/days_left.dart';

void main() {
  group('lastDayOf', () {
    test('should return the same date when the end is during the day', () {
      expect(lastDayOf(DateTime(2026, 12, 20, 18)), DateTime.utc(2026, 12, 20));
    });

    test('should return the day before when the end is exactly 00:00', () {
      expect(lastDayOf(DateTime(2026, 12, 20)), DateTime.utc(2026, 12, 19));
    });

    test('should return the last day of the month before when the end is '
        '00:00 on the 1st', () {
      expect(lastDayOf(DateTime(2027)), DateTime.utc(2026, 12, 31));
    });
  });

  group('daysLeft', () {
    test('should return 0 when the end is later today', () {
      expect(
        daysLeft(
          endsAt: DateTime(2026, 12, 15, 23, 59),
          now: DateTime(2026, 12, 15, 0, 1),
        ),
        0,
      );
    });

    test('should return 0 when the end is 00:00 tonight', () {
      expect(
        daysLeft(
          endsAt: DateTime(2026, 12, 16),
          now: DateTime(2026, 12, 15, 12),
        ),
        0,
      );
    });

    test('should return 1 when the end is tomorrow in less than 24 hours', () {
      expect(
        daysLeft(
          endsAt: DateTime(2026, 12, 16, 1),
          now: DateTime(2026, 12, 15, 23),
        ),
        1,
      );
    });

    test('should count across the month when the end is next month', () {
      expect(
        daysLeft(
          endsAt: DateTime(2027, 1, 2, 12),
          now: DateTime(2026, 12, 30, 12),
        ),
        3,
      );
    });

    // Egypt moves the clock at 00:00 on 2026-04-24 (23 h day) and on
    // 2026-10-30 (25 h day). The real clock change is only there when the
    // machine runs on Egypt time; the answer is the same everywhere.
    test('should count every date when the clock moves forward', () {
      expect(
        daysLeft(
          endsAt: DateTime(2026, 4, 26, 12),
          now: DateTime(2026, 4, 23, 12),
        ),
        3,
      );
    });

    test('should return 0 when the end is the 00:00 skipped by the clock '
        'change', () {
      expect(
        daysLeft(
          endsAt: DateTime(
            2026,
            4,
            23,
            23,
            59,
            59,
          ).add(const Duration(seconds: 1)),
          now: DateTime(2026, 4, 23, 12),
        ),
        0,
      );
    });

    test('should count every date when the clock moves back', () {
      expect(
        daysLeft(
          endsAt: DateTime(2026, 10, 30, 23, 30),
          now: DateTime(2026, 10, 29, 0, 30),
        ),
        1,
      );
    });
  });
}
