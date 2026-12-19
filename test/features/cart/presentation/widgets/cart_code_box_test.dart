import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_radii.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_spinner.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_code_box.dart';

void main() {
  const colors = HikaColors.light;
  const code = 'HIKA20';
  const longCode = 'ABCDEFGHIJKLMNOPQRST';
  const hint = 'أدخل كود الخصم';
  const apply = 'تطبيق';
  const remove = 'إزالة';

  final l10n = lookupAppLocalizations(const Locale('ar'));
  final discountText = 'خصم ${l10n.money(50)}';

  Future<void> pump(WidgetTester tester, Widget box, {double textScale = 1}) =>
      tester.pumpWidget(
        MaterialApp(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
            child: Material(
              child: Align(
                alignment: Alignment.topCenter,
                // A 360 screen, less the page margins, the card border and its
                // padding.
                child: SizedBox(width: 294, child: box),
              ),
            ),
          ),
        ),
      );

  /// The button of the box: its dark background.
  Finder buttonOf(String label) => find
      .ancestor(of: find.text(label), matching: find.byType(ColoredBox))
      .first;

  BoxDecoration decorationOf(WidgetTester tester, Type box) {
    final outer = find.descendant(
      of: find.byType(box),
      matching: find.byType(DecoratedBox),
    );
    return tester.widget<DecoratedBox>(outer.first).decoration as BoxDecoration;
  }

  BoxDecoration look(Color color, Color border, {double width = 1}) =>
      BoxDecoration(
        color: color,
        border: Border.all(color: border, width: width),
        borderRadius: BorderRadius.circular(HikaRadii.md),
      );

  group('CartCodeField', () {
    final field = find.byType(TextField);

    late TextEditingController controller;
    late FocusNode focusNode;
    late int submits;
    late int edits;

    setUp(() {
      controller = TextEditingController();
      focusNode = FocusNode();
      submits = 0;
      edits = 0;
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
    });

    Future<void> pumpField(
      WidgetTester tester, {
      String text = '',
      bool isRefused = false,
      bool isChecking = false,
      double textScale = 1,
    }) {
      controller.text = text;
      return pump(
        tester,
        CartCodeField(
          controller: controller,
          focusNode: focusNode,
          isRefused: isRefused,
          isChecking: isChecking,
          onEdited: () => edits++,
          onSubmit: () => submits++,
        ),
        textScale: textScale,
      );
    }

    testWidgets('should show the hint on the Arabic start side when empty', (
      tester,
    ) async {
      // Arrange + Act
      await pumpField(tester);

      // Assert
      final box = tester.getRect(find.byType(CartCodeField));
      expect(tester.getRect(find.text(hint)).right, box.right - 14);
    });

    testWidgets('should hide the hint when there is a code', (tester) async {
      // Arrange
      await pumpField(tester);

      // Act
      await tester.enterText(field, code);
      await tester.pumpAndSettle();

      // Assert
      final fade = tester.widget<AnimatedOpacity>(
        find.ancestor(
          of: find.text(hint),
          matching: find.byType(AnimatedOpacity),
        ),
      );
      expect(fade.opacity, 0);
    });

    testWidgets('should read left to right on the Arabic start side when '
        'typed', (tester) async {
      // Arrange + Act
      await pumpField(tester, text: code);

      // Assert
      final TextField(:textDirection, :textAlign) = tester.widget(field);
      expect((textDirection, textAlign), (TextDirection.ltr, TextAlign.right));
    });

    testWidgets('should draw no border and no background of its own when '
        'focused', (tester) async {
      // Arrange
      await pumpField(tester);

      // Act
      await tester.tap(field);
      await tester.pump();

      // Assert: with the app theme applied.
      final decoration = tester
          .widget<InputDecorator>(find.byType(InputDecorator))
          .decoration;
      expect([
        decoration.border,
        decoration.enabledBorder ?? InputBorder.none,
        decoration.focusedBorder ?? InputBorder.none,
      ], everyElement(InputBorder.none));
      expect(decoration.filled ?? false, isFalse);
    });

    testWidgets('should fill the box up to the button when shown', (
      tester,
    ) async {
      // Arrange + Act
      await pumpField(tester);

      // Assert
      final box = tester.getRect(find.byType(CartCodeField));
      final button = tester.getRect(buttonOf(apply));
      expect(
        tester.getRect(field),
        Rect.fromLTRB(button.right, box.top, box.right, box.bottom),
      );
    });

    testWidgets('should be 48 high when the font is the normal one', (
      tester,
    ) async {
      // Arrange + Act
      await pumpField(tester);

      // Assert
      expect(tester.getSize(find.byType(CartCodeField)).height, 48);
    });

    testWidgets('should have a dark button joined to its end when shown', (
      tester,
    ) async {
      // Arrange + Act
      await pumpField(tester);

      // Assert
      final box = tester.getRect(find.byType(CartCodeField));
      final button = tester.getRect(buttonOf(apply));
      expect(
        (button.left, button.top, button.bottom),
        (box.left, box.top, box.bottom),
      );
      expect(
        tester.widget<ColoredBox>(buttonOf(apply)).color,
        colors.textPrimary,
      );
    });

    testWidgets('should have a button 84 wide when its label is short', (
      tester,
    ) async {
      // Arrange + Act: the letters of the test font are wider than the real
      // ones.
      await pumpField(tester, textScale: 0.5);

      // Assert
      expect(tester.getSize(buttonOf(apply)).width, 84);
    });

    testWidgets('should have a grey border when not refused', (tester) async {
      // Arrange + Act
      await pumpField(tester, text: code);

      // Assert
      expect(
        decorationOf(tester, CartCodeField),
        look(colors.surface, colors.borderInput),
      );
    });

    testWidgets('should have a red border when refused', (tester) async {
      // Arrange + Act
      await pumpField(tester, text: code, isRefused: true);

      // Assert
      expect(
        decorationOf(tester, CartCodeField),
        look(colors.surface, colors.errorFg, width: 1.5),
      );
    });

    testWidgets('should call onEdited when typed', (tester) async {
      // Arrange
      await pumpField(tester);

      // Act
      await tester.enterText(field, 'h');

      // Assert
      expect(edits, 1);
    });

    testWidgets('should call onSubmit when «تطبيق» is tapped', (tester) async {
      // Arrange
      await pumpField(tester, text: code);

      // Act
      await tester.tap(find.text(apply));

      // Assert
      expect(submits, 1);
    });

    testWidgets('should be read as a field with its name when shown', (
      tester,
    ) async {
      // Arrange + Act
      await pumpField(tester);

      // Assert
      expect(
        tester.getSemantics(field),
        isSemantics(label: 'كود الخصم\n$hint', isTextField: true),
      );
    });

    group('checking', () {
      testWidgets('should have a white spinner in place of «تطبيق» when '
          'checking', (tester) async {
        // Arrange + Act
        await pumpField(tester, text: code, isChecking: true);

        // Assert
        final label = tester.widget<Opacity>(
          find.ancestor(of: find.text(apply), matching: find.byType(Opacity)),
        );
        final spinner = tester.widget<HikaSpinner>(find.byType(HikaSpinner));
        expect((label.opacity, spinner.color), (0, colors.onPrimary));
      });

      testWidgets('should keep the width of the button when checking', (
        tester,
      ) async {
        // Arrange
        await pumpField(tester, text: code);
        final before = tester.getSize(buttonOf(apply));

        // Act
        await pumpField(tester, text: code, isChecking: true);

        // Assert
        expect(tester.getSize(buttonOf(apply)), before);
      });

      testWidgets('should lock the field when checking', (tester) async {
        // Arrange + Act
        await pumpField(tester, text: code, isChecking: true);

        // Assert
        expect(tester.widget<TextField>(field).readOnly, isTrue);
      });

      testWidgets('should send nothing when tapped while checking', (
        tester,
      ) async {
        // Arrange
        await pumpField(tester, text: code, isChecking: true);

        // Act
        await tester.tap(find.byType(HikaSpinner));

        // Assert
        expect(submits, 0);
      });

      testWidgets('should say it is loading when checking', (tester) async {
        // Arrange + Act
        await pumpField(tester, text: code, isChecking: true);

        // Assert
        expect(
          find.bySemanticsLabel(l10n.buttonLoading(apply)),
          findsOneWidget,
        );
      });
    });
  });

  group('CartCodeOnCart', () {
    Future<void> pumpCode(
      WidgetTester tester, {
      String code = code,
      bool isApplied = true,
      int? discount = 50,
      VoidCallback? onRemove,
      double textScale = 1,
    }) => pump(
      tester,
      CartCodeOnCart(
        code: code,
        isApplied: isApplied,
        discount: discount,
        onRemove: onRemove ?? () {},
      ),
      textScale: textScale,
    );

    /// Every text of the box, in reading order.
    List<String> textsOf(WidgetTester tester) => [
      for (final text in tester.widgetList<Text>(find.byType(Text))) text.data!,
    ];

    testWidgets('should read left to right when the page is Arabic', (
      tester,
    ) async {
      // Arrange + Act
      await pumpCode(tester);

      // Assert
      expect(
        tester.widget<Text>(find.text(code)).textDirection,
        TextDirection.ltr,
      );
    });

    testWidgets('should be green with the discount when applied', (
      tester,
    ) async {
      // Arrange + Act
      await pumpCode(tester);

      // Assert
      expect(textsOf(tester), [code, discountText, remove]);
      expect(
        decorationOf(tester, CartCodeOnCart),
        look(colors.positiveTint, colors.positive),
      );
    });

    testWidgets('should be neutral with the code only when not applied', (
      tester,
    ) async {
      // Arrange + Act
      await pumpCode(tester, isApplied: false, discount: null);

      // Assert
      expect(textsOf(tester), [code, remove]);
      expect(
        decorationOf(tester, CartCodeOnCart),
        look(colors.surface, colors.borderInput),
      );
    });

    testWidgets('should be 48 high when only the code is shown', (
      tester,
    ) async {
      // Arrange + Act
      await pumpCode(tester, isApplied: false, discount: null);

      // Assert
      expect(tester.getSize(find.byType(CartCodeOnCart)).height, 48);
    });

    testWidgets('should read the code and its discount together when applied', (
      tester,
    ) async {
      // Arrange + Act
      await pumpCode(tester);

      // Assert
      expect(
        tester.getSemantics(find.text(code)),
        // Between the marks of right to left text.
        isSemantics(label: '$code\n\u202B$discountText\u202C'),
      );
    });

    group('remove', () {
      testWidgets('should call onRemove when tapped', (tester) async {
        // Arrange
        var calls = 0;
        await pumpCode(tester, onRemove: () => calls++);

        // Act
        await tester.tap(find.text(remove));

        // Assert
        expect(calls, 1);
      });

      testWidgets('should name the code when read by a screen reader', (
        tester,
      ) async {
        // Arrange + Act
        await pumpCode(tester);

        // Assert
        expect(
          tester.getSemantics(find.text(remove)),
          isSemantics(
            label: 'إزالة الكود HIKA20',
            isButton: true,
            hasTapAction: true,
          ),
        );
      });

      testWidgets('should be at least 48 on each side when shown', (
        tester,
      ) async {
        // Arrange + Act
        await pumpCode(tester);

        // Assert
        final size = tester.getSize(
          find.ancestor(
            of: find.text(remove),
            matching: find.byType(GestureDetector),
          ),
        );
        expect(size.shortestSide, greaterThanOrEqualTo(48));
      });
    });

    group('long code at 360 wide and 130 % font', () {
      testWidgets(
        'should show every letter when the code is wider than the row',
        (tester) async {
          // Arrange + Act
          await pumpCode(tester, code: longCode, textScale: 1.3);

          // Assert
          expect(
            tester
                .renderObject<RenderParagraph>(find.text(longCode))
                .didExceedMaxLines,
            isFalse,
          );
        },
      );

      testWidgets('should put a long amount under the code when both do not '
          'fit', (tester) async {
        // Arrange + Act
        await pumpCode(tester, code: longCode, discount: 12500, textScale: 1.3);

        // Assert
        final amount = find.text(l10n.offerAmountOff(l10n.money(12500)));
        expect(
          tester.getTopLeft(amount).dy,
          greaterThanOrEqualTo(tester.getBottomLeft(find.text(longCode)).dy),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('should keep the button as high as the box when it grows', (
        tester,
      ) async {
        // Arrange + Act
        await pumpCode(tester, code: longCode, textScale: 1.3);

        // Assert
        final height = tester.getSize(find.byType(CartCodeOnCart)).height;
        expect(height, greaterThan(48));
        expect(tester.getSize(buttonOf(remove)).height, height);
      });
    });
  });
}
