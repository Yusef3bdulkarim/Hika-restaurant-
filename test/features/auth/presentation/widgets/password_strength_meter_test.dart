import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/features/auth/domain/signup/signup_rules.dart';
import 'package:hika_app/features/auth/presentation/widgets/password_strength_meter.dart';

void main() {
  const colors = HikaColors.light;

  Future<void> pump(WidgetTester tester, PasswordStrength strength) =>
      tester.pumpWidget(
        MaterialApp(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: PasswordStrengthMeter(strength: strength)),
        ),
      );

  List<Color?> segmentColors(WidgetTester tester) => tester
      .widgetList<DecoratedBox>(
        find.descendant(
          of: find.byType(PasswordStrengthMeter),
          matching: find.byType(DecoratedBox),
        ),
      )
      .map((box) => (box.decoration as BoxDecoration).color)
      .toList();

  Color? labelColor(WidgetTester tester, String label) =>
      tester.widget<Text>(find.text(label)).style?.color;

  group('PasswordStrengthMeter', () {
    testWidgets('should show empty segments and no label when strength is '
        'none', (tester) async {
      // Act
      await pump(tester, PasswordStrength.none);

      // Assert
      expect(segmentColors(tester), [
        colors.border,
        colors.border,
        colors.border,
      ]);
      expect(find.text('ضعيف'), findsNothing);
      expect(find.text('متوسط'), findsNothing);
      expect(find.text('قوي'), findsNothing);
    });

    testWidgets('should fill one error segment with the weak label when '
        'strength is weak', (tester) async {
      // Act
      await pump(tester, PasswordStrength.weak);

      // Assert
      expect(segmentColors(tester), [
        colors.errorFg,
        colors.border,
        colors.border,
      ]);
      expect(labelColor(tester, 'ضعيف'), colors.errorFg);
    });

    testWidgets('should fill two segments with the medium label when '
        'strength is medium', (tester) async {
      // Act
      await pump(tester, PasswordStrength.medium);

      // Assert
      expect(segmentColors(tester), [
        colors.textPrimary,
        colors.textPrimary,
        colors.border,
      ]);
      expect(labelColor(tester, 'متوسط'), colors.textPrimary);
    });

    testWidgets('should fill all segments with the strong label when '
        'strength is strong', (tester) async {
      // Act
      await pump(tester, PasswordStrength.strong);

      // Assert
      expect(segmentColors(tester), [
        colors.textPrimary,
        colors.textPrimary,
        colors.textPrimary,
      ]);
      expect(labelColor(tester, 'قوي'), colors.textPrimary);
    });

    testWidgets('should expose one semantics label when strength is set', (
      tester,
    ) async {
      // Arrange
      final handle = tester.ensureSemantics();

      // Act
      await pump(tester, PasswordStrength.weak);

      // Assert
      expect(find.bySemanticsLabel('قوة كلمة المرور ضعيف'), findsOneWidget);
      expect(find.bySemanticsLabel('ضعيف'), findsNothing);
      handle.dispose();
    });

    testWidgets('should expose no semantics when strength is none', (
      tester,
    ) async {
      // Arrange
      final handle = tester.ensureSemantics();

      // Act
      await pump(tester, PasswordStrength.none);

      // Assert
      expect(find.bySemanticsLabel(RegExp('قوة كلمة المرور')), findsNothing);
      handle.dispose();
    });
  });
}
