import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/skeleton.dart';
import 'package:hika_app/features/home/presentation/widgets/home_skeleton.dart';

void main() {
  /// Pumps one frame on a [width] wide screen: the shimmer never settles.
  Future<void> pump(WidgetTester tester, {double width = 375}) {
    tester.view.physicalSize = Size(width, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    return tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: SingleChildScrollView(child: HomeSkeleton()),
        ),
      ),
    );
  }

  group('HomeSkeleton', () {
    testWidgets('should draw the banners, the tiles and the cards from top to '
        'bottom', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert: 4 tiles and 3 gaps of 10 fill the width between the margins.
      const tile = (375 - 2 * 16 - 3 * 10) / 4;
      final boxes = find.byType(SkeletonBox).evaluate().map((e) => e.size!);
      expect(boxes.where((s) => s == const Size(320, 200)), hasLength(2));
      expect(boxes.where((s) => s == const Size(tile, tile)), hasLength(8));
      expect(boxes.where((s) => s == const Size(156, 156)), hasLength(3));
      expect(boxes.toList().indexOf(const Size(320, 200)), 0);
      expect(boxes.last, const Size(156, 156));
    });

    testWidgets('should start each row at the right margin', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(tester.getTopRight(find.byType(SkeletonBox).first).dx, 375 - 16);
    });

    testWidgets('should read as one «جار التحميل» node', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester);

      // Assert
      expect(find.bySemanticsLabel('جار التحميل'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('should fit with no overflow when the phone is small', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, width: 320);

      // Assert
      expect(tester.takeException(), isNull);
    });
  });
}
