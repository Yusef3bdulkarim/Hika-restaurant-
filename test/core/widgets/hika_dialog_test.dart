import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_radii.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_dialog.dart';

void main() {
  const colors = HikaColors.light;
  const title = 'تسجيل الخروج من الحساب';
  const message = 'السلة والنقاط محفوظة في حسابك';
  const action = 'تسجيل الخروج';
  const cancel = 'رجوع';

  late BuildContext context;

  Future<void> pump(
    WidgetTester tester, {
    bool reduceMotion = false,
    double textScale = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (outer) => MediaQuery(
          data: MediaQuery.of(outer).copyWith(
            disableAnimations: reduceMotion,
            textScaler: TextScaler.linear(textScale),
          ),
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

  // Not awaited before closing: the future completes only when the dialog
  // closes.
  Future<bool> show({bool destructive = false, bool backResult = false}) =>
      showHikaDialog(
        context,
        title: title,
        message: message,
        actionLabel: action,
        cancelLabel: cancel,
        destructive: destructive,
        backResult: backResult,
      );

  HikaButton button(WidgetTester tester, String label) => tester.widget(
    find.ancestor(of: find.text(label), matching: find.byType(HikaButton)),
  );

  group('showHikaDialog', () {
    testWidgets('should return true when the action is tapped', (tester) async {
      // Arrange
      await pump(tester);
      final result = show();
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();

      // Assert
      expect(await result, isTrue);
      expect(find.text(title), findsNothing);
    });

    testWidgets('should return false when cancel is tapped', (tester) async {
      // Arrange
      await pump(tester);
      final result = show();
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text(cancel));
      await tester.pumpAndSettle();

      // Assert
      expect(await result, isFalse);
      expect(find.text(title), findsNothing);
    });

    testWidgets('should return false when back is pressed', (tester) async {
      // Arrange
      await pump(tester);
      final result = show();
      await tester.pumpAndSettle();

      // Act
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Assert
      expect(await result, isFalse);
      expect(find.text(title), findsNothing);
    });

    testWidgets(
      'should return true when back is pressed and backResult is true',
      (tester) async {
        // Arrange
        await pump(tester);
        final result = show(backResult: true);
        await tester.pumpAndSettle();

        // Act
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        // Assert
        expect(await result, isTrue);
        expect(find.text(title), findsNothing);
      },
    );

    testWidgets(
      'should return false when cancel is tapped and backResult is true',
      (tester) async {
        // Arrange
        await pump(tester);
        final result = show(backResult: true);
        await tester.pumpAndSettle();

        // Act
        await tester.tap(find.text(cancel));
        await tester.pumpAndSettle();

        // Assert
        expect(await result, isFalse);
      },
    );

    testWidgets('should not close when the scrim is tapped', (tester) async {
      // Arrange
      await pump(tester);
      show().ignore();
      await tester.pumpAndSettle();

      // Act
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(title), findsOneWidget);
    });

    testWidgets('should show a surface box with lg radius over the scrim', (
      tester,
    ) async {
      // Arrange
      await pump(tester);

      // Act
      show().ignore();
      await tester.pumpAndSettle();

      // Assert
      final box = tester.widget<DecoratedBox>(
        find
            .ancestor(of: find.text(title), matching: find.byType(DecoratedBox))
            .first,
      );
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.color, colors.surface);
      expect(decoration.borderRadius, BorderRadius.circular(HikaRadii.lg));
      final barriers = tester.widgetList<ModalBarrier>(
        find.byType(ModalBarrier),
      );
      expect(barriers.map((b) => b.color), contains(colors.scrim));
    });

    testWidgets('should use dangerTonal when destructive', (tester) async {
      // Arrange
      await pump(tester);

      // Act
      show(destructive: true).ignore();
      await tester.pumpAndSettle();

      // Assert
      expect(button(tester, action).variant, HikaButtonVariant.dangerTonal);
    });

    testWidgets('should use primary when not destructive', (tester) async {
      // Arrange
      await pump(tester);

      // Act
      show().ignore();
      await tester.pumpAndSettle();

      // Assert
      expect(button(tester, action).variant, HikaButtonVariant.primary);
    });

    testWidgets('should use a large secondary button for cancel', (
      tester,
    ) async {
      // Arrange
      await pump(tester);

      // Act
      show().ignore();
      await tester.pumpAndSettle();

      // Assert
      final cancelButton = button(tester, cancel);
      expect(cancelButton.variant, HikaButtonVariant.secondary);
      expect(cancelButton.size, HikaButtonSize.large);
      expect(button(tester, action).size, HikaButtonSize.large);
    });

    testWidgets('should put the action above cancel', (tester) async {
      // Arrange
      await pump(tester);

      // Act
      show().ignore();
      await tester.pumpAndSettle();

      // Assert
      expect(
        tester.getCenter(find.text(action)).dy,
        lessThan(tester.getCenter(find.text(cancel)).dy),
      );
    });

    testWidgets('should name the route with the title', (tester) async {
      // Arrange
      final handle = tester.ensureSemantics();
      await pump(tester);

      // Act
      show().ignore();
      await tester.pumpAndSettle();

      // Assert
      expect(
        tester.getSemantics(find.text(title)),
        isSemantics(label: title, isHeader: true, namesRoute: true),
      );
      handle.dispose();
    });

    testWidgets('should scroll without overflow when the text is too tall', (
      tester,
    ) async {
      // Arrange
      tester.view.physicalSize = const Size(360, 400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pump(tester, textScale: 2);

      // Act
      show().ignore();
      await tester.pumpAndSettle();

      // Assert
      expect(tester.takeException(), isNull);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
    });

    testWidgets('should not animate when animations are disabled', (
      tester,
    ) async {
      // Arrange
      await pump(tester, reduceMotion: true);

      // Act
      show().ignore();
      await tester.pump();

      // Assert
      expect(find.text(title), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}
