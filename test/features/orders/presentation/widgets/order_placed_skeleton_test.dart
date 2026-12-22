import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/skeleton.dart';
import 'package:hika_app/features/orders/presentation/widgets/order_placed_skeleton.dart';

void main() {
  /// Pumps the skeleton 328 wide, as on a 360 screen. One frame: the shimmer
  /// never settles.
  Future<void> pump(WidgetTester tester, {double textScale = 1}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: const Material(
            child: Center(
              child: SizedBox(width: 328, child: OrderPlacedSkeleton()),
            ),
          ),
        ),
      ),
    );
  }

  group('OrderPlacedSkeleton', () {
    testWidgets('should draw a label bar and a value bar when built', (
      tester,
    ) async {
      await pump(tester);

      expect(
        find.byType(SkeletonBox),
        findsNWidgets(OrderPlacedSkeleton.rowCount * 2),
      );
    });

    testWidgets('should be read once as loading when a reader is on', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();

      await pump(tester);

      expect(find.bySemanticsLabel('جار التحميل'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('should not overflow when the font is at 130 %', (
      tester,
    ) async {
      await pump(tester, textScale: 1.3);

      expect(tester.takeException(), isNull);
    });
  });
}
