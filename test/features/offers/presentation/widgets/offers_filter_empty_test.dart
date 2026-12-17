import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/features/offers/presentation/widgets/offers_filter_empty.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    VoidCallback? onShowAll,
    Size size = const Size(375, 600),
    double textScale = 1,
  }) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    return tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: OffersFilterEmpty(
            message: 'لا توجد أصناف بخصم الآن',
            onShowAll: onShowAll ?? () {},
          ),
        ),
      ),
    );
  }

  group('OffersFilterEmpty', () {
    testWidgets('should show the message 56 from the top', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(tester.getTopLeft(find.text('لا توجد أصناف بخصم الآن')).dy, 56);
    });

    testWidgets('should hug the label of the button and center it', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      final button = tester.getRect(find.byType(HikaButton));
      expect(button.width, lessThan(375 - 48));
      expect(button.center.dx, 375 / 2);
    });

    testWidgets('should call onShowAll when the button is tapped', (
      tester,
    ) async {
      // Arrange
      var calls = 0;
      await pump(tester, onShowAll: () => calls++);

      // Act
      await tester.tap(find.text('عرض كل العروض'));

      // Assert
      expect(calls, 1);
    });

    testWidgets('should not overflow when the font is 130 %', (tester) async {
      // Arrange + Act
      await pump(tester, size: const Size(320, 600), textScale: 1.3);

      // Assert
      expect(tester.takeException(), isNull);
    });

    testWidgets('should scroll when the height is too small', (tester) async {
      // Arrange + Act
      await pump(tester, size: const Size(320, 100));

      // Assert
      expect(tester.takeException(), isNull);
    });
  });
}
