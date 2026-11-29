import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_segmented.dart';

void main() {
  const delivery = 'توصيل';
  const pickup = 'استلام';

  const segments = [
    HikaSegment(value: 'd', label: delivery),
    HikaSegment(value: 'p', label: pickup),
  ];

  void noop(String _) {}

  Future<void> pump(
    WidgetTester tester, {
    required String selected,
    List<HikaSegment<String>> items = segments,
    ValueChanged<String>? onChanged,
    bool disableAnimations = false,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Center(
            child: SizedBox(
              width: 320,
              child: HikaSegmented<String>(
                segments: items,
                selected: selected,
                onChanged: onChanged ?? noop,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  // The thumb is the only FractionallySizedBox.
  double thumbX(WidgetTester tester) =>
      tester.getCenter(find.byType(FractionallySizedBox)).dx;

  double labelX(WidgetTester tester, String label) =>
      tester.getCenter(find.text(label)).dx;

  group('HikaSegmented', () {
    testWidgets('should call onChanged with the tapped value', (tester) async {
      // Arrange
      final values = <String>[];
      await pump(tester, selected: 'd', onChanged: values.add);

      // Act
      await tester.tap(find.text(pickup));

      // Assert
      expect(values, ['p']);
    });

    testWidgets(
      'should not call onChanged when the selected segment is tapped',
      (tester) async {
        // Arrange
        final values = <String>[];
        await pump(tester, selected: 'd', onChanged: values.add);

        // Act
        await tester.tap(find.text(delivery));

        // Assert
        expect(values, isEmpty);
      },
    );

    testWidgets('should move thumb to the selected segment', (tester) async {
      // Arrange
      await pump(tester, selected: 'd');
      expect(thumbX(tester), moreOrLessEquals(labelX(tester, delivery)));

      // Act
      await pump(tester, selected: 'p');
      await tester.pumpAndSettle();

      // Assert
      expect(thumbX(tester), moreOrLessEquals(labelX(tester, pickup)));
    });

    testWidgets('should not animate when animations are disabled', (
      tester,
    ) async {
      // Arrange
      await pump(tester, selected: 'd', disableAnimations: true);

      // Act: one frame, no time passes.
      await pump(tester, selected: 'p', disableAnimations: true);

      // Assert
      expect(thumbX(tester), moreOrLessEquals(labelX(tester, pickup)));
    });

    testWidgets('should put the first segment on the right in RTL', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, selected: 'd');

      // Assert
      expect(labelX(tester, delivery), greaterThan(labelX(tester, pickup)));
    });

    testWidgets('should give each segment equal width and at least 48 touch', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, selected: 'd');

      // Assert: 320 track − 4 + 4 padding = 312, split in 2.
      final buttons = find.descendant(
        of: find
            .descendant(
              of: find.byType(HikaSegmented<String>),
              matching: find.byType(Row),
            )
            .first,
        matching: find.byType(Expanded),
      );
      expect(buttons, findsNWidgets(2));
      for (final size in [
        tester.getSize(buttons.at(0)),
        tester.getSize(buttons.at(1)),
      ]) {
        expect(size.width, 156);
        expect(size.height, greaterThanOrEqualTo(48));
      }
    });

    testWidgets('should expose checked semantics on the selected segment', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, selected: 'd');

      // Assert
      expect(
        tester.getSemantics(find.text(delivery)),
        isSemantics(
          label: delivery,
          isButton: true,
          hasCheckedState: true,
          isChecked: true,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.text(pickup)),
        isSemantics(
          label: pickup,
          isButton: true,
          hasCheckedState: true,
          isChecked: false,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('should put thumb under each of 3 segments', (tester) async {
      // Arrange
      const three = [
        HikaSegment(value: 'a', label: 'اليوم'),
        HikaSegment(value: 'b', label: 'الأسبوع'),
        HikaSegment(value: 'c', label: 'الشهر'),
      ];

      for (final segment in three) {
        // Act
        await pump(
          tester,
          items: three,
          selected: segment.value,
          disableAnimations: true,
        );

        // Assert
        expect(
          thumbX(tester),
          moreOrLessEquals(labelX(tester, segment.label)),
          reason: segment.label,
        );
      }
    });

    testWidgets('should tint the icon like the label when icon is given', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        items: const [
          HikaSegment(value: 'd', label: delivery, icon: HikaIcons.delivery),
          HikaSegment(value: 'p', label: pickup, icon: HikaIcons.branch),
        ],
        selected: 'd',
      );

      // Assert
      HikaIcon icon(HikaIcons value) => tester.widget<HikaIcon>(
        find.byWidgetPredicate((w) => w is HikaIcon && w.icon == value),
      );
      expect(icon(HikaIcons.delivery).size, 20);
      expect(icon(HikaIcons.delivery).color, HikaColors.light.textPrimary);
      expect(icon(HikaIcons.branch).color, HikaColors.light.textSecondary);
    });

    testWidgets('should throw when selected is not a segment value', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, selected: 'x');

      // Assert
      expect(tester.takeException(), isArgumentError);
    });
  });
}
