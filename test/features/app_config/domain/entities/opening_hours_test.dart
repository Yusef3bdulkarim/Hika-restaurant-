import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/app_config/domain/entities/opening_hours.dart';

DateTime _at(int hour, int minute, [int second = 0]) =>
    DateTime(2026, 12, 12, hour, minute, second);

void main() {
  group('OpeningHours.statusAt', () {
    group('across midnight 11:00 to 03:00', () {
      const hours = OpeningHours(opens: 11 * 60, closes: 3 * 60);

      test('should be closed until 11:00 when the time is 10:59', () {
        expect(hours.statusAt(_at(10, 59)), const ClosedNow(opensAt: 660));
      });

      test('should be open when the time is exactly 11:00', () {
        expect(hours.statusAt(_at(11, 0)), const OpenNow());
      });

      test('should be open when the time is 23:59', () {
        expect(hours.statusAt(_at(23, 59)), const OpenNow());
      });

      test('should be open when the time is midnight', () {
        expect(hours.statusAt(_at(0, 0)), const OpenNow());
      });

      test('should be open when the time is 02:59:59', () {
        expect(hours.statusAt(_at(2, 59, 59)), const OpenNow());
      });

      test('should be closed when the time is exactly 03:00', () {
        expect(hours.statusAt(_at(3, 0)), const ClosedNow(opensAt: 660));
      });
    });

    group('same day 09:00 to 17:00', () {
      const hours = OpeningHours(opens: 9 * 60, closes: 17 * 60);

      test('should be closed until 09:00 when the time is 08:59', () {
        expect(hours.statusAt(_at(8, 59)), const ClosedNow(opensAt: 540));
      });

      test('should be open when the time is exactly 09:00', () {
        expect(hours.statusAt(_at(9, 0)), const OpenNow());
      });

      test('should be open when the time is 16:59', () {
        expect(hours.statusAt(_at(16, 59)), const OpenNow());
      });

      test('should be closed when the time is exactly 17:00', () {
        expect(hours.statusAt(_at(17, 0)), const ClosedNow(opensAt: 540));
      });

      test('should be closed when the time is after midnight', () {
        expect(hours.statusAt(_at(1, 0)), const ClosedNow(opensAt: 540));
      });
    });
  });

  group('OpeningHours equality', () {
    test('should be equal when opens and closes match', () {
      expect(
        const OpeningHours(opens: 660, closes: 180),
        const OpeningHours(opens: 660, closes: 180),
      );
    });

    test('should differ when closes differs', () {
      expect(
        const OpeningHours(opens: 660, closes: 180),
        isNot(const OpeningHours(opens: 660, closes: 120)),
      );
    });

    test('should differ when lastOrder differs', () {
      expect(
        const OpeningHours(opens: 660, closes: 180, lastOrder: 150),
        isNot(const OpeningHours(opens: 660, closes: 180)),
      );
    });
  });
}
