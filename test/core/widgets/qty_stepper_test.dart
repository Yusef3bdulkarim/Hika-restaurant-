import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_pressable.dart';
import 'package:hika_app/core/widgets/qty_stepper.dart';

void main() {
  const colors = HikaColors.light;

  void noop() {}

  Future<void> pump(WidgetTester tester, QtyStepper stepper) =>
      tester.pumpWidget(
        MaterialApp(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Center(child: stepper),
        ),
      );

  Finder icon(HikaIcons value) =>
      find.byWidgetPredicate((w) => w is HikaIcon && w.icon == value);

  Finder button(HikaIcons value) =>
      find.ancestor(of: icon(value), matching: find.byType(HikaPressable));

  Finder pill() => find
      .descendant(
        of: find.byType(QtyStepper),
        matching: find.byType(DecoratedBox),
      )
      .first;

  group('QtyStepper', () {
    testWidgets(
      'should show trash in errorFg and call onRemove when quantity is 1 and removable',
      (tester) async {
        // Arrange
        var removes = 0;
        await pump(
          tester,
          QtyStepper.compact(
            quantity: 1,
            onIncrement: noop,
            onDecrement: noop,
            onRemove: () => removes++,
          ),
        );

        // Act
        await tester.tap(button(HikaIcons.trash));

        // Assert
        expect(icon(HikaIcons.minus), findsNothing);
        expect(
          tester.widget<HikaIcon>(icon(HikaIcons.trash)).color,
          colors.errorFg,
        );
        expect(removes, 1);
      },
    );

    testWidgets('should disable minus when quantity is 1 and not removable', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        QtyStepper.compact(quantity: 1, onIncrement: noop, onDecrement: noop),
      );

      // Assert
      expect(icon(HikaIcons.trash), findsNothing);
      expect(
        tester.widget<HikaPressable>(button(HikaIcons.minus)).onTap,
        isNull,
      );
      expect(
        tester.widget<HikaIcon>(icon(HikaIcons.minus)).color,
        colors.textDisabled,
      );
    });

    testWidgets('should call onDecrement when quantity is above 1', (
      tester,
    ) async {
      // Arrange
      var decrements = 0;
      await pump(
        tester,
        QtyStepper.compact(
          quantity: 2,
          onIncrement: noop,
          onDecrement: () => decrements++,
          onRemove: noop,
        ),
      );

      // Act
      await tester.tap(button(HikaIcons.minus));

      // Assert
      expect(decrements, 1);
    });

    testWidgets('should call onIncrement when plus is tapped', (tester) async {
      // Arrange
      var increments = 0;
      await pump(
        tester,
        QtyStepper.compact(
          quantity: 2,
          onIncrement: () => increments++,
          onDecrement: noop,
        ),
      );

      // Act
      await tester.tap(button(HikaIcons.plus));

      // Assert
      expect(increments, 1);
    });

    testWidgets('should disable plus when onIncrement is null', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        QtyStepper.compact(quantity: 2, onIncrement: null, onDecrement: noop),
      );

      // Assert
      expect(
        tester.widget<HikaPressable>(button(HikaIcons.plus)).onTap,
        isNull,
      );
      expect(
        tester.widget<HikaIcon>(icon(HikaIcons.plus)).color,
        colors.textDisabled,
      );
    });

    testWidgets(
      'should call onMaxTap when plus is tapped and onIncrement is null',
      (tester) async {
        // Arrange
        var maxTaps = 0;
        await pump(
          tester,
          QtyStepper.compact(
            quantity: 20,
            onIncrement: null,
            onDecrement: noop,
            onMaxTap: () => maxTaps++,
          ),
        );

        // Act
        await tester.tap(button(HikaIcons.plus));

        // Assert
        expect(maxTaps, 1);
      },
    );

    testWidgets('should draw plus as off when only onMaxTap is given', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        QtyStepper.compact(
          quantity: 20,
          onIncrement: null,
          onDecrement: noop,
          onMaxTap: noop,
        ),
      );

      // Assert
      expect(
        tester.widget<HikaIcon>(icon(HikaIcons.plus)).color,
        colors.textDisabled,
      );
    });

    testWidgets('should ignore onMaxTap when onIncrement is given', (
      tester,
    ) async {
      // Arrange
      var maxTaps = 0;
      await pump(
        tester,
        QtyStepper.compact(
          quantity: 2,
          onIncrement: noop,
          onDecrement: noop,
          onMaxTap: () => maxTaps++,
        ),
      );

      // Act
      await tester.tap(button(HikaIcons.plus));

      // Assert
      expect(maxTaps, 0);
    });

    testWidgets(
      'should give each button a 40 x 48 touch area while the pill is 40',
      (tester) async {
        // Arrange + Act
        await pump(
          tester,
          QtyStepper.compact(quantity: 2, onIncrement: noop, onDecrement: noop),
        );

        // Assert
        expect(tester.getSize(button(HikaIcons.plus)), const Size(40, 48));
        expect(tester.getSize(button(HikaIcons.minus)), const Size(40, 48));
        expect(tester.getSize(pill()).height, 40);
      },
    );

    testWidgets('should be 52 high when large', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        QtyStepper.large(quantity: 2, onIncrement: noop, onDecrement: noop),
      );

      // Assert
      expect(tester.getSize(find.byType(QtyStepper)).height, 52);
      expect(tester.getSize(pill()).height, 52);
      expect(tester.getSize(button(HikaIcons.plus)).width, 44);
    });

    testWidgets('should mark count as live region with «الكمية n»', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(
        tester,
        QtyStepper.compact(quantity: 3, onIncrement: noop, onDecrement: noop),
      );

      // Assert
      expect(
        tester.getSemantics(find.text('3')),
        isSemantics(label: 'الكمية 3', isLiveRegion: true),
      );
      semantics.dispose();
    });

    testWidgets('should put plus on the right in RTL', (tester) async {
      // Arrange + Act (the app is forced to `ar`, so RTL)
      await pump(
        tester,
        QtyStepper.compact(quantity: 2, onIncrement: noop, onDecrement: noop),
      );

      // Assert
      expect(
        tester.getCenter(button(HikaIcons.plus)).dx,
        greaterThan(tester.getCenter(button(HikaIcons.minus)).dx),
      );
    });
  });
}
