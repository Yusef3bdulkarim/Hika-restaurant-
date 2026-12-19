import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/features/menu/presentation/widgets/swap_notice.dart';

void main() {
  const text = 'نفد الحجم الكبير فاخترنا الحجم المتوسط بدلا منه';

  Future<void> pump(WidgetTester tester, {double textScale = 1}) =>
      tester.pumpWidget(
        MaterialApp(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: SwapNotice(text: text),
            ),
          ),
        ),
      );

  group('SwapNotice', () {
    testWidgets('should show the text when it is given one', (tester) async {
      // Act
      await pump(tester);

      // Assert
      expect(find.text(text), findsOneWidget);
    });

    testWidgets('should be a live region when it shows', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester);

      // Assert
      expect(
        tester.getSemantics(find.text(text)),
        isSemantics(label: text, isLiveRegion: true),
      );
      semantics.dispose();
    });

    testWidgets('should not overflow at font 1.3 when the screen is 360 wide', (
      tester,
    ) async {
      // Arrange
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      // Act
      await pump(tester, textScale: 1.3);

      // Assert
      expect(tester.takeException(), isNull);
    });
  });
}
