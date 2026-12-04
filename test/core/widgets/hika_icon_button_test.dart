import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_icon_button.dart';
import 'package:hika_app/core/widgets/hika_spinner.dart';

void main() {
  const colors = HikaColors.light;
  const label = 'إضافة إلى السلة';

  void noop() {}

  Future<void> pump(
    WidgetTester tester,
    HikaIconButton button, {
    Locale locale = const Locale('ar'),
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: const [Locale('ar'), Locale('en')],
      home: Center(child: button),
    ),
  );

  Finder circle() => find.descendant(
    of: find.byType(HikaIconButton),
    matching: find.byType(Container),
  );

  ShapeDecoration decoration(WidgetTester tester) =>
      tester.widget<Container>(circle()).decoration! as ShapeDecoration;

  Color? iconColor(WidgetTester tester) =>
      tester.widget<HikaIcon>(find.byType(HikaIcon)).color;

  group('HikaIconButton', () {
    testWidgets('should have a 48 touch area', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaIconButton.tint(
          icon: HikaIcons.plus,
          semanticLabel: label,
          onPressed: noop,
        ),
      );

      // Assert
      expect(
        tester.getSize(find.byType(HikaIconButton)),
        const Size.square(48),
      );
    });

    testWidgets('should draw a 40 circle', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaIconButton.tint(
          icon: HikaIcons.plus,
          semanticLabel: label,
          onPressed: noop,
        ),
      );

      // Assert
      expect(tester.getSize(circle()), const Size.square(40));
    });

    testWidgets('should call onPressed when the touch area edge is tapped', (
      tester,
    ) async {
      // Arrange: 2 px inside the 48 area, outside the 40 circle.
      var taps = 0;
      await pump(
        tester,
        HikaIconButton.tint(
          icon: HikaIcons.plus,
          semanticLabel: label,
          onPressed: () => taps++,
        ),
      );

      // Act
      await tester.tapAt(
        tester.getTopLeft(find.byType(HikaIconButton)) + const Offset(2, 24),
      );

      // Assert
      expect(taps, 1);
    });

    testWidgets('should use surface, border and text color when neutral', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaIconButton.neutral(
          icon: HikaIcons.back,
          semanticLabel: 'رجوع',
          onPressed: noop,
        ),
      );

      // Assert
      expect(
        (
          decoration(tester).color,
          (decoration(tester).shape as CircleBorder).side.color,
          iconColor(tester),
        ),
        (colors.surface, colors.border, colors.textPrimary),
      );
    });

    testWidgets('should use tint colors when tint is idle', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaIconButton.tint(
          icon: HikaIcons.plus,
          semanticLabel: label,
          onPressed: noop,
        ),
      );

      // Assert
      expect(
        (decoration(tester).color, iconColor(tester)),
        (colors.primaryTint, colors.primaryDeep),
      );
    });

    testWidgets('should fill primary when tint is pressed', (tester) async {
      // Arrange
      await pump(
        tester,
        HikaIconButton.tint(
          icon: HikaIcons.plus,
          semanticLabel: label,
          onPressed: noop,
        ),
      );

      // Act
      await tester.startGesture(tester.getCenter(circle()));
      await tester.pump();

      // Assert
      expect(
        (decoration(tester).color, iconColor(tester)),
        (colors.primary, colors.onPrimary),
      );
    });

    testWidgets('should use muted surface when neutral is pressed', (
      tester,
    ) async {
      // Arrange
      await pump(
        tester,
        HikaIconButton.neutral(
          icon: HikaIcons.back,
          semanticLabel: 'رجوع',
          onPressed: noop,
        ),
      );

      // Act
      await tester.startGesture(tester.getCenter(circle()));
      await tester.pump();

      // Assert
      expect(decoration(tester).color, colors.surfaceMuted);
    });

    testWidgets('should use disabled colors when onPressed is null', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        const HikaIconButton.tint(
          icon: HikaIcons.plus,
          semanticLabel: label,
          onPressed: null,
        ),
      );

      // Assert
      expect(
        (decoration(tester).color, iconColor(tester)),
        (colors.surfaceMuted, colors.textDisabled),
      );
    });

    testWidgets('should show an 18 spinner instead of the icon when loading', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaIconButton.tint(
          icon: HikaIcons.plus,
          semanticLabel: label,
          onPressed: noop,
          isLoading: true,
        ),
      );

      // Assert
      expect(find.byType(HikaIcon), findsNothing);
      expect(tester.getSize(find.byType(HikaSpinner)), const Size.square(18));
    });

    testWidgets('should not call onPressed when loading', (tester) async {
      // Arrange
      var taps = 0;
      await pump(
        tester,
        HikaIconButton.tint(
          icon: HikaIcons.plus,
          semanticLabel: label,
          onPressed: () => taps++,
          isLoading: true,
        ),
      );

      // Act
      await tester.tap(find.byType(HikaIconButton));

      // Assert
      expect(taps, 0);
    });

    testWidgets('should expose semanticLabel as a button', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(
        tester,
        HikaIconButton.tint(
          icon: HikaIcons.plus,
          semanticLabel: label,
          onPressed: noop,
        ),
      );

      // Assert
      expect(
        tester.getSemantics(find.byType(HikaIconButton)),
        matchesSemantics(
          label: label,
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('should announce label and loading when loading', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(
        tester,
        HikaIconButton.tint(
          icon: HikaIcons.plus,
          semanticLabel: label,
          onPressed: noop,
          isLoading: true,
        ),
      );

      // Assert
      expect(find.bySemanticsLabel('$label جار التحميل'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('should mirror directional icon when direction is LTR', (
      tester,
    ) async {
      // Arrange + Act: the en locale gives LTR.
      await pump(
        tester,
        HikaIconButton.neutral(
          icon: HikaIcons.back,
          semanticLabel: 'back',
          onPressed: noop,
        ),
        locale: const Locale('en'),
      );

      // Assert
      expect(
        find.descendant(
          of: find.byType(HikaIcon),
          matching: find.byType(Transform),
        ),
        findsOneWidget,
      );
    });

    group('bare', () {
      testWidgets('should be 48 × 48 with nothing behind the icon', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          HikaIconButton.bare(
            icon: HikaIcons.back,
            semanticLabel: 'رجوع',
            onPressed: noop,
          ),
        );

        // Assert
        expect(
          tester.getSize(find.byType(HikaIconButton)),
          const Size.square(48),
        );
        expect(circle(), findsNothing);
      });

      testWidgets('should use a 24 textPrimary icon when enabled', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          HikaIconButton.bare(
            icon: HikaIcons.back,
            semanticLabel: 'رجوع',
            onPressed: noop,
          ),
        );

        // Assert
        final icon = tester.widget<HikaIcon>(find.byType(HikaIcon));
        expect((icon.size, icon.color), (24, colors.textPrimary));
      });

      testWidgets('should use a textDisabled icon when onPressed is null', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          const HikaIconButton.bare(
            icon: HikaIcons.close,
            semanticLabel: 'إغلاق',
            onPressed: null,
          ),
        );

        // Assert
        expect(iconColor(tester), colors.textDisabled);
      });

      testWidgets('should call onPressed when tapped', (tester) async {
        // Arrange
        var taps = 0;
        await pump(
          tester,
          HikaIconButton.bare(
            icon: HikaIcons.back,
            semanticLabel: 'رجوع',
            onPressed: () => taps++,
          ),
        );

        // Act
        await tester.tap(find.byType(HikaIconButton));

        // Assert
        expect(taps, 1);
      });
    });
  });
}
