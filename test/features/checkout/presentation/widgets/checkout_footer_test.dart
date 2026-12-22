import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_spinner.dart';
import 'package:hika_app/features/checkout/presentation/widgets/checkout_footer.dart';

const _confirm = 'تأكيد الطلب';
const _toTransfer = 'متابعة إلى التحويل';
const _backToCart = 'العودة إلى السلة';

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));

  /// Pumps the footer on a [width] wide screen and counts the taps.
  Future<List<void>> pump(
    WidgetTester tester, {
    CheckoutFooterKind kind = CheckoutFooterKind.confirm,
    int? total = 403,
    bool isBusy = false,
    bool isEnabled = true,
    double width = 360,
    double textScale = 1,
  }) async {
    final taps = <void>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Scaffold(
            body: Center(
              child: SizedBox(
                width: width,
                child: CheckoutFooter(
                  kind: kind,
                  total: total,
                  isBusy: isBusy,
                  isEnabled: isEnabled,
                  onTap: () => taps.add(null),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return taps;
  }

  HikaButton buttonOf(WidgetTester tester) =>
      tester.widget<HikaButton>(find.byType(HikaButton));

  group('CheckoutFooter', () {
    testWidgets('should say «تأكيد الطلب» with the total when the order is '
        'paid in cash', (tester) async {
      await pump(tester);

      expect(find.text(_confirm), findsOneWidget);
      expect(find.text(l10n.money(403)), findsOneWidget);
    });

    testWidgets('should read the label and the total as one button', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pump(tester);

      expect(
        find.bySemanticsLabel(l10n.buttonWithPrice(_confirm, l10n.money(403))),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('should say «متابعة إلى التحويل» when the order is paid by '
        'a transfer', (tester) async {
      await pump(tester, kind: CheckoutFooterKind.toTransfer);

      expect(find.text(_toTransfer), findsOneWidget);
      expect(find.text(l10n.money(403)), findsOneWidget);
    });

    testWidgets('should say «العودة إلى السلة» with no total when every item '
        'is out', (tester) async {
      await pump(tester, kind: CheckoutFooterKind.backToCart, total: null);

      expect(find.text(_backToCart), findsOneWidget);
      expect(buttonOf(tester).price, isNull);
    });

    testWidgets('should call onTap once when the button is tapped', (
      tester,
    ) async {
      final taps = await pump(tester);

      await tester.tap(find.byType(HikaButton));

      expect(taps, hasLength(1));
    });

    testWidgets('should show the spinner and take no tap when busy', (
      tester,
    ) async {
      final taps = await pump(tester, isBusy: true);

      await tester.tap(find.byType(HikaButton));

      expect(find.byType(HikaSpinner), findsOneWidget);
      expect(taps, isEmpty);
    });

    testWidgets('should be off and take no tap when not enabled', (
      tester,
    ) async {
      final taps = await pump(tester, isEnabled: false);

      await tester.tap(find.byType(HikaButton));

      expect(buttonOf(tester).onPressed, isNull);
      expect(find.byType(HikaSpinner), findsNothing);
      expect(taps, isEmpty);
    });

    testWidgets('should not overflow at 130 percent font size on a 360 wide '
        'screen', (tester) async {
      await pump(
        tester,
        kind: CheckoutFooterKind.toTransfer,
        total: 20400,
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
    });
  });
}
