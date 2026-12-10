import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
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

  Future<void> pump(
    WidgetTester tester,
    HikaButton button, {
    bool disableAnimations = false,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(disableAnimations: disableAnimations),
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

    testWidgets('should use errorBg and errorFg when variant is dangerTonal', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, HikaButton.dangerTonal(label: label, onPressed: noop));

      // Assert
      expect(
        (decoration(tester).color, labelColor(tester)),
        (colors.errorBg, colors.errorFg),
      );
    });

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

    testWidgets('should use disabled text color when text is disabled', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, const HikaButton.text(label: label, onPressed: null));

      // Assert
      expect(
        (decoration(tester).color, labelColor(tester)),
        (Colors.transparent, colors.textDisabled),
      );
    });

    testWidgets('should use disabled text color when danger is disabled', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        const HikaButton.danger(label: label, onPressed: null),
      );

      // Assert
      expect(
        (decoration(tester).color, labelColor(tester)),
        (Colors.transparent, colors.textDisabled),
      );
    });

    testWidgets('should use disabled colors when dangerTonal is disabled', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        const HikaButton.dangerTonal(label: label, onPressed: null),
      );

      // Assert
      expect(
        (decoration(tester).color, labelColor(tester)),
        (colors.surfaceMuted, colors.textDisabled),
      );
    });

    testWidgets('should keep errorBg when dangerTonal is pressed', (
      tester,
    ) async {
      // Arrange
      await pump(tester, HikaButton.dangerTonal(label: label, onPressed: noop));

      // Act
      await tester.startGesture(tester.getCenter(body()));
      await tester.pump();

      // Assert
      expect(decoration(tester).color, colors.errorBg);
    });

    testWidgets('should be 52 high when dangerTonal size is large', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaButton.dangerTonal(
          label: label,
          size: HikaButtonSize.large,
          onPressed: noop,
        ),
      );

      // Assert
      expect(tester.getSize(body()).height, 52);
    });

    testWidgets('should use surface and primary text when variant is inverse', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, HikaButton.inverse(label: label, onPressed: noop));

      // Assert
      expect(
        (decoration(tester).color, labelColor(tester)),
        (colors.surface, colors.primary),
      );
    });

    testWidgets('should use tint background when inverse is pressed', (
      tester,
    ) async {
      // Arrange
      await pump(tester, HikaButton.inverse(label: label, onPressed: noop));

      // Act
      await tester.startGesture(tester.getCenter(body()));
      await tester.pump();

      // Assert
      expect(decoration(tester).color, colors.primaryTint);
    });

    testWidgets('should use disabled colors when inverse is disabled', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        const HikaButton.inverse(label: label, onPressed: null),
      );

      // Assert
      expect(
        (decoration(tester).color, labelColor(tester), side(tester).color),
        (
          colors.primaryDeep,
          colors.textDisabled,
          colors.background.withValues(alpha: 0.18),
        ),
      );
    });

    testWidgets('should be 52 high when inverse size is large', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaButton.inverse(
          label: label,
          size: HikaButtonSize.large,
          onPressed: noop,
        ),
      );

      // Assert
      expect(tester.getSize(body()).height, 52);
    });

    testWidgets('should center reason when primary is disabled', (
      tester,
    ) async {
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
        tester.widget<Text>(find.text(reason)).textAlign,
        TextAlign.center,
      );
    });

    testWidgets('should start reason 16 in when text is disabled', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        const HikaButton.text(
          label: label,
          onPressed: null,
          disabledReason: reason,
        ),
      );

      // Assert
      // RTL: the start side is the right.
      expect(
        tester.getTopRight(find.text(reason)).dx,
        tester.getTopRight(find.byType(HikaButton)).dx - 16,
      );
      expect(tester.widget<Text>(find.text(reason)).textAlign, TextAlign.start);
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

    testWidgets('should fill the width when variant is dangerTonal', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, HikaButton.dangerTonal(label: label, onPressed: noop));

      // Assert
      expect(tester.getSize(body()).width, width);
    });

    testWidgets('should fill the width when variant is inverse', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, HikaButton.inverse(label: label, onPressed: noop));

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

    testWidgets('should show leading icon when secondary has an icon', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaButton.secondary(
          label: label,
          icon: HikaIcons.phone,
          onPressed: noop,
        ),
      );

      // Assert
      final icon = tester.widget<HikaIcon>(find.byType(HikaIcon));
      expect((icon.icon, icon.color), (HikaIcons.phone, colors.textPrimary));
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

  group('HikaButton loading', () {
    double labelOpacity(WidgetTester tester) => tester
        .widget<Opacity>(
          find.ancestor(of: find.text(label), matching: find.byType(Opacity)),
        )
        .opacity;

    testWidgets('should show spinner when loading', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaButton.primary(label: label, onPressed: noop, isLoading: true),
      );

      // Assert
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('should hide label when loading', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaButton.primary(label: label, onPressed: noop, isLoading: true),
      );

      // Assert
      expect(labelOpacity(tester), 0);
    });

    testWidgets('should size spinner 22 when size is large', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaButton.primary(
          label: label,
          size: HikaButtonSize.large,
          onPressed: noop,
          isLoading: true,
        ),
      );

      // Assert
      expect(
        tester.getSize(find.byType(CircularProgressIndicator)),
        const Size.square(22),
      );
    });

    testWidgets('should use a 30 % spinner track when primary is loading', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaButton.primary(label: label, onPressed: noop, isLoading: true),
      );

      // Assert
      expect(
        tester
            .widget<CircularProgressIndicator>(
              find.byType(CircularProgressIndicator),
            )
            .backgroundColor,
        colors.onPrimary.withValues(alpha: 0.3),
      );
    });

    testWidgets('should use a 20 % spinner track when secondary is loading', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaButton.secondary(label: label, onPressed: noop, isLoading: true),
      );

      // Assert
      expect(
        tester
            .widget<CircularProgressIndicator>(
              find.byType(CircularProgressIndicator),
            )
            .backgroundColor,
        colors.textPrimary.withValues(alpha: 0.2),
      );
    });

    testWidgets('should keep the same width when loading', (tester) async {
      // Arrange: text hugs its label, so its width depends on the label.
      await pump(tester, HikaButton.text(label: label, onPressed: noop));
      final idleWidth = tester.getSize(body()).width;

      // Act
      await pump(
        tester,
        HikaButton.text(label: label, onPressed: noop, isLoading: true),
      );

      // Assert
      expect(tester.getSize(body()).width, idleWidth);
    });

    testWidgets('should keep enabled colors when loading', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaButton.primary(label: label, onPressed: noop, isLoading: true),
      );

      // Assert
      expect(decoration(tester).color, colors.primary);
    });

    testWidgets('should not call onPressed when loading', (tester) async {
      // Arrange
      var taps = 0;
      await pump(
        tester,
        HikaButton.primary(
          label: label,
          onPressed: () => taps++,
          isLoading: true,
        ),
      );

      // Act
      await tester.tap(find.byType(HikaButton));

      // Assert
      expect(taps, 0);
    });

    testWidgets('should announce label and loading when loading', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(
        tester,
        HikaButton.primary(label: label, onPressed: noop, isLoading: true),
      );

      // Assert
      expect(find.bySemanticsLabel('$label جار التحميل'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('should hide disabled reason when loading', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        const HikaButton.primary(
          label: label,
          onPressed: null,
          isLoading: true,
          disabledReason: reason,
        ),
      );

      // Assert
      expect(find.text(reason), findsNothing);
    });
  });

  group('HikaButton price', () {
    const addLabel = 'إضافة إلى السلة';

    HikaButton priced(String price) =>
        HikaButton.primary(label: addLabel, onPressed: noop, price: price);

    testWidgets('should show label and price joined when price is given', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, priced('220'));

      // Assert
      expect(find.text('$addLabel 220'), findsOneWidget);
    });

    testWidgets('should fade between prices when price changes', (
      tester,
    ) async {
      // Arrange
      await pump(tester, priced('220'));

      // Act: halfway through HikaMotion.base (200 ms).
      await pump(tester, priced('530'));
      await tester.pump(const Duration(milliseconds: 100));

      // Assert: both texts are on screen mid-fade.
      expect(find.text('$addLabel 220'), findsOneWidget);
      expect(find.text('$addLabel 530'), findsOneWidget);
    });

    testWidgets('should switch price at once when animations are disabled', (
      tester,
    ) async {
      // Arrange
      await pump(tester, priced('220'), disableAnimations: true);

      // Act
      await pump(tester, priced('530'), disableAnimations: true);
      await tester.pump();

      // Assert
      expect(find.text('$addLabel 220'), findsNothing);
    });
  });
}
