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
  const placeholder = 'بيتزا ميكس لحوم، فطير حلو، كريب...';
  const reason = 'البحث غير متاح دون إنترنت';

  late TextEditingController controller;

  setUp(() => controller = TextEditingController());
  tearDown(() => controller.dispose());

  Future<void> pump(
    WidgetTester tester, {
    String? disabledReason,
    ValueChanged<String>? onChanged,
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

    testWidgets('should give the clear button a 40 square', (tester) async {
      // Arrange
      controller.text = 'فطير';
      await pump(tester);

      // Act
      final size = tester.getSize(clearButton());

      // Assert
      expect(size, const Size.square(40));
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
  });
}
