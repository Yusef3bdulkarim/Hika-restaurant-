import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_link_button.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_section_title.dart';

const _title = 'عروض وأكواد';
const _link = 'كل العروض';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    double topPadding = CartSectionTitle.gap,
    VoidCallback? onLink,
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
            child: Scaffold(
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CartSectionTitle(
                    _title,
                    topPadding: topPadding,
                    link: onLink == null ? null : (label: _link, onTap: onLink),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  group('CartSectionTitle', () {
    testWidgets('should be read as a header when shown', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(
        tester.getSemantics(find.text(_title)),
        isSemantics(label: _title, isHeader: true),
      );
    });

    testWidgets('should have no link when none is given', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(find.byType(HikaLinkButton), findsNothing);
      expect(tester.getSize(find.byType(CartSectionTitle)).height, 54);
    });

    testWidgets('should call back when the link is tapped', (tester) async {
      // Arrange
      var taps = 0;
      await pump(tester, onLink: () => taps++);

      // Act
      await tester.tap(find.text(_link));

      // Assert
      expect(taps, 1);
    });

    testWidgets('should end the link at the screen margin when shown', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, onLink: () {});

      // Assert: right to left, so the end is the left side.
      expect(tester.getRect(find.text(_title)).right, 360 - 16);
      expect(tester.getRect(find.text(_link)).left, 16);
    });

    testWidgets('should keep a 48 tap area for the link when the top is '
        'smaller', (tester) async {
      // Arrange + Act
      await pump(tester, topPadding: 12, onLink: () {});

      // Assert
      expect(tester.getSize(find.byType(HikaLinkButton)).height, 48);
    });

    testWidgets('should fit the title and the link when the font is 130 %', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, onLink: () {}, textScale: 1.3);

      // Assert: an overflow would fail the test by itself.
      expect(
        tester.getRect(find.text(_title)).left,
        greaterThan(tester.getRect(find.text(_link)).right),
      );
    });
  });
}
