import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_switch.dart';

void main() {
  const colors = HikaColors.light;
  const title = 'استخدام الرصيد';
  const subtitle = 'سيخصم 17 ج.م من الإجمالي';

  const on = {WidgetState.selected};
  const off = <WidgetState>{};
  const disabledOff = {WidgetState.disabled};

  void noop(bool _) {}

  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      // Material Switch needs a Material ancestor (screens have a Scaffold).
      home: Scaffold(
        body: Directionality(
          textDirection: TextDirection.rtl,
          child: Center(child: SizedBox(width: 320, child: child)),
        ),
      ),
    ),
  );

  Switch material(WidgetTester tester) =>
      tester.widget<Switch>(find.byType(Switch));

  group('HikaSwitch', () {
    testWidgets('should use primary track when on', (tester) async {
      // Arrange + Act
      await pump(tester, HikaSwitch(value: true, onChanged: noop));

      // Assert
      final s = material(tester);
      expect(s.trackColor!.resolve(on), colors.primary);
      expect(s.thumbColor!.resolve(on), colors.onPrimary);
    });

    testWidgets('should use positive track when positive and on', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, HikaSwitch.positive(value: true, onChanged: noop));

      // Assert
      expect(material(tester).trackColor!.resolve(on), colors.positive);
    });

    testWidgets('should use 1.5 borderStrong outline when off', (tester) async {
      // Arrange + Act
      await pump(tester, HikaSwitch(value: false, onChanged: noop));

      // Assert
      final s = material(tester);
      expect(s.trackColor!.resolve(off), colors.surfaceMuted);
      expect(s.trackOutlineColor!.resolve(off), colors.borderStrong);
      expect(s.trackOutlineWidth!.resolve(off), 1.5);
      expect(s.thumbColor!.resolve(off), colors.textSecondary);
    });

    testWidgets(
      'should use border outline and borderStrong thumb when disabled',
      (tester) async {
        // Arrange + Act
        await pump(tester, const HikaSwitch(value: false, onChanged: null));

        // Assert
        final s = material(tester);
        expect(s.trackOutlineColor!.resolve(disabledOff), colors.border);
        expect(s.thumbColor!.resolve(disabledOff), colors.borderStrong);
      },
    );

    testWidgets(
      'should use textDisabled thumb on muted track when disabled and on',
      (tester) async {
        // Arrange
        const disabledOn = {WidgetState.disabled, WidgetState.selected};

        // Act
        await pump(tester, const HikaSwitch(value: true, onChanged: null));

        // Assert
        final s = material(tester);
        expect(s.thumbColor!.resolve(disabledOn), colors.textDisabled);
        expect(s.trackColor!.resolve(disabledOn), colors.surfaceMuted);
        expect(s.trackOutlineColor!.resolve(disabledOn), colors.border);
      },
    );
  });

  group('HikaSwitchRow', () {
    testWidgets('should toggle when the row is tapped anywhere', (
      tester,
    ) async {
      // Arrange
      final values = <bool>[];
      await pump(
        tester,
        HikaSwitchRow(title: title, value: false, onChanged: values.add),
      );

      // Act: the title, away from the switch.
      await tester.tap(find.text(title));

      // Assert
      expect(values, [true]);
    });

    testWidgets('should toggle once when the switch itself is tapped', (
      tester,
    ) async {
      // Arrange
      final values = <bool>[];
      await pump(
        tester,
        HikaSwitchRow(title: title, value: true, onChanged: values.add),
      );

      // Act
      await tester.tap(find.byType(Switch));

      // Assert
      expect(values, [false]);
    });

    testWidgets('should disable switch and title when onChanged is null', (
      tester,
    ) async {
      // Arrange
      await pump(
        tester,
        const HikaSwitchRow(title: title, value: false, onChanged: null),
      );

      // Act
      await tester.tap(find.text(title));

      // Assert
      expect(material(tester).onChanged, isNull);
      expect(
        tester.widget<Text>(find.text(title)).style!.color,
        colors.textDisabled,
      );
    });

    testWidgets('should color subtitle positiveDeep when positive and on', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaSwitchRow(
          title: title,
          subtitle: subtitle,
          value: true,
          positive: true,
          onChanged: noop,
        ),
      );

      // Assert
      expect(
        tester.widget<Text>(find.text(subtitle)).style!.color,
        colors.positiveDeep,
      );
      expect(material(tester).trackColor!.resolve(on), colors.positive);
    });

    testWidgets('should color subtitle textSecondary when positive and off', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaSwitchRow(
          title: title,
          subtitle: subtitle,
          value: false,
          positive: true,
          onChanged: noop,
        ),
      );

      // Assert
      expect(
        tester.widget<Text>(find.text(subtitle)).style!.color,
        colors.textSecondary,
      );
    });

    testWidgets(
      'should color subtitle textSecondary when not positive and on',
      (tester) async {
        // Arrange + Act
        await pump(
          tester,
          HikaSwitchRow(
            title: title,
            subtitle: subtitle,
            value: true,
            onChanged: noop,
          ),
        );

        // Assert
        expect(
          tester.widget<Text>(find.text(subtitle)).style!.color,
          colors.textSecondary,
        );
      },
    );

    testWidgets('should be at least 56 high', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaSwitchRow(title: title, value: false, onChanged: noop),
      );

      // Assert
      expect(tester.getSize(find.byType(HikaSwitchRow)).height, 56);
    });

    testWidgets('should expose toggled semantics with title', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(
        tester,
        HikaSwitchRow(
          title: title,
          subtitle: subtitle,
          value: true,
          onChanged: noop,
        ),
      );

      // Assert: one node for the whole row.
      expect(
        tester.getSemantics(find.text(title)),
        isSemantics(
          label: '$title\n$subtitle',
          hasToggledState: true,
          isToggled: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
          isFocusable: true,
          hasFocusAction: true,
        ),
      );
      semantics.dispose();
    });

    group('with a detail line', () {
      const balance = 'رصيدك 100 ج.م';
      const detail = 'سيخصم 60 ج.م ويتبقى 40 ج.م';

      HikaSwitchRow row({
        required bool value,
        bool positive = true,
        bool enabled = true,
      }) => HikaSwitchRow(
        title: title,
        subtitle: balance,
        detail: detail,
        value: value,
        positive: positive,
        onChanged: enabled ? noop : null,
      );

      Color? colorOf(WidgetTester tester, String text) =>
          tester.widget<Text>(find.text(text)).style!.color;

      testWidgets('should show detail under subtitle in the same text style '
          'when both are given', (tester) async {
        // Arrange + Act
        await pump(tester, row(value: false));

        // Assert
        expect(
          tester.getTopLeft(find.text(detail)).dy,
          tester.getBottomLeft(find.text(balance)).dy,
        );
        expect(
          tester.widget<Text>(find.text(detail)).style,
          tester.widget<Text>(find.text(balance)).style,
        );
      });

      testWidgets(
        'should color only the last line positiveDeep when positive and on',
        (tester) async {
          // Arrange + Act
          await pump(tester, row(value: true));

          // Assert
          expect(colorOf(tester, balance), colors.textSecondary);
          expect(colorOf(tester, detail), colors.positiveDeep);
        },
      );

      testWidgets(
        'should color both lines textSecondary when positive and off',
        (tester) async {
          // Arrange + Act
          await pump(tester, row(value: false));

          // Assert
          expect(colorOf(tester, balance), colors.textSecondary);
          expect(colorOf(tester, detail), colors.textSecondary);
        },
      );

      testWidgets(
        'should color both lines textSecondary when not positive and on',
        (tester) async {
          // Arrange + Act
          await pump(tester, row(value: true, positive: false));

          // Assert
          expect(colorOf(tester, balance), colors.textSecondary);
          expect(colorOf(tester, detail), colors.textSecondary);
        },
      );

      for (final value in [false, true]) {
        final state = value ? 'on' : 'off';

        testWidgets(
          'should color both lines textSecondary when disabled and $state',
          (tester) async {
            // Arrange + Act
            await pump(tester, row(value: value, enabled: false));

            // Assert
            expect(colorOf(tester, balance), colors.textSecondary);
            expect(colorOf(tester, detail), colors.textSecondary);
          },
        );

        testWidgets(
          'should color title textDisabled when disabled and $state',
          (tester) async {
            // Arrange + Act
            await pump(tester, row(value: value, enabled: false));

            // Assert
            expect(colorOf(tester, title), colors.textDisabled);
          },
        );
      }

      testWidgets('should read both lines in one toggle node when detail is '
          'given', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, row(value: true));

        // Assert
        expect(
          tester.getSemantics(find.text(title)),
          isSemantics(
            label: '$title\n$balance\n$detail',
            hasToggledState: true,
            isToggled: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
            isFocusable: true,
            hasFocusAction: true,
          ),
        );
        semantics.dispose();
      });

      testWidgets('should not overflow when the font is 130 % on a 360 wide '
          'screen', (tester) async {
        // Arrange
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        // Act
        await pump(tester, row(value: true));

        // Assert
        expect(tester.takeException(), isNull);
      });
    });
  });
}
