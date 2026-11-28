import 'package:flutter/material.dart';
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

  group('HikaTextField', () {
    testWidgets('should show label above the field', (tester) async {
      // Arrange + Act
      await pump(tester, field());

      // Assert
      expect(
        tester.getBottomLeft(find.text(label)).dy,
        lessThanOrEqualTo(tester.getTopLeft(find.byType(TextField)).dy),
      );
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

    testWidgets('should read label with the text field', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, field());

      // Assert
      expect(
        tester.getSemantics(find.byType(TextField)),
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
  });
}
