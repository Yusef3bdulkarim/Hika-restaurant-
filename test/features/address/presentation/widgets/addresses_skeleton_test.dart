import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/skeleton.dart';
import 'package:hika_app/features/address/presentation/widgets/addresses_skeleton.dart';

void main() {
  const width = 328.0;

  /// Pumps one frame: the shimmer never settles.
  Future<void> pump(WidgetTester tester, {bool reduceMotion = false}) =>
      tester.pumpWidget(
        MaterialApp(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduceMotion),
            child: const Align(
              alignment: Alignment.topCenter,
              child: SizedBox(width: width, child: AddressesSkeleton()),
            ),
          ),
        ),
      );

  group('AddressesSkeleton', () {
    testWidgets('should draw three cards of a circle and four bars', (
      tester,
    ) async {
      // Act
      await pump(tester);

      // Assert: the bars and their gaps are 79 high, with 16 on each side and
      // 12 between the cards.
      expect(find.byType(HikaShimmer), findsNWidgets(3));
      expect(find.byType(SkeletonBox), findsNWidgets(3 * 5));
      expect(
        tester.getSize(find.byType(AddressesSkeleton)).height,
        3 * (79 + 2 * 16) + 2 * 12,
      );
    });

    testWidgets('should draw the circle at the start and the bars beside it', (
      tester,
    ) async {
      // Act
      await pump(tester);

      // Assert
      final card = tester.getRect(find.byType(AddressesSkeleton));
      final boxes = find.byType(SkeletonBox);
      final circle = tester.getRect(boxes.at(0));
      final name = tester.getRect(boxes.at(1));
      expect(circle.size, const Size(40, 40));
      expect(circle.right, card.right - 16);
      expect(name.right, circle.left - 12);
      expect(name.width, moreOrLessEquals((width - 2 * 16 - 52) * 0.35));
    });

    testWidgets('should read as one «جار تحميل العناوين» node', (tester) async {
      // Act
      await pump(tester);

      // Assert
      expect(find.bySemanticsLabel('جار تحميل العناوين'), findsOneWidget);
      expect(find.bySemanticsLabel('جار التحميل'), findsNothing);
    });

    testWidgets('should stay still when animations are disabled', (
      tester,
    ) async {
      // Act
      await pump(tester, reduceMotion: true);

      // Assert
      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}
