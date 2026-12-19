import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    TextDirection direction = TextDirection.rtl,
    bool disableAnimations = false,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      // Material Switch needs a Material ancestor (screens have a Scaffold).
      home: Scaffold(
        body: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(disableAnimations: disableAnimations),
            child: Directionality(
              textDirection: direction,
              child: Center(child: SizedBox(width: 320, child: child)),
            ),
          ),
        ),
      ),
    ),
  );

  Switch material(WidgetTester tester) =>
      tester.widget<Switch>(find.byType(Switch));

  // The two boxes of the squared switch, outer first.
  final boxes = find.descendant(
    of: find.byType(HikaSwitch),
    matching: find.byType(DecoratedBox),
  );
  final track = boxes.first;
  final thumb = boxes.last;

  BoxDecoration boxOf(WidgetTester tester, Finder box) =>
      tester.widget<DecoratedBox>(box).decoration as BoxDecoration;

  group('HikaSwitch', () {
    testWidgets('should use primary track when on', (tester) async {
      // Arrange + Act
      await pump(tester, HikaSwitch(value: true, onChanged: noop));

      // Assert
      final s = material(tester);
      expect(s.trackColor!.resolve(on), colors.primary);
      expect(s.thumbColor!.resolve(on), colors.onPrimary);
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

  group('HikaSwitch.positive', () {
    // Centered, so the switch keeps its own size.
    Future<void> pumpSquared(
      WidgetTester tester, {
      required bool value,
      ValueChanged<bool>? onChanged,
      TextDirection direction = TextDirection.rtl,
      bool disableAnimations = false,
    }) => pump(
      tester,
      Center(
        child: HikaSwitch.positive(value: value, onChanged: onChanged),
      ),
      direction: direction,
      disableAnimations: disableAnimations,
    );

    double opacityOf(WidgetTester tester) => tester
        .widget<Opacity>(
          find.descendant(
            of: find.byType(HikaSwitch),
            matching: find.byType(Opacity),
          ),
        )
        .opacity;

    for (final (value, state, color) in [
      (true, 'on', colors.positive),
      (false, 'off', colors.borderInput),
    ]) {
      testWidgets('should use its track color with a white thumb when $state', (
        tester,
      ) async {
        // Arrange + Act
        await pumpSquared(tester, value: value, onChanged: noop);

        // Assert
        expect(
          (boxOf(tester, track).color, boxOf(tester, thumb).color),
          (color, colors.onPrimary),
        );
      });

      testWidgets('should keep its track color, dimmed, when disabled and '
          '$state', (tester) async {
        // Arrange + Act
        await pumpSquared(tester, value: value);

        // Assert
        expect((boxOf(tester, track).color, opacityOf(tester)), (color, 0.35));
      });

      testWidgets('should be read as a switch that is $state when enabled', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pumpSquared(tester, value: value, onChanged: noop);

        // Assert
        expect(
          tester.getSemantics(find.byType(HikaSwitch)),
          isSemantics(
            hasToggledState: true,
            isToggled: value,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
            isFocusable: true,
          ),
        );
        semantics.dispose();
      });

      testWidgets('should call back once with the other state when tapped and '
          '$state', (tester) async {
        // Arrange
        final values = <bool>[];
        await pumpSquared(tester, value: value, onChanged: values.add);

        // Act
        await tester.tap(find.byType(HikaSwitch));

        // Assert
        expect(values, [!value]);
      });
    }

    testWidgets('should not be dimmed when enabled', (tester) async {
      // Arrange + Act
      await pumpSquared(tester, value: false, onChanged: noop);

      // Assert
      expect(opacityOf(tester), 1);
    });

    testWidgets('should do nothing when tapped and disabled', (tester) async {
      // Arrange
      await pumpSquared(tester, value: false);

      // Act
      await tester.tap(find.byType(HikaSwitch));
      await tester.pumpAndSettle();

      // Assert
      expect(
        (tester.takeException(), boxOf(tester, track).color),
        (null, colors.borderInput),
      );
    });

    testWidgets('should be read as a disabled switch when onChanged is null', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pumpSquared(tester, value: false);

      // Assert
      expect(
        tester.getSemantics(find.byType(HikaSwitch)),
        isSemantics(
          hasToggledState: true,
          isToggled: false,
          hasEnabledState: true,
          isEnabled: false,
          hasTapAction: false,
        ),
      );
      semantics.dispose();
    });

    testWidgets('should draw a 48 x 28 track with radius 7 when shown', (
      tester,
    ) async {
      // Arrange + Act
      await pumpSquared(tester, value: true, onChanged: noop);

      // Assert
      expect(
        (tester.getSize(track), boxOf(tester, track).borderRadius),
        (const Size(48, 28), BorderRadius.circular(7)),
      );
    });

    testWidgets('should draw a 20 thumb with radius 4 when shown', (
      tester,
    ) async {
      // Arrange + Act
      await pumpSquared(tester, value: true, onChanged: noop);

      // Assert
      expect(
        (tester.getSize(thumb), boxOf(tester, thumb).borderRadius),
        (const Size.square(20), BorderRadius.circular(4)),
      );
    });

    testWidgets('should call back when tapped above the track in its 48 tap '
        'area', (tester) async {
      // Arrange
      final values = <bool>[];
      await pumpSquared(tester, value: false, onChanged: values.add);

      // Act: 23 above the center, the track ends at 14.
      await tester.tapAt(
        tester.getCenter(find.byType(HikaSwitch)) - const Offset(0, 23),
      );

      // Assert
      expect(values, [true]);
    });

    testWidgets('should call back when activated from the keyboard', (
      tester,
    ) async {
      // Arrange
      final values = <bool>[];
      await pumpSquared(tester, value: false, onChanged: values.add);

      // Act
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);

      // Assert
      expect(values, [true]);
    });

    for (final (direction, value, side, left) in const [
      (TextDirection.rtl, false, 'right', 24.0),
      (TextDirection.rtl, true, 'left', 4.0),
      (TextDirection.ltr, false, 'left', 4.0),
      (TextDirection.ltr, true, 'right', 24.0),
    ]) {
      final state = value ? 'on' : 'off';

      testWidgets('should put the thumb on the $side when $state in '
          '${direction.name}', (tester) async {
        // Arrange + Act
        await pumpSquared(
          tester,
          value: value,
          onChanged: noop,
          direction: direction,
        );

        // Assert
        expect(
          tester.getTopLeft(thumb) - tester.getTopLeft(track),
          Offset(left, 4),
        );
      });
    }

    // Right to left: the thumb is 24 from the left when off, 4 when on.
    double thumbLeft(WidgetTester tester) =>
        tester.getTopLeft(thumb).dx - tester.getTopLeft(track).dx;

    testWidgets('should slide the thumb when turned on', (tester) async {
      // Arrange
      await pumpSquared(tester, value: false, onChanged: noop);

      // Act: half of the 200 ms.
      await pumpSquared(tester, value: true, onChanged: noop);
      await tester.pump(const Duration(milliseconds: 100));

      // Assert
      expect(thumbLeft(tester), moreOrLessEquals(14, epsilon: 0.1));
    });

    testWidgets('should change at once when animations are disabled', (
      tester,
    ) async {
      // Arrange
      await pumpSquared(
        tester,
        value: false,
        onChanged: noop,
        disableAnimations: true,
      );

      // Act: one frame, no time passes.
      await pumpSquared(
        tester,
        value: true,
        onChanged: noop,
        disableAnimations: true,
      );

      // Assert
      expect(
        (thumbLeft(tester), boxOf(tester, track).color),
        (4.0, colors.positive),
      );
    });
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

    testWidgets('should toggle once when the squared switch is tapped', (
      tester,
    ) async {
      // Arrange
      final values = <bool>[];
      await pump(
        tester,
        HikaSwitchRow(
          title: title,
          value: true,
          positive: true,
          onChanged: values.add,
        ),
      );

      // Act
      await tester.tap(find.byType(HikaSwitch));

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
      expect(boxOf(tester, track).color, colors.positive);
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
