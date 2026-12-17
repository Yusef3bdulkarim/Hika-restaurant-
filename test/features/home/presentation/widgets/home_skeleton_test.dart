import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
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

    testWidgets('should draw the points card as a circle, two lines, a bar '
        'and a line when built', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert: the card is 16 inside the margins, the lines share the row
      // with the 52 circle and a 12 gap.
      const inner = 375.0 - 2 * 16 - 2 * 16;
      const beside = inner - 52 - 12;
      final boxes = find.byType(SkeletonBox).evaluate().map((e) => e.size!);
      expect(boxes.skip(2).take(5), const [
        Size(52, 52),
        Size(beside * 0.4, 14),
        Size(beside * 0.6, 18),
        Size(inner, 6),
        Size(inner * 0.5, 12),
      ]);
    });

    testWidgets('should put the points card 16 under the banners with its '
        'shapes from the right when built', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      final banner = find.byType(SkeletonBox).first;
      final frame = find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox && (w.decoration as BoxDecoration).border != null,
      );
      final circle = find.byType(SkeletonBox).at(2);
      expect(
        tester.getTopRight(frame).dy,
        tester.getBottomRight(banner).dy + 16,
      );
      expect(tester.getTopRight(frame).dx, 375 - 16);
      expect(
        tester.getTopRight(circle),
        tester.getTopRight(frame) + const Offset(-16, 16),
      );
    });

    testWidgets('should keep the points card frame out of the shimmer when '
        'built', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      final frame = find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox && (w.decoration as BoxDecoration).border != null,
      );
      expect(
        (tester.widget<DecoratedBox>(frame).decoration as BoxDecoration).color,
        HikaColors.light.surface,
      );
      expect(
        find.ancestor(of: frame, matching: find.byType(HikaShimmer)),
        findsNothing,
      );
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
