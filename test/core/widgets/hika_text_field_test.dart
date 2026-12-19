import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_text_field.dart';

void main() {
  const colors = HikaColors.light;
  const label = 'رقم الهاتف';
  const error = 'الرقم ناقص';
  const helper = 'يتصل المندوب بهذا الرقم';

  late TextEditingController controller;

  setUp(() => controller = TextEditingController());
  tearDown(() => controller.dispose());

  Future<void> pump(WidgetTester tester, HikaTextField field) =>
      tester.pumpWidget(
        MaterialApp(
          theme: HikaTheme.light(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(children: [field]),
              ),
            ),
          ),
        ),
      );

  HikaTextField field({
    String? errorText,
    String? helperText,
    bool enabled = true,
    bool ltr = false,
  }) => HikaTextField(
    label: label,
    controller: controller,
    errorText: errorText,
    helperText: helperText,
    enabled: enabled,
    ltr: ltr,
  );

  InputDecoration decoration(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField)).decoration!;

  double labelCenterY(WidgetTester tester) =>
      tester.getCenter(find.text(label)).dy;

  Color? labelColor(WidgetTester tester) =>
      tester.renderObject<RenderParagraph>(find.text(label)).text.style?.color;

  Future<void> focus(WidgetTester tester) async {
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
  }

  group('HikaTextField', () {
    group('label', () {
      testWidgets('should sit inside the field when it is empty', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, field());

        // Assert
        expect(
          labelCenterY(tester),
          moreOrLessEquals(
            tester.getCenter(find.byType(TextField)).dy,
            epsilon: 1,
          ),
        );
      });

      testWidgets('should float onto the border when focused', (tester) async {
        // Arrange
        await pump(tester, field());

        // Act
        await focus(tester);

        // Assert
        expect(
          labelCenterY(tester),
          moreOrLessEquals(
            tester.getTopLeft(find.byType(TextField)).dy,
            epsilon: 1,
          ),
        );
      });

      testWidgets('should stay on the border when the field has text', (
        tester,
      ) async {
        // Arrange
        controller.text = '01012345678';

        // Act
        await pump(tester, field());

        // Assert
        expect(
          labelCenterY(tester),
          moreOrLessEquals(
            tester.getTopLeft(find.byType(TextField)).dy,
            epsilon: 1,
          ),
        );
      });

      testWidgets('should have no placeholder', (tester) async {
        // Arrange + Act
        await pump(tester, field());

        // Assert
        expect(decoration(tester).hintText, isNull);
      });

      testWidgets('should be secondary when idle', (tester) async {
        // Arrange + Act
        await pump(tester, field());

        // Assert
        expect(labelColor(tester), colors.textSecondary);
      });

      testWidgets('should be primary when focused', (tester) async {
        // Arrange
        await pump(tester, field());

        // Act
        await focus(tester);

        // Assert
        expect(labelColor(tester), colors.primary);
      });

      testWidgets('should be error when errorText is given', (tester) async {
        // Arrange + Act
        await pump(tester, field(errorText: error));

        // Assert
        expect(labelColor(tester), colors.errorFg);
      });

      testWidgets('should stay error when focused with an error', (
        tester,
      ) async {
        // Arrange
        await pump(tester, field(errorText: error));

        // Act
        await focus(tester);

        // Assert
        expect(labelColor(tester), colors.errorFg);
      });

      testWidgets('should be secondary when disabled', (tester) async {
        // Arrange + Act
        await pump(tester, field(enabled: false));

        // Assert
        expect(labelColor(tester), colors.textSecondary);
      });
    });

    testWidgets('should be 52 high', (tester) async {
      // Arrange + Act
      await pump(tester, field());

      // Assert
      expect(tester.getSize(find.byType(TextField)).height, 52);
    });

    testWidgets('should use the input border when idle', (tester) async {
      // Arrange + Act
      await pump(tester, field());

      // Assert
      expect(
        decoration(tester).enabledBorder!.borderSide,
        const BorderSide(color: Color(0xFF8F8378)),
      );
    });

    testWidgets('should use a 1.5 primary border when focused', (tester) async {
      // Arrange + Act
      await pump(tester, field());

      // Assert
      expect(
        decoration(tester).focusedBorder!.borderSide,
        BorderSide(color: colors.primary, width: 1.5),
      );
    });

    testWidgets('should use a 1.5 error border when errorText is given', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, field(errorText: error));

      // Assert
      expect(
        decoration(tester).enabledBorder!.borderSide,
        BorderSide(color: colors.errorFg, width: 1.5),
      );
    });

    testWidgets('should keep the error border when focused with an error', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, field(errorText: error));

      // Assert
      expect(
        decoration(tester).focusedBorder!.borderSide.color,
        colors.errorFg,
      );
    });

    testWidgets(
      'should show error text with an error icon when errorText is given',
      (tester) async {
        // Arrange + Act
        await pump(tester, field(errorText: error));

        // Assert
        final icon = tester.widget<HikaIcon>(find.byType(HikaIcon));
        expect(find.text(error), findsOneWidget);
        expect((icon.icon, icon.color), (HikaIcons.error, colors.errorFg));
      },
    );

    testWidgets('should hide helper when error is shown', (tester) async {
      // Arrange + Act
      await pump(tester, field(errorText: error, helperText: helper));

      // Assert
      expect(find.text(helper), findsNothing);
    });

    testWidgets('should show helper when there is no error', (tester) async {
      // Arrange + Act
      await pump(tester, field(helperText: helper));

      // Assert
      expect(find.text(helper), findsOneWidget);
    });

    testWidgets('should mark error as live region', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, field(errorText: error));

      // Assert
      expect(
        tester.getSemantics(find.text(error)),
        isSemantics(isLiveRegion: true),
      );
      semantics.dispose();
    });

    testWidgets('should read the label once with the text field', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, field());

      // Assert: the exact label, so a second copy would fail it.
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        isSemantics(label: label, isTextField: true),
      );
      semantics.dispose();
    });

    testWidgets('should show lock icon when disabled', (tester) async {
      // Arrange + Act
      await pump(tester, field(enabled: false));

      // Assert
      expect(
        tester.widget<HikaIcon>(find.byType(HikaIcon)).icon,
        HikaIcons.lock,
      );
    });

    testWidgets('should block input when disabled', (tester) async {
      // Arrange
      await pump(tester, field(enabled: false));

      // Act
      await tester.enterText(find.byType(TextField), '010');

      // Assert
      expect(controller.text, isEmpty);
    });

    testWidgets('should use muted fill and light border when disabled', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, field(enabled: false));

      // Assert
      expect(
        (
          decoration(tester).fillColor,
          decoration(tester).disabledBorder!.borderSide.color,
        ),
        (colors.surfaceMuted, colors.border),
      );
    });

    testWidgets('should use LTR text direction when ltr is true', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, field(ltr: true));

      // Assert
      expect(
        tester.widget<TextField>(find.byType(TextField)).textDirection,
        TextDirection.ltr,
      );
    });

    testWidgets('should follow the layout direction when ltr is false', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, field());

      // Assert
      expect(
        tester.widget<TextField>(find.byType(TextField)).textDirection,
        isNull,
      );
    });

    testWidgets('should write typed text into the controller', (tester) async {
      // Arrange
      await pump(tester, field());

      // Act
      await tester.enterText(find.byType(TextField), 'أحمد');

      // Assert
      expect(controller.text, 'أحمد');
    });

    group('hintText', () {
      const hint = 'مثلا HIKA20';

      HikaTextField hinted({bool ltr = false}) => HikaTextField(
        label: label,
        controller: controller,
        hintText: hint,
        ltr: ltr,
      );

      double hintOpacity(WidgetTester tester) => tester
          .widget<FadeTransition>(
            find
                .ancestor(
                  of: find.text(hint),
                  matching: find.byType(FadeTransition),
                )
                .first,
          )
          .opacity
          .value;

      // The drawn characters, not the paragraph box: the box is always as
      // wide as the field.
      Rect glyphs(RenderParagraph paragraph, int length) {
        final box = paragraph
            .getBoxesForSelection(
              TextSelection(baseOffset: 0, extentOffset: length),
            )
            .map((b) => b.toRect())
            .reduce((a, b) => a.expandToInclude(b));
        return box.shift(paragraph.localToGlobal(Offset.zero));
      }

      testWidgets('should be hidden when the field rests empty', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, hinted());

        // Assert
        expect(hintOpacity(tester), 0);
      });

      testWidgets('should show when the empty field is focused', (
        tester,
      ) async {
        // Arrange
        await pump(tester, hinted());

        // Act
        await focus(tester);

        // Assert
        expect(hintOpacity(tester), 1);
      });

      testWidgets('should go away when text is typed', (tester) async {
        // Arrange
        await pump(tester, hinted());
        await focus(tester);

        // Act
        await tester.enterText(find.byType(TextField), 'H');
        await tester.pumpAndSettle();

        // Assert
        expect(hintOpacity(tester), 0);
      });

      testWidgets('should keep the field 52 high when the hint shows', (
        tester,
      ) async {
        // Arrange
        await pump(tester, hinted());

        // Act
        await focus(tester);

        // Assert
        expect(tester.getSize(find.byType(TextField)).height, 52);
      });

      testWidgets('should start where typed text starts when ltr is true', (
        tester,
      ) async {
        // Arrange
        await pump(tester, hinted(ltr: true));

        // Act
        await focus(tester);

        // Assert
        final hintLeft = glyphs(
          tester.renderObject<RenderParagraph>(find.text(hint)),
          hint.length,
        ).left;
        expect(
          hintLeft,
          moreOrLessEquals(
            tester.getTopLeft(find.byType(EditableText)).dx,
            epsilon: 1,
          ),
        );
      });

      testWidgets('should end at the right edge when ltr is false', (
        tester,
      ) async {
        // Arrange
        await pump(tester, hinted());

        // Act
        await focus(tester);

        // Assert
        final hintRight = glyphs(
          tester.renderObject<RenderParagraph>(find.text(hint)),
          hint.length,
        ).right;
        expect(
          hintRight,
          moreOrLessEquals(
            tester.getTopRight(find.byType(EditableText)).dx,
            epsilon: 1,
          ),
        );
      });

      testWidgets('should keep the Arabic word first when ltr is true', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, hinted(ltr: true));

        // Assert: RTL reading order, so the code is left of «مثلا».
        final paragraph = tester.renderObject<RenderParagraph>(find.text(hint));
        expect(paragraph.textDirection, TextDirection.rtl);
      });
    });

    group('errorDetail', () {
      const detail = 'لا فرق بين الحروف الكبيرة والصغيرة';

      HikaTextField detailed({String? errorText}) => HikaTextField(
        label: label,
        controller: controller,
        errorText: errorText,
        errorDetail: detail,
      );

      testWidgets('should sit under the error when there is an error', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, detailed(errorText: error));

        // Assert
        expect(
          tester.getTopRight(find.text(detail)),
          tester.getBottomRight(find.text(error)),
        );
      });

      testWidgets('should be secondary when shown', (tester) async {
        // Arrange + Act
        await pump(tester, detailed(errorText: error));

        // Assert
        expect(
          tester.widget<Text>(find.text(detail)).style!.color,
          colors.textSecondary,
        );
      });

      testWidgets('should read as one live region with the error when shown', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, detailed(errorText: error));

        // Assert
        expect(
          tester.getSemantics(find.text(detail)),
          isSemantics(label: '$error\n$detail', isLiveRegion: true),
        );
        semantics.dispose();
      });

      testWidgets('should not show when there is no error', (tester) async {
        // Arrange + Act
        await pump(tester, detailed());

        // Assert
        expect(find.text(detail), findsNothing);
      });

      testWidgets(
        'should not overflow when width is 360 and font scale is 130%',
        (tester) async {
          // Arrange
          tester.view.physicalSize = const Size(360, 800);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = 1.3;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

          // Act
          await pump(tester, detailed(errorText: error));

          // Assert
          expect(tester.takeException(), isNull);
        },
      );
    });

    group('focusNode', () {
      testWidgets('should focus the field when the caller asks for focus', (
        tester,
      ) async {
        // Arrange
        final node = FocusNode();
        addTearDown(node.dispose);
        await pump(
          tester,
          HikaTextField(label: label, controller: controller, focusNode: node),
        );

        // Act
        node.requestFocus();
        await tester.pump();

        // Assert
        expect(tester.testTextInput.isVisible, isTrue);
      });
    });

    group('onSubmitted', () {
      testWidgets('should send the text when done is tapped on the keyboard', (
        tester,
      ) async {
        // Arrange
        final submitted = <String>[];
        await pump(
          tester,
          HikaTextField(
            label: label,
            controller: controller,
            onSubmitted: submitted.add,
          ),
        );
        await tester.enterText(find.byType(TextField), 'HIKA20');

        // Act
        await tester.testTextInput.receiveAction(TextInputAction.done);

        // Assert
        expect(submitted, ['HIKA20']);
      });
    });

    group('readOnly', () {
      HikaTextField readOnly() =>
          HikaTextField(label: label, controller: controller, readOnly: true);

      testWidgets('should keep the fill, border and text color of a normal '
          'field when readOnly is true', (tester) async {
        // Arrange
        controller.text = 'HIKA20';

        // Act
        await pump(tester, readOnly());

        // Assert
        final textField = tester.widget<TextField>(find.byType(TextField));
        expect(
          (
            textField.decoration!.fillColor,
            textField.decoration!.enabledBorder!.borderSide.color,
            textField.style!.color,
            textField.enabled,
          ),
          (colors.surface, colors.borderInput, colors.textPrimary, true),
        );
      });

      testWidgets('should show no lock icon when readOnly is true', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, readOnly());

        // Assert
        expect(find.byType(HikaIcon), findsNothing);
      });

      testWidgets('should open no keyboard when tapped and readOnly is true', (
        tester,
      ) async {
        // Arrange
        await pump(tester, readOnly());

        // Act
        await focus(tester);

        // Assert
        expect(tester.testTextInput.isVisible, isFalse);
      });
    });

    group('inputFormatters', () {
      testWidgets('should change typed text when a formatter is given', (
        tester,
      ) async {
        // Arrange
        await pump(
          tester,
          HikaTextField(
            label: label,
            controller: controller,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
        );

        // Act
        await tester.enterText(find.byType(TextField), '20 HIKA');

        // Assert
        expect(controller.text, '20');
      });
    });

    group('textCapitalization', () {
      testWidgets('should ask the keyboard for capitals when characters is '
          'given', (tester) async {
        // Arrange
        await pump(
          tester,
          HikaTextField(
            label: label,
            controller: controller,
            textCapitalization: TextCapitalization.characters,
          ),
        );

        // Act
        await focus(tester);

        // Assert
        expect(
          tester.testTextInput.setClientArgs!['textCapitalization'],
          'TextCapitalization.characters',
        );
      });
    });
  });
}
