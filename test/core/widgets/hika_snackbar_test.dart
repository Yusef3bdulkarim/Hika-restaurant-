import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_radii.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_link_button.dart';
import 'package:hika_app/core/widgets/hika_snackbar.dart';

void main() {
  const colors = HikaColors.light;
  const message = 'تمت الإضافة إلى السلة';
  const action = 'عرض السلة';

  void noop() {}

  late BuildContext context;

  Future<void> pump(WidgetTester tester, {bool reduceMotion = false}) =>
      tester.pumpWidget(
        MaterialApp(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (outer) => MediaQuery(
              data: MediaQuery.of(outer)
                  .copyWith(disableAnimations: reduceMotion),
              child: Scaffold(
                body: Builder(
                  builder: (inner) {
                    context = inner;
                    return const SizedBox.expand();
                  },
                ),
              ),
            ),
          ),
        ),
      );

  Finder icon(HikaIcons value) =>
      find.byWidgetPredicate((w) => w is HikaIcon && w.icon == value);

  group('showHikaSnackbar', () {
    testWidgets('should show message on textPrimary with md radius', (
      tester,
    ) async {
      // Arrange
      await pump(tester);

      // Act
      showHikaSnackbar(context, message);
      await tester.pumpAndSettle();

      // Assert
      final box = tester.widget<DecoratedBox>(
        find
            .ancestor(
              of: find.text(message),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.color, colors.textPrimary);
      expect(decoration.borderRadius, BorderRadius.circular(HikaRadii.md));
      expect(
        tester.widget<Text>(find.text(message)).style!.color,
        colors.onPrimary,
      );
    });

    testWidgets('should show no icon when tone is plain', (tester) async {
      // Arrange
      await pump(tester);

      // Act
      showHikaSnackbar(context, message);
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(HikaIcon), findsNothing);
    });

    // (tone, icon, icon color) from HO-C-Feedback: tint stroke on the dark box.
    final tones = <(HikaSnackbarTone, HikaIcons, Color)>[
      (HikaSnackbarTone.success, HikaIcons.success, colors.successBg),
      (HikaSnackbarTone.error, HikaIcons.error, colors.errorBg),
    ];
    for (final (tone, glyph, color) in tones) {
      testWidgets(
        'should show the ${tone.name} icon when tone is ${tone.name}',
        (tester) async {
          // Arrange
          await pump(tester);

          // Act
          showHikaSnackbar(context, message, tone: tone);
          await tester.pumpAndSettle();

          // Assert
          expect(find.byType(HikaIcon), findsOneWidget);
          expect(tester.widget<HikaIcon>(icon(glyph)).color, color);
        },
      );
    }

    testWidgets('should call onAction and hide when the action is tapped', (
      tester,
    ) async {
      // Arrange
      await pump(tester);
      var taps = 0;
      showHikaSnackbar(
        context,
        message,
        actionLabel: action,
        onAction: () => taps++,
      );
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();

      // Assert
      expect(taps, 1);
      expect(find.text(message), findsNothing);
    });

    testWidgets('should call onAction once when the action is tapped twice', (
      tester,
    ) async {
      // Arrange
      await pump(tester);
      var taps = 0;
      showHikaSnackbar(
        context,
        message,
        actionLabel: action,
        onAction: () => taps++,
      );
      await tester.pumpAndSettle();

      // Act: the second tap lands while the snackbar animates out.
      await tester.tap(find.text(action));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text(action), warnIfMissed: false);
      await tester.pumpAndSettle();

      // Assert
      expect(taps, 1);
    });

    testWidgets('should hide after 4 s when shown', (tester) async {
      // Arrange
      await pump(tester);
      showHikaSnackbar(context, message);
      await tester.pumpAndSettle();

      // Act + Assert: still there just before 4 s, gone after.
      await tester.pump(const Duration(milliseconds: 3900));
      expect(find.text(message), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(find.text(message), findsNothing);
    });

    testWidgets('should hide after 4 s even with an action', (tester) async {
      // Arrange
      await pump(tester);
      showHikaSnackbar(context, message, actionLabel: action, onAction: noop);
      await tester.pumpAndSettle();

      // Act
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(message), findsNothing);
    });

    testWidgets('should replace the current snackbar when a new one is shown', (
      tester,
    ) async {
      // Arrange
      await pump(tester);
      showHikaSnackbar(context, 'الأول');
      await tester.pumpAndSettle();

      // Act
      showHikaSnackbar(context, message);
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('الأول'), findsNothing);
      expect(find.text(message), findsOneWidget);
    });

    testWidgets('should give the action a 48 touch area', (tester) async {
      // Arrange
      await pump(tester);

      // Act
      showHikaSnackbar(context, message, actionLabel: action, onAction: noop);
      await tester.pumpAndSettle();

      // Assert
      final size = tester.getSize(find.byType(HikaLinkButton));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    });

    testWidgets('should use primaryTint for the action', (tester) async {
      // Arrange
      await pump(tester);

      // Act
      showHikaSnackbar(context, message, actionLabel: action, onAction: noop);
      await tester.pumpAndSettle();

      // Assert
      expect(
        tester.widget<Text>(find.text(action)).style!.color,
        colors.primaryTint,
      );
    });

    testWidgets('should not animate when animations are disabled', (
      tester,
    ) async {
      // Arrange
      await pump(tester, reduceMotion: true);

      // Act
      showHikaSnackbar(context, message);
      await tester.pump();

      // Assert
      expect(find.text(message), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('showHikaUndoSnackbar', () {
    testWidgets('should stay 6 s when it is an undo snackbar', (tester) async {
      // Arrange
      await pump(tester);
      showHikaUndoSnackbar(context, message, noop);
      await tester.pumpAndSettle();

      // Act + Assert: still there after 5.9 s, gone after 6 s.
      await tester.pump(const Duration(milliseconds: 5900));
      expect(find.text(message), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(find.text(message), findsNothing);
    });

    testWidgets('should call onUndo when «تراجع» is tapped', (tester) async {
      // Arrange
      await pump(tester);
      var undos = 0;
      showHikaUndoSnackbar(context, message, () => undos++);
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text('تراجع'));
      await tester.pumpAndSettle();

      // Assert
      expect(undos, 1);
    });
  });
}
