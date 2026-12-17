import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/domain/entities/opening_hours.dart';
import 'package:hika_app/features/app_config/domain/utils/service_status.dart';

const _opens = 11 * 60;
const _closes = 3 * 60;

AppConfig _config({
  OpeningHours? hours,
  bool closedNow = false,
  bool kitchenBusy = false,
}) => AppConfig(
  minSupportedVersion: '1.0.0',
  latestVersion: '1.0.0',
  isUnderMaintenance: false,
  openingHours: hours,
  closedNow: closedNow,
  kitchenBusy: kitchenBusy,
);

DateTime _at(int hour, int minute, [int second = 0]) =>
    DateTime(2026, 12, 17, hour, minute, second);

void main() {
  group('serviceStatusAt', () {
    group('last order after midnight, 11:00 to 03:00 with 02:30', () {
      const lastOrder = 2 * 60 + 30;
      final config = _config(
        hours: const OpeningHours(
          opens: _opens,
          closes: _closes,
          lastOrder: lastOrder,
        ),
      );

      for (final (name, now, expected) in [
        ('closed', _at(10, 59), const ServiceClosed(opensAt: _opens)),
        ('open', _at(11, 0), const ServiceOpen()),
        ('open', _at(23, 59), const ServiceOpen()),
        ('open', _at(0, 0), const ServiceOpen()),
        ('open', _at(1, 29, 59), const ServiceOpen()),
        ('last call', _at(1, 30), const ServiceLastCall(lastOrder: lastOrder)),
        (
          'last call',
          _at(2, 29, 59),
          const ServiceLastCall(lastOrder: lastOrder),
        ),
        ('closed', _at(2, 30), const ServiceClosed(opensAt: _opens)),
        ('closed', _at(2, 59), const ServiceClosed(opensAt: _opens)),
        ('closed', _at(3, 0), const ServiceClosed(opensAt: _opens)),
      ]) {
        test('should be $name when the time is '
            '${now.toIso8601String().substring(11, 19)}', () {
          expect(serviceStatusAt(config, now), expected);
        });
      }
    });

    group('last call across midnight, last order 00:30', () {
      final config = _config(
        hours: const OpeningHours(
          opens: _opens,
          closes: _closes,
          lastOrder: 30,
        ),
      );

      test('should be open when the time is 23:29', () {
        expect(serviceStatusAt(config, _at(23, 29)), const ServiceOpen());
      });

      test('should be last call when the time is 23:30', () {
        expect(
          serviceStatusAt(config, _at(23, 30)),
          const ServiceLastCall(lastOrder: 30),
        );
      });

      test('should be last call when the time is 00:29', () {
        expect(
          serviceStatusAt(config, _at(0, 29)),
          const ServiceLastCall(lastOrder: 30),
        );
      });

      test('should be closed when the time is 00:30', () {
        expect(
          serviceStatusAt(config, _at(0, 30)),
          const ServiceClosed(opensAt: _opens),
        );
      });
    });

    group('same day hours, 09:00 to 17:00 with 16:00', () {
      final config = _config(
        hours: const OpeningHours(
          opens: 9 * 60,
          closes: 17 * 60,
          lastOrder: 16 * 60,
        ),
      );

      test('should be open when the time is 14:59', () {
        expect(serviceStatusAt(config, _at(14, 59)), const ServiceOpen());
      });

      test('should be last call when the time is 15:00', () {
        expect(
          serviceStatusAt(config, _at(15, 0)),
          const ServiceLastCall(lastOrder: 16 * 60),
        );
      });

      test('should be closed when the time is 16:00', () {
        expect(
          serviceStatusAt(config, _at(16, 0)),
          const ServiceClosed(opensAt: 9 * 60),
        );
      });
    });

    group('last order less than an hour after the opening', () {
      final config = _config(
        hours: const OpeningHours(
          opens: _opens,
          closes: _closes,
          lastOrder: _opens + 30,
        ),
      );

      test('should be closed when it is one minute before the opening', () {
        expect(
          serviceStatusAt(config, _at(10, 59)),
          const ServiceClosed(opensAt: _opens),
        );
      });

      test('should be last call when it has just opened', () {
        expect(
          serviceStatusAt(config, _at(11, 0)),
          const ServiceLastCall(lastOrder: _opens + 30),
        );
      });
    });

    group('no last order', () {
      final config = _config(
        hours: const OpeningHours(opens: _opens, closes: _closes),
      );

      test('should stay open when it is the last minute before closing', () {
        expect(serviceStatusAt(config, _at(2, 59)), const ServiceOpen());
      });

      test('should be closed when the closing time comes', () {
        expect(
          serviceStatusAt(config, _at(3, 0)),
          const ServiceClosed(opensAt: _opens),
        );
      });
    });

    group('no hours', () {
      test('should be open when no switch is on', () {
        expect(serviceStatusAt(_config(), _at(5, 0)), const ServiceOpen());
      });

      test('should be busy when the kitchen is busy', () {
        expect(
          serviceStatusAt(_config(kitchenBusy: true), _at(5, 0)),
          const ServiceBusy(),
        );
      });

      test('should be closed with no opening time when closed by hand', () {
        expect(
          serviceStatusAt(_config(closedNow: true), _at(5, 0)),
          const ServiceClosed(),
        );
      });
    });

    group('order of the statuses', () {
      const hours = OpeningHours(
        opens: _opens,
        closes: _closes,
        lastOrder: 2 * 60 + 30,
      );

      test('should have no opening time when closed by hand outside the '
          'hours', () {
        expect(
          serviceStatusAt(_config(hours: hours, closedNow: true), _at(5, 0)),
          const ServiceClosed(),
        );
      });

      test('should be closed when closed by hand in the last call of a busy '
          'kitchen', () {
        expect(
          serviceStatusAt(
            _config(hours: hours, closedNow: true, kitchenBusy: true),
            _at(2, 0),
          ),
          const ServiceClosed(),
        );
      });

      test('should be closed when the kitchen is busy after the last '
          'order', () {
        expect(
          serviceStatusAt(_config(hours: hours, kitchenBusy: true), _at(2, 30)),
          const ServiceClosed(opensAt: _opens),
        );
      });

      test('should be last call when the kitchen is busy in the last '
          'hour', () {
        expect(
          serviceStatusAt(_config(hours: hours, kitchenBusy: true), _at(2, 0)),
          const ServiceLastCall(lastOrder: 2 * 60 + 30),
        );
      });

      test('should be busy when the kitchen is busy before the last call', () {
        expect(
          serviceStatusAt(_config(hours: hours, kitchenBusy: true), _at(1, 29)),
          const ServiceBusy(),
        );
      });
    });
  });
}
