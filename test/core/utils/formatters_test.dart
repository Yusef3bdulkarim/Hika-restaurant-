import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  final nbsp = String.fromCharCode(0xA0);
  final l10n = lookupAppLocalizations(const Locale('ar'));

  group('formatNumber', () {
    test('should group thousands with a comma when value is 25000', () {
      expect(formatNumber(25000), '25,000');
    });

    test('should show no decimals when value is a whole int', () {
      expect(formatNumber(220), '220');
    });

    test('should show no decimals when value is a whole double', () {
      expect(formatNumber(220.0), '220');
    });

    test('should show two decimals when value has a fraction', () {
      expect(formatNumber(13.35), '13.35');
    });

    test('should pad to two decimals when fraction has one digit', () {
      expect(formatNumber(13.5), '13.50');
    });

    test('should show no decimals when fraction rounds away', () {
      expect(formatNumber(220.004), '220');
    });

    test('should show 0 without a sign when tiny negative rounds to zero', () {
      expect(formatNumber(-0.001), '0');
    });

    test('should keep the minus sign when value is negative', () {
      expect(formatNumber(-20), '-20');
    });

    test('should throw ArgumentError when value is NaN', () {
      expect(() => formatNumber(double.nan), throwsArgumentError);
    });

    test('should throw ArgumentError when value is infinite', () {
      expect(() => formatNumber(double.infinity), throwsArgumentError);
    });
  });

  group('formatClock', () {
    test('should pad minutes to two digits when minute is below 10', () {
      expect(formatClock(9, 5), (clock: '9:05', isAm: true));
    });

    test('should mark pm when hour is 12', () {
      expect(formatClock(12, 30), (clock: '12:30', isAm: false));
    });

    test('should accept 23:59 when it is the last minute of the day', () {
      expect(formatClock(23, 59), (clock: '11:59', isAm: false));
    });

    test('should throw ArgumentError when hour is above 23', () {
      expect(() => formatClock(24, 0), throwsArgumentError);
    });

    test('should throw ArgumentError when hour is negative', () {
      expect(() => formatClock(-1, 0), throwsArgumentError);
    });

    test('should throw ArgumentError when minute is above 59', () {
      expect(() => formatClock(10, 60), throwsArgumentError);
    });

    test('should throw ArgumentError when minute is negative', () {
      expect(() => formatClock(10, -1), throwsArgumentError);
    });
  });

  group('HikaFormatters.time', () {
    String at(int hour, int minute) =>
        l10n.time(DateTime(2026, 11, 28, hour, minute));

    test('should show 9:30 م when time is 21:30', () {
      expect(at(21, 30), '9:30$nbspم');
    });

    test('should show 1:00 ص when time is 01:00', () {
      expect(at(1, 0), '1:00$nbspص');
    });

    test('should show 12 ص when time is midnight', () {
      expect(at(0, 0), '12$nbspص');
    });

    test('should show 12:30 ص when time is 00:30', () {
      expect(at(0, 30), '12:30$nbspص');
    });

    test('should show 12:00 م when time is noon', () {
      expect(at(12, 0), '12:00$nbspم');
    });
  });

  group('HikaFormatters.minuteOfDay', () {
    test('should show the hour and minute with the am period when the minute '
        'is before noon', () {
      expect(l10n.minuteOfDay(2 * 60 + 30), '2:30$nbspص');
    });

    test('should show the pm period when the minute is after noon', () {
      expect(l10n.minuteOfDay(1439), '11:59$nbspم');
    });
  });

  group('HikaFormatters.dayMonth', () {
    setUpAll(() => initializeDateFormatting('ar'));

    for (final (month, name) in [
      (1, 'يناير'),
      (2, 'فبراير'),
      (3, 'مارس'),
      (4, 'أبريل'),
      (5, 'مايو'),
      (6, 'يونيو'),
      (7, 'يوليو'),
      (8, 'أغسطس'),
      (9, 'سبتمبر'),
      (10, 'أكتوبر'),
      (11, 'نوفمبر'),
      (12, 'ديسمبر'),
    ]) {
      test('should show 5 $name when the date is 2026-$month-05', () {
        expect(l10n.dayMonth(DateTime.utc(2026, month, 5)), '5$nbsp$name');
      });
    }
  });

  group('HikaFormatters.weekdayAndDate', () {
    setUpAll(() => initializeDateFormatting('ar'));

    test(
      'should show الخميس 22 أكتوبر when the date is Thursday 2026-10-22',
      () {
        expect(
          l10n.weekdayAndDate(DateTime.utc(2026, 10, 22)),
          'الخميس 22$nbspأكتوبر',
        );
      },
    );

    test('should show الجمعة 25 ديسمبر when the date is Friday 2026-12-25', () {
      expect(
        l10n.weekdayAndDate(DateTime.utc(2026, 12, 25)),
        'الجمعة 25$nbspديسمبر',
      );
    });
  });

  group('HikaFormatters.slotRange', () {
    test('should write the period once when both ends are pm', () {
      expect(l10n.slotRange(22 * 60, 22 * 60 + 30), '10:00 – 10:30$nbspم');
    });

    test('should write 12:00 ص when the slot ends at midnight', () {
      expect(l10n.slotRange(23 * 60 + 30, 0), '11:30$nbspم – 12:00$nbspص');
    });

    test(
      'should write the period once when both ends are am after midnight',
      () {
        expect(l10n.slotRange(0, 30), '12:00 – 12:30$nbspص');
      },
    );

    test('should write each period when the slot crosses noon', () {
      expect(
        l10n.slotRange(11 * 60 + 30, 12 * 60),
        '11:30$nbspص – 12:00$nbspم',
      );
    });

    test('should throw ArgumentError when to is 1440', () {
      expect(() => l10n.slotRange(23 * 60, 1440), throwsArgumentError);
    });

    test('should throw ArgumentError when from is negative', () {
      expect(() => l10n.slotRange(-1, 30), throwsArgumentError);
    });

    test(
      'should draw from on the right of to when the text is right to left',
      () {
        // Arrange
        final text = l10n.slotRange(23 * 60 + 30, 0);
        final painter = TextPainter(
          text: TextSpan(text: text),
          textDirection: TextDirection.rtl,
        )..layout();
        addTearDown(painter.dispose);
        double leftAt(int at) => painter
            .getBoxesForSelection(
              TextSelection(baseOffset: at, extentOffset: at + 1),
            )
            .single
            .left;

        // Act
        final from = leftAt(text.indexOf('11'));
        final to = leftAt(text.indexOf('12'));
        final period = leftAt(text.indexOf('ص'));

        // Assert
        expect(to, lessThan(from));
        expect(period, lessThan(to));
      },
    );
  });

  group('HikaFormatters.timeBetween', () {
    test('should write the period once when both ends are pm', () {
      expect(
        l10n.timeBetween(
          DateTime(2026, 12, 23, 22),
          DateTime(2026, 12, 23, 22, 30),
        ),
        'بين 10:00 و 10:30$nbspم',
      );
    });

    test('should write each period when the time crosses noon', () {
      expect(
        l10n.timeBetween(
          DateTime(2026, 12, 23, 11, 30),
          DateTime(2026, 12, 23, 12),
        ),
        'بين 11:30$nbspص و 12:00$nbspم',
      );
    });

    test('should write 12:00 ص when the time ends at midnight', () {
      expect(
        l10n.timeBetween(
          DateTime(2026, 12, 23, 23, 30),
          DateTime(2026, 12, 24),
        ),
        'بين 11:30$nbspم و 12:00$nbspص',
      );
    });

    test('should write the period once when both ends are am', () {
      expect(
        l10n.timeBetween(
          DateTime(2026, 12, 24, 1),
          DateTime(2026, 12, 24, 1, 30),
        ),
        'بين 1:00 و 1:30$nbspص',
      );
    });
  });

  group('phoneGroups', () {
    test('should group as 4 3 4 when the phone has 11 digits', () {
      expect(phoneGroups('01123456789'), '\u20660112 345 6789\u2069');
    });

    test('should return the phone as it is when its length is not 11', () {
      expect(phoneGroups('+201123456789'), '+201123456789');
    });

    test('should return the phone as it is when it is empty', () {
      expect(phoneGroups(''), '');
    });

    test(
      'should draw the groups left to right when the text is right to left',
      () {
        // Arrange
        final text = 'رقمك ${phoneGroups('01123456789')}';
        final painter = TextPainter(
          text: TextSpan(text: text),
          textDirection: TextDirection.rtl,
        )..layout();
        addTearDown(painter.dispose);
        double leftAt(int at) => painter
            .getBoxesForSelection(
              TextSelection(baseOffset: at, extentOffset: at + 1),
            )
            .single
            .left;

        // Act
        final first = leftAt(text.indexOf('0112'));
        final middle = leftAt(text.indexOf('345'));
        final last = leftAt(text.indexOf('6789'));

        // Assert
        expect(first, lessThan(middle));
        expect(middle, lessThan(last));
      },
    );
  });

  group('countdown', () {
    test(
      'should write minutes and seconds with two digits when time is left',
      () {
        expect(countdown(const Duration(minutes: 4, seconds: 12)), '04:12');
      },
    );

    test('should write 10:00 when ten minutes are left', () {
      expect(countdown(const Duration(minutes: 10)), '10:00');
    });

    test('should drop the part of a second when the time has one', () {
      expect(
        countdown(const Duration(seconds: 59, milliseconds: 999)),
        '00:59',
      );
    });

    test('should write 00:00 when no time is left', () {
      expect(countdown(Duration.zero), '00:00');
    });

    test('should write 00:00 when the time is under zero', () {
      expect(countdown(const Duration(seconds: -5)), '00:00');
    });
  });

  group('HikaFormatters.money', () {
    test('should join amount and ج.م with a non-breaking space when money is formatted', () {
      expect(l10n.money(25000), '25,000$nbspج.م');
    });

    test('should show two decimals when money has a fraction', () {
      expect(l10n.money(13.5), '13.50$nbspج.م');
    });

    test('should keep the minus sign when money is a discount', () {
      expect(l10n.money(-20), '-20$nbspج.م');
    });
  });

  group('HikaFormatters.moneyOff', () {
    test('should put a minus before the amount when money is taken off', () {
      expect(l10n.moneyOff(1250), '\u200E\u22121,250$nbspج.م');
    });

    test('should draw the minus on the left of the number when the text is '
        'right to left', () {
      // Arrange
      final text = l10n.moneyOff(50);
      final painter = TextPainter(
        text: TextSpan(text: text),
        textDirection: TextDirection.rtl,
      )..layout();
      addTearDown(painter.dispose);
      double leftOf(String char) {
        final at = text.indexOf(char);
        return painter
            .getBoxesForSelection(
              TextSelection(baseOffset: at, extentOffset: at + 1),
            )
            .single
            .left;
      }

      // Act + Assert
      expect(leftOf('\u2212'), lessThan(leftOf('5')));
      expect(leftOf('ج'), lessThan(leftOf('\u2212')));
    });
  });
}
