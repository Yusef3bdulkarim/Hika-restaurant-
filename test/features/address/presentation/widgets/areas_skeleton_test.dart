import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/skeleton.dart';
import 'package:hika_app/features/address/presentation/widgets/areas_skeleton.dart';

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
              child: SizedBox(width: width, child: AreasSkeleton()),
            ),
          ),
        ),
      );

  group('AreasSkeleton', () {
    testWidgets('should draw a title and six rows of four bars', (
      tester,
    ) async {
      // Act
      await pump(tester);

      // Assert: the title block is 38 high, a row is 60.
      expect(find.byType(SkeletonBox), findsNWidgets(1 + 6 * 4));
      expect(tester.getSize(find.byType(AreasSkeleton)).height, 38 + 6 * 60);
    });

    testWidgets('should draw the name bars at the start and the fee bars at '
        'the end of a row', (tester) async {
      // Act
      await pump(tester);

      // Assert: the first row comes after the title bar.
      final row = tester.getRect(find.byType(AreasSkeleton));
      final boxes = find.byType(SkeletonBox);
      final name = tester.getRect(boxes.at(1));
      final fee = tester.getRect(boxes.at(3));
      expect(name.right, row.right);
      expect(name.width, moreOrLessEquals(width * 0.5 * 0.7));
      expect(fee.left, row.left);
      expect(fee.width, moreOrLessEquals(width * 0.25 * 0.7));
    });

    testWidgets('should read as one «جار تحميل المناطق» node', (tester) async {
      // Act
      await pump(tester);

      // Assert
      expect(find.bySemanticsLabel('جار تحميل المناطق'), findsOneWidget);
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
