import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_fonts.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/features/offers/presentation/widgets/offer_ticket.dart';

void main() {
  const colors = HikaColors.light;
  const bodyKey = Key('body');
  const footerKey = Key('footer');
  const width = 328.0;
  const height = 124.0;

  Future<void> pump(
    WidgetTester tester, {
    String value = '20%',
    double bodyHeight = 40,
    Widget? footer,
    TextDirection direction = TextDirection.rtl,
    double textScale = 1,
    bool highlighted = false,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Directionality(
          textDirection: direction,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: OfferTicket(
                value: value,
                unit: 'خصم',
                body: SizedBox(
                  key: bodyKey,
                  height: bodyHeight,
                  child: const Text('على كل الطلب'),
                ),
                footer: footer,
                highlighted: highlighted,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Finder ticketPaint() => find.descendant(
    of: find.byType(OfferTicket),
    matching: find.byType(CustomPaint),
  );

  Size ticketSize(WidgetTester tester) =>
      tester.getSize(find.byType(OfferTicket));

  group('OfferTicket', () {
    testWidgets('should be 124 high when the body is short', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(ticketSize(tester), const Size(width, height));
    });

    testWidgets('should grow with the body', (tester) async {
      // Arrange + Act
      await pump(tester, bodyHeight: 200);

      // Assert: 14 above and below.
      expect(ticketSize(tester).height, 228);
    });

    testWidgets('should put the stub on the left in RTL', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert: 16 on the start side, 14 before the 88 stub.
      final body = tester.getRect(find.byKey(bodyKey));
      expect((body.left, body.right), (88 + 14, width - 16));
      expect(tester.getCenter(find.text('20%')), const Offset(44, 52));
    });

    testWidgets('should put the stub on the right in LTR', (tester) async {
      // Arrange + Act
      await pump(tester, direction: TextDirection.ltr);

      // Assert
      final body = tester.getRect(find.byKey(bodyKey));
      expect((body.left, body.right), (16, width - 88 - 14));
      expect(tester.getCenter(find.text('20%')).dx, width - 44);
    });

    testWidgets('should cut a notch at both ends of the perforation', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester);

      // Assert: the 18 px notches are centered on x 87, the card corners are 16.
      expect(
        ticketPaint(),
        paints..path(
          color: colors.surface,
          includes: const [
            Offset(87, 10),
            Offset(87, height - 10),
            Offset(77, 2),
            Offset(97, 2),
            Offset(200, 60),
          ],
          excludes: const [
            Offset(87, 8),
            Offset(87, height - 8),
            Offset(80, 2),
            Offset(94, 2),
            Offset(2, 2),
            Offset(width - 2, height - 2),
          ],
        ),
      );
    });

    testWidgets('should fill only the 88 stub in primary', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(
        ticketPaint(),
        paints
          ..path(color: colors.surface)
          ..path(
            color: colors.primary,
            includes: const [Offset(1, 60), Offset(87, 60)],
            excludes: const [Offset(89, 60), Offset(87, 8), Offset(2, 2)],
          ),
      );
    });

    testWidgets('should draw the dashed perforation then the border', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(
        ticketPaint(),
        paints
          ..path(color: colors.surface)
          ..path(color: colors.primary)
          ..path(
            color: colors.border,
            style: PaintingStyle.stroke,
            strokeWidth: 2,
          )
          ..path(
            color: colors.border,
            style: PaintingStyle.stroke,
            strokeWidth: 1,
          ),
      );
    });

    testWidgets('should draw a 2 px green border when highlighted, with the '
        'perforation as is', (tester) async {
      // Arrange: from the plain ticket, so it has to repaint.
      await pump(tester);

      // Act
      await pump(tester, highlighted: true);

      // Assert
      expect(
        ticketPaint(),
        paints
          ..path(color: colors.surface)
          ..path(color: colors.primary)
          ..path(color: colors.border, strokeWidth: 2)
          ..path(
            color: colors.positiveDeep,
            style: PaintingStyle.stroke,
            strokeWidth: 2,
          ),
      );
    });

    testWidgets('should show the value in 30 Baloo on the stub', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      final style = tester.widget<Text>(find.text('20%')).style!;
      expect(style.fontFamily, HikaFonts.baloo);
      expect(style.fontSize, 30);
      expect(style.color, colors.onPrimary);
    });

    testWidgets('should keep a long value inside the stub at 130 % font', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, value: '1500', textScale: 1.3);

      // Assert
      final value = tester.getRect(find.text('1500'));
      expect(value.left, greaterThanOrEqualTo(8));
      expect(value.right, lessThanOrEqualTo(80));
      expect(tester.takeException(), isNull);
    });

    testWidgets('should hide the stub from screen readers', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester);

      // Assert
      expect(find.bySemanticsLabel('على كل الطلب'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('20%|خصم')), findsNothing);
      semantics.dispose();
    });

    testWidgets('should give the footer a 48 row near the bottom edge', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        bodyHeight: 100,
        footer: const SizedBox(key: footerKey),
      );

      // Assert: 2 under the body, 8 above the bottom edge.
      final footer = tester.getRect(find.byKey(footerKey));
      expect(footer.height, 48);
      expect(footer.top, tester.getRect(find.byKey(bodyKey)).bottom + 2);
      expect(ticketSize(tester).height, footer.bottom + 8);
    });
  });
}
