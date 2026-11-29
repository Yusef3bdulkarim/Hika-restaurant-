import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_pressable.dart';
import 'package:hika_app/core/widgets/star_rating.dart';

void main() {
  const colors = HikaColors.light;

  void noop(int _) {}

  Future<void> pump(WidgetTester tester, StarRating rating) =>
      tester.pumpWidget(
        MaterialApp(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Center(child: rating),
        ),
      );

  // Stars in build order: star 1 first.
  List<HikaIcon> stars(WidgetTester tester) =>
      tester.widgetList<HikaIcon>(find.byType(HikaIcon)).toList();

  Finder star(int n) => find.byType(HikaPressable).at(n - 1);

  group('StarRating', () {
    testWidgets('should fill stars up to value', (tester) async {
      // Arrange + Act
      await pump(tester, StarRating(value: 3, onChanged: noop));

      // Assert
      final icons = stars(tester);
      expect(icons.map((s) => s.filled), [true, true, true, false, false]);
      expect(icons.first.color, colors.star);
      expect(icons.last.color, colors.borderStrong);
      expect(icons.first.size, 40);
    });

    testWidgets('should fill no star when value is 0', (tester) async {
      // Arrange + Act
      await pump(tester, StarRating(value: 0, onChanged: noop));

      // Assert
      expect(stars(tester).where((s) => s.filled), isEmpty);
    });

    testWidgets('should call onChanged with n when star n is tapped', (
      tester,
    ) async {
      // Arrange
      final values = <int>[];
      await pump(tester, StarRating(value: 0, onChanged: values.add));

      // Act
      await tester.tap(star(2));
      await tester.tap(star(5));

      // Assert
      expect(values, [2, 5]);
    });

    testWidgets('should give each star a 48 touch area', (tester) async {
      // Arrange + Act
      await pump(tester, StarRating(value: 0, onChanged: noop));

      // Assert
      for (var n = 1; n <= StarRating.maxStars; n++) {
        expect(tester.getSize(star(n)), const Size.square(48));
      }
    });

    testWidgets('should put star 1 on the right in RTL', (tester) async {
      // Arrange + Act (the app is forced to `ar`, so RTL)
      await pump(tester, StarRating(value: 1, onChanged: noop));

      // Assert
      expect(
        tester.getCenter(star(1)).dx,
        greaterThan(tester.getCenter(star(5)).dx),
      );
    });

    testWidgets('should label each star «n من 5، …»', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, StarRating(value: 4, onChanged: noop));

      // Assert: only the chosen star reads as checked.
      const labels = [
        '1 من 5، سيئ جداً',
        '2 من 5، سيئ',
        '3 من 5، مقبول',
        '4 من 5، جيد',
        '5 من 5، ممتاز',
      ];
      for (var n = 1; n <= StarRating.maxStars; n++) {
        expect(
          tester.getSemantics(star(n)),
          isSemantics(
            label: labels[n - 1],
            isButton: true,
            hasCheckedState: true,
            isChecked: n == 4,
            isInMutuallyExclusiveGroup: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
      }
      semantics.dispose();
    });

    testWidgets('should ignore taps when onChanged is null', (tester) async {
      // Arrange
      await pump(tester, const StarRating(value: 2, onChanged: null));

      // Act
      await tester.tap(star(4));
      await tester.pump();

      // Assert
      for (var n = 1; n <= StarRating.maxStars; n++) {
        expect(tester.widget<HikaPressable>(star(n)).onTap, isNull);
      }
      expect(stars(tester).where((s) => s.filled).length, 2);
    });
  });
}
