import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_check_row.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';

void main() {
  const colors = HikaColors.light;
  const title = 'بطاطس بالجبن';
  const price = '+45 ج.م';
  const reason = 'نفد اليوم';

  void noop(bool _) {}

  Future<void> pump(WidgetTester tester, HikaCheckRow row) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Center(child: SizedBox(width: 320, child: row)),
      ),
    ),
  );

  Finder check() =>
      find.byWidgetPredicate((w) => w is HikaIcon && w.icon == HikaIcons.check);

  // Row background first, then the 24 box.
  BoxDecoration rowDecoration(WidgetTester tester) =>
      tester
              .widgetList<Container>(
                find.descendant(
                  of: find.byType(HikaCheckRow),
                  matching: find.byType(Container),
                ),
              )
              .first
              .decoration!
          as BoxDecoration;

  BoxDecoration boxDecoration(WidgetTester tester) =>
      tester
              .widgetList<Container>(
                find.descendant(
                  of: find.byType(HikaCheckRow),
                  matching: find.byType(Container),
                ),
              )
              .last
              .decoration!
          as BoxDecoration;

  group('HikaCheckRow', () {
    testWidgets(
      'should call onChanged with true when unchecked row is tapped',
      (tester) async {
        // Arrange
        final values = <bool>[];
        await pump(
          tester,
          HikaCheckRow(
            title: title,
            trailing: price,
            value: false,
            onChanged: values.add,
          ),
        );

        // Act
        await tester.tap(find.text(title));

        // Assert
        expect(values, [true]);
      },
    );

    testWidgets(
      'should call onChanged with false when checked row is tapped at its edge',
      (tester) async {
        // Arrange
        final values = <bool>[];
        await pump(
          tester,
          HikaCheckRow(
            title: title,
            trailing: price,
            value: true,
            onChanged: values.add,
          ),
        );

        // Act: the padding corner, away from box, title and price.
        await tester.tapAt(
          tester.getTopLeft(find.byType(HikaCheckRow)) + const Offset(4, 4),
        );

        // Assert
        expect(values, [false]);
      },
    );

    testWidgets('should show check in a primary box when checked', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaCheckRow(title: title, value: true, onChanged: noop),
      );

      // Assert
      expect(check(), findsOneWidget);
      expect(tester.widget<HikaIcon>(check()).color, colors.onPrimary);
      expect(boxDecoration(tester).color, colors.primary);
      final style = tester.widget<Text>(find.text(title)).style!;
      expect(style.fontWeight, FontWeight.w500);
    });

    testWidgets('should show empty outlined box when unchecked', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaCheckRow(title: title, value: false, onChanged: noop),
      );

      // Assert
      expect(check(), findsNothing);
      final box = boxDecoration(tester);
      expect(box.color, colors.surface);
      expect(box.border, Border.all(color: colors.borderInput, width: 1.5));
    });

    testWidgets('should use pressed bg when pointer is down', (tester) async {
      // Arrange
      await pump(
        tester,
        HikaCheckRow(title: title, value: false, onChanged: noop),
      );

      // Act
      final gesture = await tester.startGesture(
        tester.getCenter(find.text(title)),
      );
      await tester.pump();

      // Assert
      expect(rowDecoration(tester).color, colors.surfaceMuted);
      await gesture.up();
    });

    testWidgets(
      'should show reason and disabled colors when onChanged is null',
      (tester) async {
        // Arrange + Act
        await pump(
          tester,
          const HikaCheckRow(
            title: title,
            trailing: price,
            value: false,
            onChanged: null,
            unavailableReason: reason,
          ),
        );

        // Assert
        expect(find.text(reason), findsOneWidget);
        expect(
          tester.widget<Text>(find.text(title)).style!.color,
          colors.textDisabled,
        );
        expect(
          tester.widget<Text>(find.text(price)).style!.color,
          colors.textDisabled,
        );
        final box = boxDecoration(tester);
        expect(box.color, colors.surfaceMuted);
        expect(box.border, Border.all(color: colors.border, width: 1.5));
      },
    );

    testWidgets('should hide reason when onChanged is given', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaCheckRow(
          title: title,
          value: false,
          onChanged: noop,
          unavailableReason: reason,
        ),
      );

      // Assert
      expect(find.text(reason), findsNothing);
    });

    testWidgets('should be at least 56 high', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaCheckRow(title: title, value: false, onChanged: noop),
      );

      // Assert
      expect(tester.getSize(find.byType(HikaCheckRow)).height, 56);
    });

    testWidgets('should expose checked semantics with title and price', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(
        tester,
        HikaCheckRow(
          title: title,
          trailing: price,
          value: true,
          onChanged: noop,
        ),
      );

      // Assert: pick-many, so not in a mutually exclusive group.
      expect(
        tester.getSemantics(find.byType(HikaCheckRow)),
        isSemantics(
          label: '$title\n$price',
          isButton: true,
          hasCheckedState: true,
          isChecked: true,
          isInMutuallyExclusiveGroup: false,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });
  });
}
