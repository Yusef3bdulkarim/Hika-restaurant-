import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

// Own file = own isolate: the default locale is set before the formatter's
// cached NumberFormat instances are first created.
void main() {
  setUpAll(() async {
    Intl.defaultLocale = 'ar_EG'; // uses Arabic-Indic digits
    await initializeDateFormatting();
  });

  group('formatNumber', () {
    test('should use Western digits when device locale is ar_EG', () {
      expect(formatNumber(-1234567.89), '-1,234,567.89');
    });
  });

  group('HikaFormatters.dayMonth', () {
    test('should use Western digits when device locale is ar_EG', () {
      final l10n = lookupAppLocalizations(const Locale('ar'));
      expect(l10n.dayMonth(DateTime.utc(2026, 11, 15)), '15\u00A0نوفمبر');
    });
  });
}
