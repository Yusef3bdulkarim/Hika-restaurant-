import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';

void main() {
  const colors = HikaColors.light;
  const label = 'تأكيد الطلب';
  const reason = 'لم يتم اختيار المنطقة';
  const width = 300.0;

  void noop() {}

  Future<void> pump(WidgetTester tester, HikaButton button) =>
      tester.pumpWidget(
        MaterialApp(
          theme: HikaTheme.light(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Center(
              child: SizedBox(
                width: width,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [button],
                ),
              ),
            ),
          ),
        ),
      );

  Finder body() => find.descendant(
    of: find.byType(HikaButton),
    matching: find.byType(Container),
  );

  ShapeDecoration decoration(WidgetTester tester) =>
      tester.widget<Container>(body()).decoration! as ShapeDecoration;

  Color? labelColor(WidgetTester tester) =>
      tester.widget<Text>(find.text(label)).style!.color;

  BorderSide side(WidgetTester tester) =>
      (decoration(tester).shape as StadiumBorder).side;

  group('HikaButton', () {
    testWidgets('should be 52 high when size is large', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaButton.primary(
          label: label,
          size: HikaButtonSize.large,
          onPressed: noop,
        ),
      );

      // Assert
      expect(tester.getSize(body()).height, 52);
    });

    testWidgets('should be 48 high when size is medium', (tester) async {
      // Arrange + Act
      await pump(tester, HikaButton.primary(label: label, onPressed: noop));

      // Assert
      expect(tester.getSize(body()).height, 48);
    });

    testWidgets('should use primary colors when variant is primary', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, HikaButton.primary(label: label, onPressed: noop));

      // Assert
      expect(
        (decoration(tester).color, labelColor(tester)),
        (colors.primary, colors.onPrimary),
      );
    });

    testWidgets(
      'should use surface and strong border when variant is secondary',
      (tester) async {
        // Arrange + Act
        await pump(tester, HikaButton.secondary(label: label, onPressed: noop));

        // Assert
        expect(
          (decoration(tester).color, side(tester).color, labelColor(tester)),
          (colors.surface, colors.borderStrong, colors.textPrimary),
        );
      },
    );

    testWidgets(
      'should use primaryDeep text on no background when variant is text',
      (tester) async {
        // Arrange + Act
        await pump(tester, HikaButton.text(label: label, onPressed: noop));

        // Assert
        expect(
          (decoration(tester).color, labelColor(tester)),
          (Colors.transparent, colors.primaryDeep),
        );
      },
    );

    testWidgets(
      'should use error text on no background when variant is danger',
      (tester) async {
        // Arrange + Act
        await pump(tester, HikaButton.danger(label: label, onPressed: noop));

        // Assert
        expect(
          (decoration(tester).color, labelColor(tester)),
          (Colors.transparent, colors.errorFg),
        );
      },
    );

    testWidgets('should use pressed background when pointer is down', (
      tester,
    ) async {
      // Arrange
      await pump(tester, HikaButton.primary(label: label, onPressed: noop));

      // Act
      await tester.startGesture(tester.getCenter(body()));
      await tester.pump();

      // Assert
      expect(decoration(tester).color, colors.primaryPressed);
    });

    testWidgets('should use tint background when text variant is pressed', (
      tester,
    ) async {
      // Arrange
      await pump(tester, HikaButton.text(label: label, onPressed: noop));

      // Act
      await tester.startGesture(tester.getCenter(body()));
      await tester.pump();

      // Assert
      expect(decoration(tester).color, colors.primaryTint);
    });

    testWidgets('should use disabled colors when onPressed is null', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        const HikaButton.primary(label: label, onPressed: null),
      );

      // Assert
      expect(
        (decoration(tester).color, labelColor(tester)),
        (colors.surfaceMuted, colors.textDisabled),
      );
    });

    testWidgets('should use the light border when secondary is disabled', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        const HikaButton.secondary(label: label, onPressed: null),
      );

      // Assert
      expect(side(tester).color, colors.border);
    });

    testWidgets(
      'should show reason under the button when disabled with a reason',
      (tester) async {
        // Arrange + Act
        await pump(
          tester,
          const HikaButton.primary(
            label: label,
            onPressed: null,
            disabledReason: reason,
          ),
        );

        // Assert
        expect(
          tester.getTopLeft(find.text(reason)).dy,
          greaterThanOrEqualTo(tester.getBottomLeft(body()).dy),
        );
      },
    );

    testWidgets('should hide reason when button is enabled', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaButton.primary(
          label: label,
          onPressed: noop,
          disabledReason: reason,
        ),
      );

      // Assert
      expect(find.text(reason), findsNothing);
    });

    testWidgets('should read reason once as the button hint when disabled', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(
        tester,
        const HikaButton.primary(
          label: label,
          onPressed: null,
          disabledReason: reason,
        ),
      );

      // Assert
      expect(find.bySemanticsLabel(reason), findsNothing);
      expect(
        tester.getSemantics(find.text(label)),
        matchesSemantics(
          label: label,
          hint: reason,
          isButton: true,
          hasEnabledState: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('should fill the width when variant is primary', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, HikaButton.primary(label: label, onPressed: noop));

      // Assert
      expect(tester.getSize(body()).width, width);
    });

    testWidgets('should hug content when variant is text', (tester) async {
      // Arrange + Act
      await pump(tester, HikaButton.text(label: label, onPressed: noop));

      // Assert
      expect(tester.getSize(body()).width, lessThan(width));
    });

    testWidgets('should show leading icon when danger has an icon', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaButton.danger(label: label, icon: HikaIcons.trash, onPressed: noop),
      );

      // Assert
      final icon = tester.widget<HikaIcon>(find.byType(HikaIcon));
      expect((icon.icon, icon.color), (HikaIcons.trash, colors.errorFg));
    });

    testWidgets('should call onPressed when tapped', (tester) async {
      // Arrange
      var taps = 0;
      await pump(
        tester,
        HikaButton.primary(label: label, onPressed: () => taps++),
      );

      // Act
      await tester.tap(find.byType(HikaButton));

      // Assert
      expect(taps, 1);
    });
  });
}
