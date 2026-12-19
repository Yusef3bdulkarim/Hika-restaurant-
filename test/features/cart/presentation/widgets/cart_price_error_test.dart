import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/inline_alert.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_price_error.dart';

void main() {
  const title = 'تعذر تحديث الأسعار';
  const message = 'الأسعار المعروضة من آخر تحديث وقد تتغير عند إتمام الطلب';

  Future<void> pump(WidgetTester tester, {VoidCallback? onRetry}) =>
      tester.pumpWidget(
        MaterialApp(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Align(
            alignment: Alignment.topCenter,
            child: CartPriceError(onRetry: onRetry ?? () {}),
          ),
        ),
      );

  group('CartPriceError', () {
    testWidgets('should say the prices are the last known ones', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      final alert = tester.widget<InlineAlert>(find.byType(InlineAlert));
      expect((alert.title, alert.message), (title, message));
    });

    testWidgets('should use the error tone', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(
        tester.widget<InlineAlert>(find.byType(InlineAlert)).tone,
        InlineAlertTone.error,
      );
    });

    testWidgets('should call onRetry when retry is tapped', (tester) async {
      // Arrange
      var calls = 0;
      await pump(tester, onRetry: () => calls++);

      // Act
      await tester.tap(find.text('إعادة المحاولة'));

      // Assert
      expect(calls, 1);
    });

    testWidgets('should be a live region', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(
        tester.getSemantics(find.text(title)),
        isSemantics(label: '$title\n$message', isLiveRegion: true),
      );
    });
  });
}
