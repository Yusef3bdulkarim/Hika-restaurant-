import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_favorite_button.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));
  const colors = HikaColors.light;

  /// Pumps [button] centered in an Arabic app.
  Future<void> pump(WidgetTester tester, ItemFavoriteButton button) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: Center(child: button)),
      ),
    );
  }

  HikaIcon heart(WidgetTester tester) =>
      tester.widget<HikaIcon>(find.byType(HikaIcon));

  /// The 40 circle behind the stage heart.
  Finder circle() => find.byWidgetPredicate(
    (w) => w is Container && w.decoration is ShapeDecoration,
  );

  Color circleColor(WidgetTester tester) =>
      (tester.widget<Container>(circle()).decoration! as ShapeDecoration)
          .color!;

  group('ItemFavoriteButton', () {
    for (final (name, button) in [
      ('stage', ItemFavoriteButton.stage(isFavorite: false, onPressed: () {})),
      ('bar', ItemFavoriteButton.bar(isFavorite: false, onPressed: () {})),
    ]) {
      testWidgets('should take a 48 touch area when it is the $name heart', (
        tester,
      ) async {
        // Act
        await pump(tester, button);

        // Assert
        expect(
          tester.getSize(find.byType(ItemFavoriteButton)),
          const Size.square(48),
        );
      });
    }

    testWidgets(
      'should show an outline heart in textPrimary when not a favorite',
      (tester) async {
        // Act
        await pump(
          tester,
          ItemFavoriteButton.stage(isFavorite: false, onPressed: () {}),
        );

        // Assert
        expect(heart(tester).icon, HikaIcons.heart);
        expect(heart(tester).filled, isFalse);
        expect(heart(tester).color, colors.textPrimary);
      },
    );

    testWidgets('should show a filled heart in primary when a favorite', (
      tester,
    ) async {
      // Act
      await pump(
        tester,
        ItemFavoriteButton.stage(isFavorite: true, onPressed: () {}),
      );

      // Assert
      expect(heart(tester).filled, isTrue);
      expect(heart(tester).color, colors.primary);
    });

    testWidgets('should read the add label when not a favorite', (
      tester,
    ) async {
      // Act
      await pump(
        tester,
        ItemFavoriteButton.bar(isFavorite: false, onPressed: () {}),
      );

      // Assert
      expect(find.bySemanticsLabel(l10n.itemFavoriteAdd), findsOneWidget);
      expect(find.bySemanticsLabel(l10n.itemFavoriteRemove), findsNothing);
    });

    testWidgets('should read the remove label when a favorite', (tester) async {
      // Act
      await pump(
        tester,
        ItemFavoriteButton.bar(isFavorite: true, onPressed: () {}),
      );

      // Assert
      expect(find.bySemanticsLabel(l10n.itemFavoriteRemove), findsOneWidget);
      expect(find.bySemanticsLabel(l10n.itemFavoriteAdd), findsNothing);
    });

    testWidgets('should call onPressed when tapped', (tester) async {
      // Arrange
      var taps = 0;
      await pump(
        tester,
        ItemFavoriteButton.stage(isFavorite: false, onPressed: () => taps++),
      );

      // Act
      await tester.tap(find.byType(ItemFavoriteButton));
      await tester.pump();

      // Assert
      expect(taps, 1);
    });

    testWidgets(
      'should show a 40 surface circle and a 22 heart when it is the stage heart',
      (tester) async {
        // Act
        await pump(
          tester,
          ItemFavoriteButton.stage(isFavorite: false, onPressed: () {}),
        );

        // Assert
        expect(tester.getSize(circle()), const Size.square(40));
        expect(circleColor(tester), colors.surface);
        expect(heart(tester).size, 22);
      },
    );

    testWidgets('should turn the circle surfaceMuted when pressed', (
      tester,
    ) async {
      // Arrange
      await pump(
        tester,
        ItemFavoriteButton.stage(isFavorite: false, onPressed: () {}),
      );

      // Act
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(ItemFavoriteButton)),
      );
      await tester.pump();

      // Assert
      expect(circleColor(tester), colors.surfaceMuted);
      await gesture.up();
    });

    testWidgets(
      'should show a bare 24 heart and no circle when it is the bar heart',
      (tester) async {
        // Act
        await pump(
          tester,
          ItemFavoriteButton.bar(isFavorite: false, onPressed: () {}),
        );

        // Assert
        expect(circle(), findsNothing);
        expect(heart(tester).size, 24);
      },
    );
  });
}
