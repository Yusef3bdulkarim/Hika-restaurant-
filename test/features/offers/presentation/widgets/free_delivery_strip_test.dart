import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/features/offers/presentation/widgets/free_delivery_strip.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    int minOrder = 300,
    double width = 343,
    double textScale = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: FreeDeliveryStrip(minOrder: minOrder),
          ),
        ),
      ),
    ),
  );

  group('FreeDeliveryStrip', () {
    testWidgets('should say the smallest order as money', (tester) async {
      // Arrange + Act
      await pump(tester, minOrder: 1200);

      // Assert
      expect(
        find.text('توصيل مجاني للطلبات من 1,200\u00A0ج.م'),
        findsOneWidget,
      );
    });

    testWidgets('should be 44 high with the icon on the start side', (
      tester,
    ) async {
      // Arrange + Act: wide, because the test font is wider than the real one.
      await pump(tester, width: 600);

      // Assert: RTL, 14 from the right.
      expect(tester.getSize(find.byType(FreeDeliveryStrip)).height, 44);
      expect(tester.getRect(find.byType(HikaIcon)).right, 600 - 14);
    });

    testWidgets('should not overflow at 130 % font on a small phone', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, width: 288, textScale: 1.3);

      // Assert
      expect(tester.takeException(), isNull);
    });
  });
}
