import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/widgets/card_row.dart';

const _low = Key('low');
const _high = Key('high');
const _last = Key('last');

void main() {
  /// Three 200 wide cards, 50, 90 and 50 high, on a 375 wide screen.
  Future<void> pump(WidgetTester tester, {bool equalHeight = false}) {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Widget card(Key key, double height) => ConstrainedBox(
      key: key,
      constraints: BoxConstraints(minHeight: height),
      child: const SizedBox(width: 200),
    );
    return tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: Align(
          alignment: Alignment.topCenter,
          child: CardRow(
            equalHeight: equalHeight,
            children: [card(_low, 50), card(_high, 90), card(_last, 50)],
          ),
        ),
      ),
    );
  }

  Rect rectOf(WidgetTester tester, Key key) => tester.getRect(find.byKey(key));

  group('CardRow', () {
    testWidgets('should start at the right margin with 12 between the cards', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(rectOf(tester, _low).right, 375 - 16);
      expect(rectOf(tester, _low).left - rectOf(tester, _high).right, 12);
    });

    testWidgets('should keep the margin after the last card when scrolled to '
        'the end', (tester) async {
      // Arrange
      await pump(tester);

      // Act
      await tester.drag(find.byType(CardRow), const Offset(1000, 0));
      await tester.pumpAndSettle();

      // Assert
      expect(rectOf(tester, _last).left, 16);
    });

    testWidgets('should keep each card at its own height by default', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(rectOf(tester, _low).height, 50);
      expect(rectOf(tester, _high).height, 90);
    });

    testWidgets('should make the cards as high as the tallest one when '
        'equalHeight is set', (tester) async {
      // Arrange + Act
      await pump(tester, equalHeight: true);

      // Assert
      expect(rectOf(tester, _low).height, 90);
      expect(rectOf(tester, _high).height, 90);
    });
  });
}
