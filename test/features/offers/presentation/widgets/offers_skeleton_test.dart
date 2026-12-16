import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/skeleton.dart';
import 'package:hika_app/features/offers/presentation/widgets/offers_skeleton.dart';

void main() {
  /// Pumps one frame: the shimmer never settles.
  Future<void> pump(
    WidgetTester tester, {
    bool reduceMotion = false,
    Size size = const Size(375, 709),
  }) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    return tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (outer) => MediaQuery(
            data: MediaQuery.of(outer)
                .copyWith(disableAnimations: reduceMotion),
            child: const Scaffold(body: OffersSkeleton()),
          ),
        ),
      ),
    );
  }

  Finder boxes(double height) =>
      find.byWidgetPredicate((w) => w is SkeletonBox && w.height == height);

  group('OffersSkeleton', () {
    testWidgets('should draw three chips over three tickets', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(boxes(36), findsNWidgets(3));
      expect(boxes(124), findsNWidgets(3));
      expect(
        tester.getBottomLeft(boxes(36).first).dy,
        lessThan(tester.getTopLeft(boxes(124).first).dy),
      );
    });

    testWidgets('should draw the tickets where the real ones go', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      final first = tester.getRect(boxes(124).first);
      final second = tester.getRect(boxes(124).at(1));
      expect((first.left, first.right), (16, 375 - 16));
      expect(second.top - first.bottom, 12);
    });

    testWidgets('should start the ticket lines at the right edge', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      final card = tester.getRect(boxes(124).first);
      final lines = find.descendant(
        of: find.byType(ClipRRect).first,
        matching: find.byType(FractionallySizedBox),
      );
      expect(lines, findsNWidgets(3));
      for (var i = 0; i < 3; i++) {
        final line = find.descendant(
          of: lines.at(i),
          matching: find.byType(DecoratedBox),
        );
        expect(tester.getRect(line).right, card.right - 16);
      }
    });

    testWidgets('should read as one «جار تحميل العروض» node', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester);

      // Assert
      expect(find.bySemanticsLabel('جار تحميل العروض'), findsOneWidget);
      expect(find.bySemanticsLabel('جار التحميل'), findsNothing);
      semantics.dispose();
    });

    testWidgets('should not overflow when the screen is small', (tester) async {
      // Arrange + Act
      await pump(tester, size: const Size(320, 300));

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
