import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_password_field.dart';
import 'package:hika_app/core/widgets/hika_pressable.dart';

void main() {
  const label = 'كلمة المرور';

  late TextEditingController controller;

  setUp(() => controller = TextEditingController(text: 'hika2026'));
  tearDown(() => controller.dispose());

  Future<void> pump(WidgetTester tester, {String? errorText}) =>
      tester.pumpWidget(
        MaterialApp(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  HikaPasswordField(
                    label: label,
                    controller: controller,
                    errorText: errorText,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  TextField textField(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField));

  Finder toggle() => find.byType(HikaPressable);

  group('HikaPasswordField', () {
    testWidgets('should float the label onto the border when it has text', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(
        tester.getCenter(find.text(label)).dy,
        moreOrLessEquals(
          tester.getTopLeft(find.byType(TextField)).dy,
          epsilon: 1,
        ),
      );
    });

    testWidgets('should obscure text by default', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(textField(tester).obscureText, isTrue);
    });

    testWidgets('should show text when toggle is tapped', (tester) async {
      // Arrange
      await pump(tester);

      // Act
      await tester.tap(toggle());
      await tester.pump();

      // Assert
      expect(textField(tester).obscureText, isFalse);
    });

    testWidgets('should hide text again when toggle is tapped twice', (
      tester,
    ) async {
      // Arrange
      await pump(tester);

      // Act
      await tester.tap(toggle());
      await tester.pump();
      await tester.tap(toggle());
      await tester.pump();

      // Assert
      expect(textField(tester).obscureText, isTrue);
    });

    testWidgets('should label toggle as show when text is hidden', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester);

      // Assert
      expect(find.bySemanticsLabel('إظهار كلمة المرور'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('should switch toggle label to hide when text is shown', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();
      await pump(tester);

      // Act
      await tester.tap(toggle());
      await tester.pump();

      // Assert
      expect(find.bySemanticsLabel('إخفاء كلمة المرور'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('should switch the icon to eye-off when text is shown', (
      tester,
    ) async {
      // Arrange
      await pump(tester);

      // Act
      await tester.tap(toggle());
      await tester.pump();

      // Assert
      expect(
        tester.widget<HikaIcon>(find.byType(HikaIcon)).icon,
        HikaIcons.eyeOff,
      );
    });

    testWidgets('should give the toggle a 48 touch area', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(tester.getSize(toggle()), const Size.square(48));
    });

    testWidgets('should keep the toggle inside the 52 field', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(tester.getSize(find.byType(TextField)).height, 52);
    });

    testWidgets('should keep text LTR and turn off suggestions', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      final field = textField(tester);
      expect(
        (field.textDirection, field.enableSuggestions, field.autocorrect),
        (TextDirection.ltr, false, false),
      );
    });

    testWidgets(
      'should show the error under the field when errorText is given',
      (tester) async {
        // Arrange + Act
        await pump(tester, errorText: 'كلمة المرور قصيرة');

        // Assert
        expect(find.text('كلمة المرور قصيرة'), findsOneWidget);
      },
    );
  });
}
