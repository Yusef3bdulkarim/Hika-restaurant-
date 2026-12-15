import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_radii.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_pressable.dart';
import 'package:hika_app/core/widgets/hika_search_field.dart';

void main() {
  const semanticLabel = 'البحث في القائمة';
  const placeholder = 'بيتزا ميكس لحوم فطير حلو كريب';
  const reason = 'البحث غير متاح دون إنترنت';

  late TextEditingController controller;

  setUp(() => controller = TextEditingController());
  tearDown(() => controller.dispose());

  Future<void> pump(
    WidgetTester tester, {
    String? disabledReason,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onSubmitted,
    bool autofocus = false,
  }) => tester.pumpWidget(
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
              HikaSearchField(
                semanticLabel: semanticLabel,
                controller: controller,
                placeholder: placeholder,
                disabledReason: disabledReason,
                onChanged: onChanged,
                onSubmitted: onSubmitted,
                autofocus: autofocus,
              ),
            ],
          ),
        ),
      ),
    ),
  );

  TextField textField(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField));

  Finder clearButton() => find.byType(HikaPressable);

  bool hasFocus(WidgetTester tester) => tester
      .state<EditableTextState>(find.byType(EditableText))
      .widget
      .focusNode
      .hasFocus;

  group('HikaSearchField', () {
    testWidgets('should be 48 high with full radius', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(tester.getSize(find.byType(TextField)).height, 48);
      final border =
          textField(tester).decoration!.enabledBorder! as OutlineInputBorder;
      expect(border.borderRadius, BorderRadius.circular(HikaRadii.full));
      expect(border.borderSide, BorderSide.none);
    });

    testWidgets('should use primary border when focused', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      final border =
          textField(tester).decoration!.focusedBorder! as OutlineInputBorder;
      expect(border.borderSide.color, HikaColors.light.primary);
      expect(border.borderSide.width, 1.5);
    });

    testWidgets('should show placeholder when text is empty', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(find.text(placeholder), findsOneWidget);
    });

    testWidgets('should hide clear button when text is empty', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(clearButton(), findsNothing);
    });

    testWidgets('should show clear button when text is not empty', (
      tester,
    ) async {
      // Arrange
      await pump(tester);

      // Act
      await tester.enterText(find.byType(TextField), 'فطير');
      await tester.pump();

      // Assert
      expect(clearButton(), findsOneWidget);
    });

    testWidgets('should give the clear button a 48 touch area', (tester) async {
      // Arrange
      controller.text = 'فطير';
      await pump(tester);

      // Act
      final size = tester.getSize(clearButton());

      // Assert
      expect(size, const Size.square(48));
    });

    testWidgets('should empty the text when clear is tapped', (tester) async {
      // Arrange
      controller.text = 'فطير';
      await pump(tester);

      // Act
      await tester.tap(clearButton());
      await tester.pump();

      // Assert
      expect(controller.text, isEmpty);
      expect(clearButton(), findsNothing);
    });

    testWidgets('should call onChanged with empty text when clear is tapped', (
      tester,
    ) async {
      // Arrange
      controller.text = 'فطير';
      final changes = <String>[];
      await pump(tester, onChanged: changes.add);

      // Act
      await tester.tap(clearButton());
      await tester.pump();

      // Assert
      expect(changes, ['']);
    });

    testWidgets('should name the text field with semanticLabel when rendered', (
      tester,
    ) async {
      // Arrange
      final handle = tester.ensureSemantics();
      await pump(tester);

      // Act
      final node = tester.getSemantics(find.byType(TextField));

      // Assert
      // The placeholder is read after the name, as an example.
      expect(node.label, '$semanticLabel\n$placeholder');
      expect(node.flagsCollection.isTextField, isTrue);
      handle.dispose();
    });

    testWidgets('should expose clear as a labeled button when there is text', (
      tester,
    ) async {
      // Arrange
      final handle = tester.ensureSemantics();
      controller.text = 'فطير';
      await pump(tester);

      // Act + Assert
      expect(
        tester.getSemantics(clearButton()),
        matchesSemantics(
          label: 'مسح البحث',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('should show disabled reason and block input when disabled', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, disabledReason: reason);

      // Assert
      expect(find.text(reason), findsOneWidget);
      expect(find.text(placeholder), findsNothing);
      expect(textField(tester).enabled, isFalse);
    });

    testWidgets('should hide clear button when disabled with text', (
      tester,
    ) async {
      // Arrange
      controller.text = 'فطير';

      // Act
      await pump(tester, disabledReason: reason);

      // Assert
      expect(clearButton(), findsNothing);
    });

    testWidgets('should show reason instead of typed text when disabled', (
      tester,
    ) async {
      // Arrange
      controller.text = 'فطير';

      // Act
      await pump(tester, disabledReason: reason);

      // Assert
      expect(find.text(reason), findsOneWidget);
      expect(find.text('فطير'), findsNothing);
    });

    testWidgets('should keep typed text in the controller when disabled', (
      tester,
    ) async {
      // Arrange
      controller.text = 'فطير';

      // Act
      await pump(tester, disabledReason: reason);

      // Assert
      expect(controller.text, 'فطير');
    });

    testWidgets('should show typed text again when enabled after disabled', (
      tester,
    ) async {
      // Arrange
      controller.text = 'فطير';
      await pump(tester, disabledReason: reason);

      // Act
      await pump(tester);

      // Assert
      expect(find.text('فطير'), findsOneWidget);
    });

    testWidgets('should call onSubmitted when the search key is pressed', (
      tester,
    ) async {
      // Arrange
      final submitted = <String>[];
      await pump(tester, onSubmitted: submitted.add);
      await tester.enterText(find.byType(TextField), 'فطير');

      // Act
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();

      // Assert
      expect(submitted, ['فطير']);
    });

    testWidgets('should take the focus and open the keyboard when autofocus '
        'is true', (tester) async {
      // Arrange + Act
      await pump(tester, autofocus: true);
      await tester.pump();

      // Assert
      expect(hasFocus(tester), isTrue);
      expect(tester.testTextInput.isVisible, isTrue);
    });

    testWidgets('should not take the focus when autofocus is false', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester);
      await tester.pump();

      // Assert
      expect(hasFocus(tester), isFalse);
      expect(tester.testTextInput.isVisible, isFalse);
    });

    test('should have autofocus off when it is not given', () {
      // Arrange + Act
      final field = HikaSearchField(
        semanticLabel: semanticLabel,
        controller: controller,
      );

      // Assert
      expect(field.autofocus, isFalse);
    });
  });
}
