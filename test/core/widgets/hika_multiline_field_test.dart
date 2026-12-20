import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_multiline_field.dart';

void main() {
  const label = 'وصف المكان';
  const maxLength = 10;

  late TextEditingController controller;

  setUp(() => controller = TextEditingController());
  tearDown(() => controller.dispose());

  Future<void> pump(
    WidgetTester tester, {
    String? errorText,
    FocusNode? focusNode,
    String? hintText,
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
                  HikaMultilineField(
                    label: label,
                    controller: controller,
                    maxLength: maxLength,
                    errorText: errorText,
                    focusNode: focusNode,
                    hintText: hintText,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  group('HikaMultilineField', () {
    testWidgets('should rest the label on the first line when empty', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester);

      // Assert: inside the field, above its middle.
      final field = tester.getRect(find.byType(TextField));
      final labelY = tester.getCenter(find.text(label)).dy;
      expect(labelY, greaterThan(field.top));
      expect(labelY, lessThan(field.center.dy));
    });

    testWidgets('should show 0/max when empty', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(find.text('0/$maxLength'), findsOneWidget);
    });

    testWidgets('should focus the field when the counter is tapped', (
      tester,
    ) async {
      // Arrange
      await pump(tester);

      // Act
      await tester.tapAt(tester.getCenter(find.text('0/$maxLength')));
      await tester.pump();

      // Assert
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText))
            .focusNode
            .hasFocus,
        isTrue,
      );
    });

    testWidgets('should update counter when text changes', (tester) async {
      // Arrange
      await pump(tester);

      // Act
      await tester.enterText(find.byType(TextField), 'بيت');
      await tester.pump();

      // Assert
      expect(find.text('3/$maxLength'), findsOneWidget);
    });

    testWidgets('should update counter when text is set from code', (
      tester,
    ) async {
      // Arrange
      await pump(tester);

      // Act
      controller.text = 'مسجد';
      await tester.pump();

      // Assert
      expect(find.text('4/$maxLength'), findsOneWidget);
    });

    testWidgets('should stop input at max length', (tester) async {
      // Arrange
      await pump(tester);

      // Act
      await tester.enterText(find.byType(TextField), 'البوابة الخضراء');

      // Assert
      expect(controller.text.length, maxLength);
    });

    testWidgets('should be at least 80 high', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(
        tester.getSize(find.byType(TextField)).height,
        greaterThanOrEqualTo(80),
      );
    });

    testWidgets('should keep the counter inside the field border', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      final field = tester.getRect(find.byType(TextField));
      final counter = tester.getRect(find.text('0/$maxLength'));
      expect(field.contains(counter.bottomLeft), isTrue);
    });

    testWidgets('should keep the counter below the typed lines', (
      tester,
    ) async {
      // Arrange
      await pump(tester);

      // Act
      await tester.enterText(find.byType(TextField), 'بيت\nبيت');
      await tester.pump();

      // Assert
      final counterTop = tester.getTopLeft(find.text('7/$maxLength')).dy;
      final textBottom = tester.getBottomLeft(find.byType(EditableText)).dy;
      expect(counterTop, greaterThanOrEqualTo(textBottom));
    });

    testWidgets('should focus the field when its focus node asks', (
      tester,
    ) async {
      // Arrange
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      await pump(tester, focusNode: focusNode);

      // Act
      focusNode.requestFocus();
      await tester.pump();

      // Assert
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText))
            .focusNode
            .hasFocus,
        isTrue,
      );
    });

    testWidgets(
      'should show the error under the field when errorText is given',
      (tester) async {
        // Arrange + Act
        await pump(tester, errorText: 'الوصف مطلوب');

        // Assert
        expect(find.text('الوصف مطلوب'), findsOneWidget);
      },
    );

    group('hintText', () {
      const hint = 'بجوار مسجد النور';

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

      Future<void> focus(WidgetTester tester) async {
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
      }

      testWidgets('should be hidden when the field rests empty', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, hintText: hint);

        // Assert
        expect(hintOpacity(tester), 0);
      });

      testWidgets('should show when the empty field is focused', (
        tester,
      ) async {
        // Arrange
        await pump(tester, hintText: hint);

        // Act
        await focus(tester);

        // Assert
        expect(hintOpacity(tester), 1);
      });

      testWidgets('should go away when text is typed', (tester) async {
        // Arrange
        await pump(tester, hintText: hint);
        await focus(tester);

        // Act
        await tester.enterText(find.byType(TextField), 'بيت');
        await tester.pumpAndSettle();

        // Assert
        expect(hintOpacity(tester), 0);
      });

      testWidgets('should sit on the first line when the field is focused', (
        tester,
      ) async {
        // Arrange
        await pump(tester, hintText: hint);

        // Act
        await focus(tester);

        // Assert
        expect(
          tester.getTopLeft(find.text(hint)).dy,
          moreOrLessEquals(
            tester.getTopLeft(find.byType(EditableText)).dy,
            epsilon: 1,
          ),
        );
      });
    });
  });
}
