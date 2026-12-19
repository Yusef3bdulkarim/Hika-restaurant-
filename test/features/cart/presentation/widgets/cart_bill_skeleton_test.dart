import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/skeleton.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_bill_card.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_bill_skeleton.dart';

void main() {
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
              child: SizedBox(width: 328, child: CartBillSkeleton()),
            ),
          ),
        ),
      );

  group('CartBillSkeleton', () {
    testWidgets('should draw four rows over the divider and end with the '
        'total', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      final divider = tester.getCenter(find.byType(CartBillDivider)).dy;
      final boxes = find.byType(SkeletonBox);
      final centers = [
        for (var i = 0; i < boxes.evaluate().length; i++)
          tester.getCenter(boxes.at(i)).dy,
      ];
      expect(centers.where((y) => y < divider), hasLength(4 * 2));
      expect(centers.where((y) => y > divider), hasLength(2));
    });

    testWidgets('should start the bars at the right edge of the card', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester);

      // Assert: 16 padding and a 1 border.
      final card = tester.getRect(find.byType(CartBillSkeleton));
      final boxes = find.byType(SkeletonBox);
      expect(tester.getRect(boxes.first).right, card.right - 17);
      expect(
        tester.getRect(boxes.at(CartBillSkeleton.rowCount * 2)).right,
        card.right - 17,
      );
    });

    testWidgets('should read as one «جار تحميل السلة» node', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(find.bySemanticsLabel('جار تحميل السلة'), findsOneWidget);
      expect(find.bySemanticsLabel('جار التحميل'), findsNothing);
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
