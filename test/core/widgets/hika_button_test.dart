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
    double textScale = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: disableAnimations,
            textScaler: TextScaler.linear(textScale),
          ),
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

    testWidgets('should show leading icon when primary has an icon', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaButton.primary(
          label: label,
          icon: HikaIcons.phone,
          onPressed: noop,
        ),
      );

      // Assert
      final icon = tester.widget<HikaIcon>(find.byType(HikaIcon));
      expect((icon.icon, icon.color), (HikaIcons.phone, colors.onPrimary));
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

  group('HikaButton loadingLabel', () {
    const loadingLabel = 'جار الحفظ';

    HikaButton saving({VoidCallback? onPressed}) => HikaButton.primary(
      label: label,
      size: HikaButtonSize.large,
      onPressed: onPressed ?? noop,
      isLoading: true,
      loadingLabel: loadingLabel,
    );

    HikaButton locating({String text = loadingLabel}) => HikaButton.secondary(
      label: label,
      size: HikaButtonSize.large,
      onPressed: noop,
      isLoading: true,
      loadingLabel: text,
    );

    (Color?, Color?) loadingColors(WidgetTester tester) => (
      tester.widget<Text>(find.text(loadingLabel)).style!.color,
      tester
          .widget<CircularProgressIndicator>(
            find.byType(CircularProgressIndicator),
          )
          .color,
    );

    testWidgets('should not show when the button is not loading', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaButton.primary(
          label: label,
          onPressed: noop,
          loadingLabel: loadingLabel,
        ),
      );

      // Assert
      expect(find.text(loadingLabel), findsNothing);
    });

    testWidgets('should show 8 after the spinner when loading', (tester) async {
      // Arrange + Act
      await pump(tester, saving());

      // Assert
      // RTL: the spinner is right of the text.
      expect(
        tester.getTopLeft(find.byType(CircularProgressIndicator)).dx,
        tester.getTopRight(find.text(loadingLabel)).dx + 8,
      );
    });

    testWidgets('should hide the label when loading', (tester) async {
      // Arrange + Act
      await pump(tester, saving());

      // Assert
      final opacity = tester.widget<Opacity>(
        find.ancestor(of: find.text(label), matching: find.byType(Opacity)),
      );
      expect(opacity.opacity, 0);
    });

    testWidgets('should size the spinner 20 when size is large', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, saving());

      // Assert
      expect(
        tester.getSize(find.byType(CircularProgressIndicator)),
        const Size.square(20),
      );
    });

    testWidgets('should use onPrimary when primary is loading', (tester) async {
      // Arrange + Act
      await pump(tester, saving());

      // Assert
      expect(loadingColors(tester), (colors.onPrimary, colors.onPrimary));
    });

    testWidgets(
      'should use secondary text and a primary spinner when secondary is loading',
      (tester) async {
        // Arrange + Act
        await pump(tester, locating());

        // Assert
        expect(loadingColors(tester), (colors.textSecondary, colors.primary));
      },
    );

    testWidgets('should be read in place of the label when loading', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, saving());

      // Assert
      expect(
        tester.getSemantics(find.text(loadingLabel)),
        matchesSemantics(
          label: loadingLabel,
          isButton: true,
          hasEnabledState: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('should not call onPressed when loading', (tester) async {
      // Arrange
      var taps = 0;
      await pump(tester, saving(onPressed: () => taps++));

      // Act
      await tester.tap(find.byType(HikaButton));

      // Assert
      expect(taps, 0);
    });

    testWidgets('should wrap when the font scale is 130 %', (tester) async {
      // Arrange
      const longText = 'جار تحديد الموقع على الخريطة الآن';

      // Act
      await pump(tester, locating(text: longText), textScale: 1.3);

      // Assert
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(body()).height,
        greaterThanOrEqualTo(tester.getSize(find.text(longText)).height),
      );
      expect(tester.getSize(find.text(longText)).height, greaterThan(40));
    });
  });

  group('HikaButton loadingLabel with a price', () {
    const sending = 'جار إرسال الطلب';
    const price = '413 ج.م';

    /// The checkout footer: 16 in from each side of a 360 wide screen.
    Future<void> pumpFooter(
      WidgetTester tester,
      HikaButton button, {
      double textScale = 1,
    }) {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      return tester.pumpWidget(
        MaterialApp(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(textScale)),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: button,
                ),
              ),
            ),
          ),
        ),
      );
    }

    HikaButton confirm({
      bool isLoading = true,
      String? loadingLabel = sending,
      VoidCallback? onPressed,
    }) => HikaButton.primary(
      label: label,
      size: HikaButtonSize.large,
      onPressed: onPressed ?? noop,
      price: price,
      isLoading: isLoading,
      loadingLabel: loadingLabel,
    );

    testWidgets('should show the text and the spinner when loading', (
      tester,
    ) async {
      // Arrange + Act
      await pumpFooter(tester, confirm());

      // Assert
      expect(find.text(sending), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('should hide the label and the price when loading', (
      tester,
    ) async {
      // Arrange + Act
      await pumpFooter(tester, confirm());

      // Assert
      final opacity = tester.widget<Opacity>(
        find.ancestor(of: find.text(price), matching: find.byType(Opacity)),
      );
      expect(opacity.opacity, 0);
      expect(
        find.ancestor(of: find.text(label), matching: find.byWidget(opacity)),
        findsOneWidget,
      );
    });

    testWidgets('should center the spinner and the text when loading', (
      tester,
    ) async {
      // Arrange + Act
      await pumpFooter(tester, confirm());

      // Assert
      // RTL: the text is left of the spinner.
      final start = tester.getTopLeft(find.text(sending)).dx;
      final end = tester.getTopRight(find.byType(CircularProgressIndicator)).dx;
      expect((start + end) / 2, closeTo(tester.getCenter(body()).dx, 0.01));
    });

    testWidgets('should not call onPressed when loading', (tester) async {
      // Arrange
      var taps = 0;
      await pumpFooter(tester, confirm(onPressed: () => taps++));

      // Act
      await tester.tap(find.byType(HikaButton));

      // Assert
      expect(taps, 0);
    });

    testWidgets('should be read once as the text when loading', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pumpFooter(tester, confirm());

      // Assert
      expect(find.bySemanticsLabel(sending), findsOneWidget);
      expect(
        tester.getSemantics(find.text(sending)),
        matchesSemantics(label: sending, isButton: true, hasEnabledState: true),
      );
      semantics.dispose();
    });

    testWidgets('should show only the spinner when there is no loadingLabel', (
      tester,
    ) async {
      // Arrange + Act
      await pumpFooter(tester, confirm(loadingLabel: null));

      // Assert
      expect(find.text(sending), findsNothing);
      expect(
        tester.getCenter(find.byType(CircularProgressIndicator)),
        tester.getCenter(body()),
      );
    });

    testWidgets('should keep the same size when loading', (tester) async {
      // Arrange
      await pumpFooter(tester, confirm(isLoading: false));
      final idle = tester.getSize(body());

      // Act
      await pumpFooter(tester, confirm());

      // Assert
      expect(tester.getSize(body()), idle);
    });

    testWidgets(
      'should fit inside the button when the font scale is 130 % at 360 wide',
      (tester) async {
        // Arrange + Act
        await pumpFooter(tester, confirm(), textScale: 1.3);

        // Assert
        expect(tester.takeException(), isNull);
        final button = tester.getRect(body());
        final text = tester.getRect(find.text(sending));
        final spinner = tester.getRect(find.byType(CircularProgressIndicator));
        expect(button.expandToInclude(text), button);
        expect(button.expandToInclude(spinner), button);
      },
    );
  });

  group('HikaButton price', () {
    const addLabel = 'إتمام الطلب';
    const sidePadding = 14.0;

    HikaButton priced(String price) =>
        HikaButton.primary(label: addLabel, onPressed: noop, price: price);

    const priceLoading = HikaButton.primary(
      label: addLabel,
      onPressed: null,
      priceLoading: true,
    );

    testWidgets('should put the label at the start when price is given', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, priced('220'));

      // Assert
      // RTL: the start side is the right.
      expect(
        tester.getTopRight(find.text(addLabel)).dx,
        tester.getTopRight(body()).dx - sidePadding,
      );
    });

    testWidgets('should put the price at the end when price is given', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, priced('220'));

      // Assert
      // RTL: the end side is the left.
      expect(
        tester.getTopLeft(find.text('220')).dx,
        tester.getTopLeft(body()).dx + sidePadding,
      );
    });

    testWidgets('should center the label when there is no price', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, HikaButton.primary(label: label, onPressed: noop));

      // Assert
      expect(
        tester.getCenter(find.text(label)).dx,
        tester.getCenter(body()).dx,
      );
    });

    testWidgets('should keep the label in place when the price is loading', (
      tester,
    ) async {
      // Arrange
      await pump(tester, priced('220'));
      final labelRect = tester.getRect(find.text(addLabel));

      // Act
      await pump(tester, priceLoading);
      await tester.pumpAndSettle();

      // Assert
      expect(tester.getRect(find.text(addLabel)), labelRect);
    });

    testWidgets('should show no price when the price is loading', (
      tester,
    ) async {
      // Arrange
      await pump(tester, priced('220'));

      // Act
      await pump(tester, priceLoading);

      // Assert
      expect(find.text('220'), findsNothing);
    });

    testWidgets('should show the spinner when loading with a loading price', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaButton.primary(
          label: addLabel,
          onPressed: noop,
          isLoading: true,
          priceLoading: true,
        ),
      );

      // Assert
      expect(
        tester.getCenter(find.byType(CircularProgressIndicator)),
        tester.getCenter(body()),
      );
    });

    testWidgets('should wrap a long label when the font scale is 130 %', (
      tester,
    ) async {
      // Arrange
      const longLabel = 'إضافة الوجبة المختارة كلها إلى السلة';

      // Act
      await pump(
        tester,
        HikaButton.primary(
          label: longLabel,
          size: HikaButtonSize.large,
          onPressed: noop,
          price: '25,000',
        ),
        textScale: 1.3,
      );

      // Assert
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.text(longLabel)).height,
        greaterThan(tester.getSize(find.text('25,000')).height),
      );
    });

    testWidgets('should read label and price as one label', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, priced('220'));

      // Assert
      expect(
        tester.getSemantics(find.text('220')),
        matchesSemantics(
          label: '$addLabel 220',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('should fade between prices when price changes', (
      tester,
    ) async {
      // Arrange
      await pump(tester, priced('220'));

      // Act: halfway through HikaMotion.base (200 ms).
      await pump(tester, priced('530'));
      await tester.pump(const Duration(milliseconds: 100));

      // Assert: both prices are on screen mid-fade.
      expect(find.text('220'), findsOneWidget);
      expect(find.text('530'), findsOneWidget);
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
      expect(find.text('220'), findsNothing);
    });
  });
}
