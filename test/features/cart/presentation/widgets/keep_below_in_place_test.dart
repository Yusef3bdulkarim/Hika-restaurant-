import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/presentation/widgets/keep_below_in_place.dart';

/// What is on the page: the heights of the lines, the height over them, and
/// whether the page is the visible one.
typedef _Page = ({List<double> lines, double above, bool visible});

const _screen = Size(360, 600);
const _line = 90.0;
const _below = Key('below');

void main() {
  late ScrollController scroll;
  late ValueNotifier<_Page> page;

  /// Two lines at the top of a page that is [tail] longer under them, scrolled
  /// to [offset].
  Future<void> pump(
    WidgetTester tester, {
    List<double> lines = const [_line, _line],
    double tail = 1000,
    double offset = 0,
  }) async {
    tester.view
      ..physicalSize = _screen
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    scroll = ScrollController(initialScrollOffset: offset);
    addTearDown(scroll.dispose);
    page = ValueNotifier((lines: lines, above: 0, visible: true));
    addTearDown(page.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ValueListenableBuilder(
          valueListenable: page,
          builder: (_, page, _) => TickerMode(
            enabled: page.visible,
            child: SingleChildScrollView(
              controller: scroll,
              child: Column(
                children: [
                  SizedBox(height: page.above),
                  KeepBelowInPlace(
                    lineCount: page.lines.length,
                    child: Column(
                      children: [
                        for (final height in page.lines)
                          SizedBox(height: height),
                      ],
                    ),
                  ),
                  const SizedBox(key: _below, height: 20),
                  SizedBox(height: tail),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Changes the page, then draws one frame.
  Future<void> change(
    WidgetTester tester, {
    List<double>? lines,
    double? above,
    bool? visible,
  }) async {
    page.value = (
      lines: lines ?? page.value.lines,
      above: above ?? page.value.above,
      visible: visible ?? page.value.visible,
    );
    await tester.pump();
  }

  double belowTop(WidgetTester tester) =>
      tester.getTopLeft(find.byKey(_below)).dy;

  group('KeepBelowInPlace', () {
    group('a line comes in', () {
      for (final (name, offset) in [
        ('at the top', 0.0),
        ('scrolled', 50.0),
        ('scrolled past the lines', 400.0),
      ]) {
        testWidgets('should keep what is below at the same place on the next '
            'frame when the page is $name', (tester) async {
          // Arrange
          await pump(tester, offset: offset);
          final before = belowTop(tester);

          // Act
          await change(tester, lines: [_line, _line, _line]);

          // Assert
          expect(belowTop(tester), before);
        });
      }

      testWidgets('should scroll by the height of all of them when several '
          'come at once', (tester) async {
        // Arrange
        await pump(tester);

        // Act
        await change(tester, lines: [_line, _line, 60, 70]);

        // Assert
        expect(scroll.offset, 130);
      });

      testWidgets('should keep what is below at the same place when a line '
          'leaves and two come', (tester) async {
        // Arrange
        await pump(tester);
        final before = belowTop(tester);

        // Act
        await change(tester, lines: [_line, 60, 70]);

        // Assert
        expect(belowTop(tester), before);
      });

      testWidgets('should leave out of the scroll what grew over the lines in '
          'the same frame', (tester) async {
        // Arrange
        await pump(tester);

        // Act
        await change(tester, lines: [_line, _line, _line], above: 40);

        // Assert
        expect(scroll.offset, _line);
      });

      testWidgets('should not scroll when the end of the lines is under the '
          'screen', (tester) async {
        // Arrange
        final lines = List.filled(8, _line);
        await pump(tester, lines: lines, offset: 50);

        // Act
        await change(tester, lines: [...lines, _line]);

        // Assert
        expect(scroll.offset, 50);
      });
    });

    group('no line comes in', () {
      testWidgets('should not scroll when the page is built', (tester) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        expect(scroll.offset, 0);
      });

      for (final (name, lines, above) in [
        ('a line is removed', [_line], 0.0),
        ('a line takes the place of another', [_line, 120.0], 0.0),
        ('a line grows', [_line + 40, _line], 0.0),
        ('something grows over the lines', [_line, _line], 40.0),
      ]) {
        testWidgets('should not scroll when $name', (tester) async {
          // Arrange
          await pump(tester, offset: 50);

          // Act
          await change(tester, lines: lines, above: above);

          // Assert
          expect(scroll.offset, 50);
        });
      }

      testWidgets('should not scroll again when a line grows after one came '
          'in', (tester) async {
        // Arrange
        await pump(tester);
        await change(tester, lines: [_line, _line, _line]);

        // Act
        await change(tester, lines: [_line, _line, _line + 40]);

        // Assert
        expect(scroll.offset, _line);
      });
    });

    group('hidden page', () {
      testWidgets('should have the same scroll when it is shown again after a '
          'line came in', (tester) async {
        // Arrange
        await pump(tester, offset: 50);
        await change(tester, visible: false);
        await change(tester, lines: [_line, _line, _line]);

        // Act
        await change(tester, visible: true);

        // Assert
        expect(scroll.offset, 50);
      });

      testWidgets('should have the same scroll when a line comes in with the '
          'frame that shows it', (tester) async {
        // Arrange
        await pump(tester, offset: 50);
        await change(tester, visible: false);

        // Act
        await change(tester, lines: [_line, _line, _line], visible: true);

        // Assert
        expect(scroll.offset, 50);
      });

      testWidgets('should keep what is below at the same place when a line '
          'comes in after it is shown again', (tester) async {
        // Arrange
        await pump(tester);
        await change(tester, visible: false);
        await change(tester, visible: true);
        final before = belowTop(tester);

        // Act
        await change(tester, lines: [_line, _line, _line]);

        // Assert
        expect(belowTop(tester), before);
      });
    });

    group('running scroll', () {
      testWidgets('should leave the scroll to the finger when the page is '
          'dragged', (tester) async {
        // Arrange
        await pump(tester);
        final finger = await tester.startGesture(const Offset(180, 400));
        await finger.moveBy(const Offset(0, -kTouchSlop));
        await finger.moveBy(const Offset(0, -30));
        await tester.pump();
        final before = scroll.offset;

        // Act
        await change(tester, lines: [_line, _line, _line]);

        // Assert
        expect(before, greaterThan(0));
        expect(scroll.offset, before);
        await finger.up();
      });

      testWidgets('should leave the scroll to the fling when the page still '
          'moves', (tester) async {
        // Arrange
        await pump(tester);
        await tester.fling(
          find.byType(SingleChildScrollView),
          const Offset(0, -50),
          1000,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        final before = scroll.offset;

        // Act
        await change(tester, lines: [_line, _line, _line]);

        // Assert
        expect(scroll.position.isScrollingNotifier.value, isTrue);
        expect(scroll.offset, before);
        await tester.pumpAndSettle();
      });
    });

    group('short page', () {
      final platforms = TargetPlatformVariant.mobile();

      testWidgets(
        'should stay at the top when the page still fits the screen',
        (tester) async {
          // Arrange
          await pump(tester, tail: 100);

          // Act
          await change(tester, lines: [_line, _line, _line]);

          // Assert
          expect(scroll.offset, 0);
        },
        variant: platforms,
      );

      testWidgets('should stop at the end of the page when it is too short for '
          'the whole line', (tester) async {
        // Arrange: 200 of content and 370 under it, on a screen of 600.
        await pump(tester, tail: 370);

        // Act
        await change(tester, lines: [_line, _line, _line]);
        final offset = scroll.offset;
        await tester.pumpAndSettle();

        // Assert
        expect((offset, scroll.offset), (60, 60));
      }, variant: platforms);
    });

    testWidgets('should only grow when there is no scroll around it', (
      tester,
    ) async {
      // Arrange
      Widget lines(int count) => Align(
        alignment: Alignment.topCenter,
        child: KeepBelowInPlace(
          lineCount: count,
          child: SizedBox(height: _line * count),
        ),
      );
      await tester.pumpWidget(lines(1));

      // Act
      await tester.pumpWidget(lines(2));

      // Assert
      expect(tester.getSize(find.byType(KeepBelowInPlace)).height, _line * 2);
    });
  });
}
