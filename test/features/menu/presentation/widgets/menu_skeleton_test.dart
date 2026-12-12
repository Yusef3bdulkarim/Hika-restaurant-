import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/skeleton.dart';
import 'package:hika_app/features/menu/presentation/widgets/menu_item_row.dart';
import 'package:hika_app/features/menu/presentation/widgets/menu_skeleton.dart';

void main() {
  /// Pumps one frame: the shimmer never settles.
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
              child: const Scaffold(body: MenuSkeleton()),
            ),
          ),
        ),
      );

  Finder thumbs() => find.byWidgetPredicate(
    (w) =>
        w is SkeletonBox &&
        w.width == MenuItemRow.thumbSize &&
        w.height == MenuItemRow.thumbSize,
  );

  group('MenuSkeleton', () {
    testWidgets('should draw six rows when built', (tester) async {
      // Arrange
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      // Act
      await pump(tester);

      // Assert
      expect(thumbs(), findsNWidgets(MenuSkeleton.rowCount));
      expect(MenuSkeleton.rowCount, 6);
    });

    testWidgets('should read as one «جار التحميل» node when built', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester);

      // Assert
      expect(find.bySemanticsLabel('جار التحميل'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('should not overflow when the screen is small', (tester) async {
      // Arrange
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      // Act
      await pump(tester);

      // Assert
      expect(tester.takeException(), isNull);
    });

    testWidgets('should stay still when animations are disabled', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, reduceMotion: true);

      // Assert
      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}
