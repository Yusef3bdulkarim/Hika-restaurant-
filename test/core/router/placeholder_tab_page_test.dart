import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/router/placeholder_tab_page.dart';
import 'package:hika_app/core/theme/hika_theme.dart';

Future<void> _pump(WidgetTester tester, PlaceholderTabPage page) {
  return tester.pumpWidget(
    MaterialApp(
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: HikaTheme.light(),
      home: page,
    ),
  );
}

void main() {
  group('PlaceholderTabPage', () {
    testWidgets('should show message in the body when message is given', (
      tester,
    ) async {
      await _pump(
        tester,
        const PlaceholderTabPage(title: 'تسجيل الدخول', message: 'قريبا'),
      );

      expect(find.text('تسجيل الدخول'), findsOneWidget);
      expect(find.text('قريبا'), findsOneWidget);
    });

    testWidgets('should show title in the body when message is null', (
      tester,
    ) async {
      await _pump(tester, const PlaceholderTabPage(title: 'القائمة'));

      expect(find.text('القائمة'), findsNWidgets(2));
    });

    testWidgets('should show the action under the text when one is given', (
      tester,
    ) async {
      await _pump(
        tester,
        const PlaceholderTabPage(
          title: 'الرئيسية',
          message: 'قريبا',
          action: Text('العروض'),
        ),
      );

      expect(
        tester.getTopLeft(find.text('العروض')).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(find.text('قريبا')).dy),
      );
    });
  });
}
