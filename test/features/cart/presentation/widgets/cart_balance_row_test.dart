import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_switch.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_balance_row.dart';

void main() {
  const colors = HikaColors.light;
  const title = 'استخدام الرصيد';
  const unused = BalanceState(available: 17, minUse: 15, applied: 0, left: 17);
  const allUsed = BalanceState(available: 17, minUse: 15, applied: 17, left: 0);
  const partUsed = BalanceState(
    available: 100,
    minUse: 15,
    applied: 60,
    left: 40,
  );
  const belowMin = BalanceState(
    available: 12,
    minUse: 15,
    applied: 0,
    left: 12,
  );

  final l10n = lookupAppLocalizations(const Locale('ar'));
  final yours17 = 'رصيدك ${l10n.money(17)}';
  final yours100 = 'رصيدك ${l10n.money(100)}';
  final yours12 = 'رصيدك ${l10n.money(12)}';
  final allText = 'سيخصم ${l10n.money(17)} من الإجمالي';
  final partText = 'سيخصم ${l10n.money(60)} ويتبقى ${l10n.money(40)}';
  final minText = 'يستخدم الرصيد بدءا من ${l10n.money(15)}';

  Future<void> pump(
    WidgetTester tester,
    BalanceState balance, {
    bool useBalance = true,
    bool pricedWithBalance = true,
    bool showAmounts = true,
    ValueChanged<bool>? onChanged,
    // A 360 screen, less the page margins and the card border.
    double width = 326,
    double textScale = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Material(
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: width,
              child: CartBalanceRow(
                balance: balance,
                useBalance: useBalance,
                pricedWithBalance: pricedWithBalance,
                showAmounts: showAmounts,
                onChanged: onChanged ?? (_) {},
              ),
            ),
          ),
        ),
      ),
    ),
  );

  /// Every text of the row, top to bottom.
  List<String> textsOf(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(find.byType(Text))) text.data!,
  ];

  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!.color;

  HikaSwitch switchOf(WidgetTester tester) =>
      tester.widget<HikaSwitch>(find.byType(HikaSwitch));

  group('CartBalanceRow', () {
    group('off', () {
      testWidgets('should show the balance only when the switch is off', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, unused, useBalance: false, pricedWithBalance: false);

        // Assert
        expect(textsOf(tester), [title, yours17]);
      });

      testWidgets('should turn on when tapped', (tester) async {
        // Arrange
        final changes = <bool>[];
        await pump(
          tester,
          unused,
          useBalance: false,
          pricedWithBalance: false,
          onChanged: changes.add,
        );

        // Act
        await tester.tap(find.text(title));

        // Assert
        expect(changes, [true]);
      });
    });

    group('on', () {
      testWidgets('should show only what is taken off when all of the balance '
          'is used', (tester) async {
        // Arrange + Act
        await pump(tester, allUsed);

        // Assert
        expect(textsOf(tester), [title, allText]);
      });

      testWidgets('should show the balance, what is taken off and what stays '
          'when a part is used', (tester) async {
        // Arrange + Act
        await pump(tester, partUsed);

        // Assert
        expect(textsOf(tester), [title, yours100, partText]);
      });

      testWidgets('should show the balance only when nothing is taken off', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, unused);

        // Assert
        expect(textsOf(tester), [title, yours17]);
      });

      testWidgets('should draw only what is taken off in green when a part is '
          'used', (tester) async {
        // Arrange + Act
        await pump(tester, partUsed);

        // Assert
        expect(
          (colorOf(tester, yours100), colorOf(tester, partText)),
          (colors.textSecondary, colors.positiveDeep),
        );
      });

      testWidgets('should turn off when tapped', (tester) async {
        // Arrange
        final changes = <bool>[];
        await pump(tester, allUsed, onChanged: changes.add);

        // Act
        await tester.tap(find.text(title));

        // Assert
        expect(changes, [false]);
      });

      testWidgets('should be read as one toggle with its lines when a part is '
          'used', (tester) async {
        // Arrange + Act
        await pump(tester, partUsed);

        // Assert
        expect(
          tester.getSemantics(find.text(title)),
          isSemantics(
            label: '$title\n$yours100\n$partText',
            hasToggledState: true,
            isToggled: true,
            hasTapAction: true,
          ),
        );
      });
    });

    group('priced with the other switch position', () {
      testWidgets('should show the balance only when just turned on', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, unused, pricedWithBalance: false);

        // Assert
        expect(textsOf(tester), [title, yours17]);
      });

      testWidgets('should show the balance only when just turned off', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, partUsed, useBalance: false);

        // Assert
        expect(textsOf(tester), [title, yours100]);
      });

      testWidgets('should show the new switch position when just turned on', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, unused, pricedWithBalance: false);

        // Assert
        expect(switchOf(tester).value, isTrue);
      });
    });

    group('amounts off', () {
      for (final (name, balance, yours) in [
        ('all of the balance is used', allUsed, yours17),
        ('a part is used', partUsed, yours100),
      ]) {
        testWidgets('should show the balance only when $name', (tester) async {
          // Arrange + Act
          await pump(tester, balance, showAmounts: false);

          // Assert
          expect(textsOf(tester), [title, yours]);
        });
      }

      testWidgets('should still show the least balance when below it', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, belowMin, showAmounts: false);

        // Assert
        expect(textsOf(tester), [title, yours12, minText]);
      });
    });

    group('below min', () {
      testWidgets('should show the balance and the least one when below', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, belowMin, useBalance: false);

        // Assert
        expect(textsOf(tester), [title, yours12, minText]);
      });

      testWidgets('should be off when the switch was on', (tester) async {
        // Arrange + Act
        await pump(tester, belowMin);

        // Assert
        expect(switchOf(tester).value, isFalse);
      });

      testWidgets('should not call back when tapped', (tester) async {
        // Arrange
        final changes = <bool>[];
        await pump(tester, belowMin, onChanged: changes.add);

        // Act
        await tester.tap(find.text(title));
        await tester.tap(find.byType(HikaSwitch));

        // Assert
        expect(changes, isEmpty);
      });

      testWidgets('should be usable when the balance is exactly the least', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          const BalanceState(available: 15, minUse: 15, applied: 15, left: 0),
        );

        // Assert
        expect(switchOf(tester).onChanged, isNotNull);
      });
    });

    group('layout', () {
      for (final (name, balance, height) in const [
        ('64 high when it has one line under the title', allUsed, 64.0),
        ('84 high when it has two lines under the title', partUsed, 84.0),
      ]) {
        testWidgets('should be $name', (tester) async {
          // Arrange + Act
          // The letters of the test font are wider than the real ones.
          await pump(tester, balance, width: 600);

          // Assert
          expect(tester.getSize(find.byType(CartBalanceRow)).height, height);
        });
      }

      testWidgets('should start 16 from the right edge when shown', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, allUsed);

        // Assert
        expect(
          tester.getTopRight(find.byType(CartBalanceRow)).dx -
              tester.getTopRight(find.text(title)).dx,
          16,
        );
      });

      for (final (name, balance) in const [
        (
          'all of the balance is used',
          BalanceState(available: 12445, minUse: 15, applied: 12445, left: 0),
        ),
        (
          'a part is used',
          BalanceState(
            available: 25000,
            minUse: 15,
            applied: 12445,
            left: 12555,
          ),
        ),
        ('below min', belowMin),
      ]) {
        testWidgets('should not overflow at 130 % font and 360 wide when '
            '$name', (tester) async {
          // Arrange + Act
          await pump(tester, balance, textScale: 1.3);

          // Assert
          expect(tester.takeException(), isNull);
        });
      }
    });
  });
}
