import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_radio_card.dart';

void main() {
  const colors = HikaColors.light;
  const title = 'كاش';
  const subtitle = 'الدفع للمندوب عند الاستلام';

  void noop() {}

  Future<void> pump(WidgetTester tester, HikaRadioCard card) =>
      tester.pumpWidget(
        MaterialApp(
          theme: HikaTheme.light(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Center(child: SizedBox(width: 320, child: card)),
          ),
        ),
      );

  Iterable<Container> containers(WidgetTester tester) =>
      tester.widgetList<Container>(
        find.descendant(
          of: find.byType(HikaRadioCard),
          matching: find.byType(Container),
        ),
      );

  // Containers in build order: card, radio ring, then dot / icon circle.
  BoxDecoration card(WidgetTester tester) =>
      containers(tester).first.decoration! as BoxDecoration;

  BoxDecoration ring(WidgetTester tester) =>
      containers(tester).elementAt(1).decoration! as BoxDecoration;

  // The dot is the only 10 px container.
  Finder dot() => find.descendant(
    of: find.byType(HikaRadioCard),
    matching: find.byWidgetPredicate(
      (w) =>
          w is Container &&
          w.constraints == BoxConstraints.tight(const Size.square(10)),
    ),
  );

  group('HikaRadioCard', () {
    testWidgets('should show ring and dot when selected', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaRadioCard(title: title, selected: true, onTap: noop),
      );

      // Assert
      expect(ring(tester).border, Border.all(color: colors.primary, width: 2));
      expect(dot(), findsOneWidget);
      final dotBox =
          tester.widget<Container>(dot()).decoration! as BoxDecoration;
      expect(dotBox.color, colors.primary);
    });

    testWidgets('should show borderInput ring without dot when not selected', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaRadioCard(title: title, selected: false, onTap: noop),
      );

      // Assert
      expect(
        ring(tester).border,
        Border.all(color: colors.borderInput, width: 2),
      );
      expect(dot(), findsNothing);
    });

    testWidgets('should use 1.5 primary border when selected', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaRadioCard(title: title, selected: true, onTap: noop),
      );

      // Assert
      expect(
        card(tester).border,
        Border.all(color: colors.primary, width: 1.5),
      );
    });

    testWidgets('should use 1 borderStrong border when not selected', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaRadioCard(title: title, selected: false, onTap: noop),
      );

      // Assert
      expect(card(tester).border, Border.all(color: colors.borderStrong));
    });

    testWidgets('should show icon in a 40 circle when icon is given', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaRadioCard(
          title: title,
          icon: HikaIcons.cash,
          selected: false,
          onTap: noop,
        ),
      );

      // Assert
      final icon = find.byType(HikaIcon);
      expect(tester.widget<HikaIcon>(icon).size, 22);
      final circle = find.ancestor(of: icon, matching: find.byType(Container));
      expect(tester.getSize(circle.first), const Size.square(40));
      final box =
          tester.widget<Container>(circle.first).decoration! as BoxDecoration;
      expect(box.color, colors.surfaceMuted);
      expect(box.shape, BoxShape.circle);
    });

    testWidgets('should show no icon when icon is null', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaRadioCard(title: title, selected: false, onTap: noop),
      );

      // Assert
      expect(find.byType(HikaIcon), findsNothing);
    });

    testWidgets('should call onTap when tapped', (tester) async {
      // Arrange
      var taps = 0;
      await pump(
        tester,
        HikaRadioCard(title: title, selected: false, onTap: () => taps++),
      );

      // Act
      await tester.tap(find.text(title));

      // Assert
      expect(taps, 1);
    });

    testWidgets('should expose checked and mutually exclusive semantics', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(
        tester,
        HikaRadioCard(
          title: title,
          subtitle: subtitle,
          selected: true,
          onTap: noop,
        ),
      );

      // Assert
      expect(
        tester.getSemantics(find.byType(HikaRadioCard)),
        isSemantics(
          label: '$title\n$subtitle',
          isButton: true,
          hasCheckedState: true,
          isChecked: true,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('should ignore taps and read as disabled and not selected '
        'when onTap is null', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();
      await pump(
        tester,
        const HikaRadioCard(title: title, selected: false, onTap: null),
      );

      // Act
      await tester.tap(find.text(title));
      await tester.pump();

      // Assert
      expect(
        tester.getSemantics(find.byType(HikaRadioCard)),
        isSemantics(
          hasEnabledState: true,
          isEnabled: false,
          hasCheckedState: true,
          isChecked: false,
          hasTapAction: false,
        ),
      );
      semantics.dispose();
    });

    testWidgets('should use textDisabled text and icon and pale ring and '
        'border when onTap is null', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        const HikaRadioCard(
          title: title,
          subtitle: subtitle,
          icon: HikaIcons.cash,
          selected: false,
          onTap: null,
        ),
      );

      // Assert
      expect(
        tester.widget<Text>(find.text(title)).style!.color,
        colors.textDisabled,
      );
      expect(
        tester.widget<Text>(find.text(subtitle)).style!.color,
        colors.textDisabled,
      );
      expect(
        tester.widget<HikaIcon>(find.byType(HikaIcon)).color,
        colors.textDisabled,
      );
      expect(ring(tester).border, Border.all(color: colors.border, width: 2));
      expect(card(tester).border, Border.all(color: colors.border));
    });
  });
}
