import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/features/menu/domain/entities/item_selection.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_size_swap_notice.dart';

const _largeToMedium = (out: SizeKey.large, picked: SizeKey.medium);

void main() {
  Future<void> pump(
    WidgetTester tester,
    SizeSwap swap, {
    double textScale = 1,
  }) => tester.pumpWidget(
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
      home: Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: ItemSizeSwapNotice(swap: swap),
        ),
      ),
    ),
  );

  group('ItemSizeSwapNotice', () {
    for (final (out, picked, text) in [
      (
        SizeKey.small,
        SizeKey.medium,
        'نفد الحجم الصغير فاخترنا الحجم المتوسط بدلا منه',
      ),
      (
        SizeKey.small,
        SizeKey.large,
        'نفد الحجم الصغير فاخترنا الحجم الكبير بدلا منه',
      ),
      (
        SizeKey.medium,
        SizeKey.small,
        'نفد الحجم المتوسط فاخترنا الحجم الصغير بدلا منه',
      ),
      (
        SizeKey.medium,
        SizeKey.large,
        'نفد الحجم المتوسط فاخترنا الحجم الكبير بدلا منه',
      ),
      (
        SizeKey.large,
        SizeKey.small,
        'نفد الحجم الكبير فاخترنا الحجم الصغير بدلا منه',
      ),
      (
        SizeKey.large,
        SizeKey.medium,
        'نفد الحجم الكبير فاخترنا الحجم المتوسط بدلا منه',
      ),
    ]) {
      testWidgets(
        'should name both sizes when ${out.name} is out and ${picked.name} is picked',
        (tester) async {
          // Act
          await pump(tester, (out: out, picked: picked));

          // Assert
          expect(find.text(text), findsOneWidget);
        },
      );
    }

    testWidgets('should be a live region when it shows', (tester) async {
      // Arrange
      const text = 'نفد الحجم الكبير فاخترنا الحجم المتوسط بدلا منه';
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, _largeToMedium);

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
      await pump(tester, _largeToMedium, textScale: 1.3);

      // Assert
      expect(tester.takeException(), isNull);
    });
  });
}
