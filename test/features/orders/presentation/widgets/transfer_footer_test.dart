import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_spinner.dart';
import 'package:hika_app/features/orders/presentation/widgets/transfer_footer.dart';

const _send = 'إرسال الإيصال';
const _sending = 'جار إرسال الإيصال';
const _first = 'يرجى رفع صورة الإيصال أولا';

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));
  final price = l10n.money(403);

  /// The taps on the button.
  late int taps;

  /// Pumps the bar at the bottom of a 360 wide screen.
  Future<void> pump(
    WidgetTester tester, {
    bool isPictureUploaded = true,
    bool isSending = false,
    double textScale = 1,
  }) {
    taps = 0;
    return tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Material(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: SizedBox(
                width: 360,
                child: TransferFooter(
                  amount: 403,
                  isPictureUploaded: isPictureUploaded,
                  isSending: isSending,
                  onSend: () => taps++,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  HikaButton button(WidgetTester tester) =>
      tester.widget<HikaButton>(find.byType(HikaButton));

  group('TransferFooter', () {
    group('picture not uploaded', () {
      testWidgets('should turn the button off with its line under it', (
        tester,
      ) async {
        // Act
        await pump(tester, isPictureUploaded: false);

        // Assert
        expect(button(tester).onPressed, isNull);
        expect(find.text(_send), findsOneWidget);
        expect(find.text(price), findsOneWidget);
        expect(find.text(_first), findsOneWidget);
      });

      testWidgets('should read the line as the hint of the button', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, isPictureUploaded: false);

        // Assert
        expect(
          find.bySemanticsLabel(l10n.buttonWithPrice(_send, price)),
          findsOneWidget,
        );
        expect(
          tester
              .getSemantics(
                find.bySemanticsLabel(l10n.buttonWithPrice(_send, price)),
              )
              .getSemanticsData()
              .hint,
          _first,
        );
        expect(find.bySemanticsLabel(_first), findsNothing);
        semantics.dispose();
      });

      testWidgets('should do nothing when tapped', (tester) async {
        // Arrange
        await pump(tester, isPictureUploaded: false);

        // Act
        await tester.tap(find.text(_send));
        await tester.pump();

        // Assert
        expect(taps, 0);
      });
    });

    group('picture uploaded', () {
      testWidgets('should turn the button on with the amount and no line', (
        tester,
      ) async {
        // Act
        await pump(tester);

        // Assert
        expect(button(tester).onPressed, isNotNull);
        expect(find.text(_send), findsOneWidget);
        expect(find.text(price), findsOneWidget);
        expect(find.text(_first), findsNothing);
      });

      testWidgets('should call onSend once when tapped', (tester) async {
        // Arrange
        await pump(tester);

        // Act
        await tester.tap(find.text(_send));
        await tester.pump();

        // Assert
        expect(taps, 1);
      });
    });

    group('sending', () {
      testWidgets('should show the spinner with its text and no amount', (
        tester,
      ) async {
        // Act
        await pump(tester, isSending: true);

        // Assert
        expect(find.byType(HikaSpinner), findsOneWidget);
        expect(find.text(_sending), findsOneWidget);
        expect(
          tester
              .widget<Opacity>(
                find.ancestor(
                  of: find.text(price),
                  matching: find.byType(Opacity),
                ),
              )
              .opacity,
          0,
        );
        expect(find.text(_first), findsNothing);
      });

      testWidgets('should be read as the sending text', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, isSending: true);

        // Assert
        expect(find.bySemanticsLabel(_sending), findsOneWidget);
        expect(
          find.bySemanticsLabel(l10n.buttonWithPrice(_send, price)),
          findsNothing,
        );
        semantics.dispose();
      });

      testWidgets('should do nothing when tapped', (tester) async {
        // Arrange
        await pump(tester, isSending: true);

        // Act
        await tester.tap(find.text(_sending));
        await tester.pump();

        // Assert
        expect(taps, 0);
      });
    });

    for (final (name, uploaded, sending) in [
      ('off', false, false),
      ('on', true, false),
      ('sending', true, true),
    ]) {
      testWidgets('should not overflow at 130 % font on 360 wide when $name', (
        tester,
      ) async {
        // Act
        await pump(
          tester,
          isPictureUploaded: uploaded,
          isSending: sending,
          textScale: 1.3,
        );

        // Assert
        expect(tester.takeException(), isNull);
      });
    }
  });
}
