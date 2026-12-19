import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_radii.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_balance_row.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_code_section.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_discounts_card.dart';

void main() {
  const colors = HikaColors.light;
  const longCode = 'ABCDEFGHIJKLMNOPQRST';
  const balance = BalanceState(available: 17, minUse: 15, applied: 17, left: 0);
  const bigBalance = BalanceState(
    available: 100,
    minUse: 15,
    applied: 60,
    left: 40,
  );

  /// Pumped again in the same test, it updates the card in place.
  Future<void> pump(
    WidgetTester tester, {
    String? promoCode,
    CodeState? codeState,
    BalanceState? balance,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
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
                // A 360 screen, less the page margins.
                width: 328,
                child: CartDiscountsCard(
                  code: CartCodeSection(
                    promoCode: promoCode,
                    codeState: codeState,
                    isPricing: false,
                    showAmounts: true,
                    onApply: (_) {},
                    onRemove: () {},
                    onFocusChanged: (_) {},
                  ),
                  balance: balance == null
                      ? null
                      : CartBalanceRow(
                          balance: balance,
                          useBalance: true,
                          pricedWithBalance: true,
                          showAmounts: true,
                          onChanged: (_) {},
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }

  group('CartDiscountsCard', () {
    testWidgets('should hold the code only when there is no balance', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(find.byType(CartCodeSection), findsOneWidget);
      expect(find.byType(Divider), findsNothing);
      expect(find.byType(CartBalanceRow), findsNothing);
    });

    testWidgets(
      'should show a line between the code and the balance when there '
      'is a balance',
      (tester) async {
        // Arrange + Act
        await pump(tester, balance: balance);

        // Assert
        final tops = [
          for (final type in [CartCodeSection, Divider, CartBalanceRow])
            tester.getTopLeft(find.byType(type)).dy,
        ];
        expect(tops, [...tops]..sort());
        expect(tops.toSet(), hasLength(3));
      },
    );

    testWidgets('should keep the line 1 high and 16 from both sides when there '
        'is a balance', (tester) async {
      // Arrange + Act
      await pump(tester, balance: balance);

      // Assert
      final line = tester.widget<Divider>(find.byType(Divider));
      expect(tester.getSize(find.byType(Divider)).height, 1);
      expect((line.thickness, line.indent, line.endIndent), (1, 16, 16));
      expect(line.color, colors.border);
    });

    testWidgets('should look like the other cards when shown', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      final box = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(CartDiscountsCard),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(
        box.decoration,
        BoxDecoration(
          color: colors.surface,
          border: Border.all(color: colors.border),
          borderRadius: BorderRadius.circular(HikaRadii.lg),
        ),
      );
    });

    testWidgets('should keep the typed text when the balance comes', (
      tester,
    ) async {
      // Arrange
      await pump(tester);
      await tester.tap(find.text('هل لديك كود خصم'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.enterText(find.byType(TextField), 'HIKA');

      // Act
      await pump(tester, balance: balance);

      // Assert
      expect(find.text('HIKA'), findsOneWidget);
    });

    for (final (name, state) in <(String, CodeState)>[
      (
        'a code below its min',
        const CodeBelowMin(code: longCode, minOrder: 200, left: 35),
      ),
      ('a refused code', const CodeNotFound(code: longCode)),
    ]) {
      testWidgets('should fit with $name and a part of the balance when the '
          'font is 130 % at 360 wide', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          promoCode: longCode,
          codeState: state,
          balance: bigBalance,
          textScale: 1.3,
        );

        // Assert
        expect(tester.takeException(), isNull);
      });
    }
  });
}
