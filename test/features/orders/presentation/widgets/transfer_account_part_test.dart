import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:hika_app/features/orders/presentation/widgets/copy_button.dart';
import 'package:hika_app/features/orders/presentation/widgets/transfer_account_part.dart';

const _vodafone = VodafoneCashAccount(number: '01012345678', name: 'مطعم هيكا');
const _instapay = InstapayAccount(
  address: 'hika@instapay',
  name: 'مطعم هيكا',
  link: 'https://ipn.eg/S/hika/instapay/0a1b2c',
);
const _instapayNoLink = InstapayAccount(
  address: 'hika@instapay',
  name: 'مطعم هيكا',
);
const _longAddress = 'hika.restaurant.official.payments.account@instapay';

const _openInstapay = 'فتح InstaPay';
const _copyAmountLabel = 'نسخ المبلغ';
const _copyWalletLabel = 'نسخ رقم المحفظة';
const _copyInstapayLabel = 'نسخ عنوان InstaPay';

void main() {
  /// What the part put on the clipboard, in order.
  late List<String> clipboard;

  /// How many times «فتح InstaPay» was tapped.
  late int opened;

  /// Pumps step 1 on a 360 wide screen with the side margins of the page.
  Future<void> pump(
    WidgetTester tester, {
    required TransferAccount account,
    double textScale = 1,
  }) {
    clipboard = [];
    opened = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    return tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Material(
            child: SingleChildScrollView(
              child: Center(
                child: SizedBox(
                  width: 360,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TransferAccountPart(
                      amount: 403,
                      account: account,
                      onOpenInstapay: () => opened++,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The copy button read as [label].
  Finder copyButton(String label) => find.byWidgetPredicate(
    (widget) => widget is CopyButton && widget.semanticLabel == label,
  );

  /// Taps the copy button read as [label] and lets the copy finish.
  Future<void> tapCopy(WidgetTester tester, String label) async {
    await tester.tap(copyButton(label));
    await tester.pump();
  }

  group('TransferAccountPart', () {
    testWidgets('should show the step and the amount', (tester) async {
      // Act
      await pump(tester, account: _vodafone);

      // Assert
      expect(find.text('1'), findsOneWidget);
      expect(find.text('التحويل'), findsOneWidget);
      expect(find.text('المبلغ المطلوب تحويله'), findsOneWidget);
      expect(find.text('403${String.fromCharCode(0xA0)}ج.م'), findsOneWidget);
      expect(find.text('التحويل بالمبلغ نفسه يسرع المراجعة'), findsOneWidget);
    });

    testWidgets('should copy 403 when the copy of the amount is tapped', (
      tester,
    ) async {
      // Arrange
      await pump(tester, account: _vodafone);

      // Act
      await tapCopy(tester, _copyAmountLabel);

      // Assert
      expect(clipboard, ['403']);
    });

    testWidgets('should say «تم النسخ» only on the button that copied', (
      tester,
    ) async {
      // Arrange
      await pump(tester, account: _vodafone);

      // Act
      await tapCopy(tester, _copyAmountLabel);

      // Assert
      expect(
        find.descendant(
          of: copyButton(_copyAmountLabel),
          matching: find.text('تم النسخ'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: copyButton(_copyWalletLabel),
          matching: find.text('نسخ'),
        ),
        findsOneWidget,
      );
      await tester.pump(CopyButton.copiedFor);
    });

    group('Vodafone Cash', () {
      testWidgets('should show the wallet and the name it is under', (
        tester,
      ) async {
        // Act
        await pump(tester, account: _vodafone);

        // Assert
        expect(find.text('رقم المحفظة'), findsOneWidget);
        expect(find.text('باسم مطعم هيكا'), findsOneWidget);
        expect(find.text('عنوان InstaPay'), findsNothing);
      });

      testWidgets('should show the number left to right in groups', (
        tester,
      ) async {
        // Act
        await pump(tester, account: _vodafone);

        // Assert
        final number = tester.widget<Text>(
          find.text('\u20660101 234 5678\u2069'),
        );
        expect(number.textDirection, TextDirection.ltr);
      });

      testWidgets('should be read as Vodafone Cash', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, account: _vodafone);

        // Assert
        expect(find.bySemanticsLabel('Vodafone Cash'), findsOneWidget);
        semantics.dispose();
      });

      testWidgets('should copy the number with no spaces when tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, account: _vodafone);

        // Act
        await tapCopy(tester, _copyWalletLabel);

        // Assert
        expect(clipboard, ['01012345678']);
      });

      testWidgets('should not show «فتح InstaPay»', (tester) async {
        // Act
        await pump(tester, account: _vodafone);

        // Assert
        expect(find.text(_openInstapay), findsNothing);
      });
    });

    group('InstaPay with a link', () {
      testWidgets('should show the address and the name it is under', (
        tester,
      ) async {
        // Act
        await pump(tester, account: _instapay);

        // Assert
        expect(find.text('عنوان InstaPay'), findsOneWidget);
        expect(find.text('hika@instapay'), findsOneWidget);
        expect(find.text('باسم مطعم هيكا'), findsOneWidget);
        expect(find.text('رقم المحفظة'), findsNothing);
      });

      testWidgets('should be read as InstaPay', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, account: _instapay);

        // Assert
        expect(find.bySemanticsLabel('InstaPay'), findsOneWidget);
        semantics.dispose();
      });

      testWidgets('should copy the address when tapped', (tester) async {
        // Arrange
        await pump(tester, account: _instapay);

        // Act
        await tapCopy(tester, _copyInstapayLabel);

        // Assert
        expect(clipboard, ['hika@instapay']);
      });

      testWidgets('should show «فتح InstaPay»', (tester) async {
        // Act
        await pump(tester, account: _instapay);

        // Assert
        expect(find.text(_openInstapay), findsOneWidget);
      });

      testWidgets('should call onOpenInstapay once when it is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, account: _instapay);

        // Act
        await tester.tap(find.text(_openInstapay));
        await tester.pump();

        // Assert
        expect(opened, 1);
      });

      testWidgets('should show the external link icon on «فتح InstaPay»', (
        tester,
      ) async {
        // Act
        await pump(tester, account: _instapay);

        // Assert
        final button = tester.widget<HikaButton>(
          find.widgetWithText(HikaButton, _openInstapay),
        );
        expect(button.icon, HikaIcons.external);
      });
    });

    group('InstaPay with no link', () {
      testWidgets('should show the address', (tester) async {
        // Act
        await pump(tester, account: _instapayNoLink);

        // Assert
        expect(find.text('hika@instapay'), findsOneWidget);
      });

      testWidgets('should not show «فتح InstaPay»', (tester) async {
        // Act
        await pump(tester, account: _instapayNoLink);

        // Assert
        expect(find.text(_openInstapay), findsNothing);
      });
    });

    testWidgets('should wrap a long address', (tester) async {
      // Act
      await pump(
        tester,
        account: const InstapayAccount(
          address: _longAddress,
          name: 'مطعم هيكا',
        ),
      );

      // Assert
      final address = find.text(_longAddress);
      expect(tester.widget<Text>(address).textDirection, TextDirection.ltr);
      // One line of the address is 26 high.
      expect(tester.getSize(address).height, greaterThan(26));
      expect(tester.takeException(), isNull);
    });

    group('at 130 % text on a 360 wide screen', () {
      for (final (name, account) in [
        ('Vodafone Cash', _vodafone as TransferAccount),
        ('InstaPay with a link', _instapay),
        (
          'a long InstaPay address',
          const InstapayAccount(
            address: _longAddress,
            name: 'مطعم هيكا للبيتزا والفطير المشلتت',
            link: 'https://ipn.eg/S/hika/instapay/0a1b2c',
          ),
        ),
      ]) {
        testWidgets('should not overflow when it shows $name', (tester) async {
          // Act
          await pump(tester, account: account, textScale: 1.3);

          // Assert
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets('should not overflow when both say «تم النسخ»', (
        tester,
      ) async {
        // Arrange
        await pump(tester, account: _vodafone, textScale: 1.3);

        // Act
        await tapCopy(tester, _copyAmountLabel);
        await tapCopy(tester, _copyWalletLabel);

        // Assert
        expect(find.text('تم النسخ'), findsNWidgets(2));
        expect(tester.takeException(), isNull);
        await tester.pump(CopyButton.copiedFor);
      });
    });
  });
}
