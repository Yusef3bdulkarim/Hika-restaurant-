import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_network_image.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/presentation/widgets/other_meal_card.dart';

const _name = 'وجبة الفرد';

Meal _meal({int? oldPrice}) => Meal(
  id: 'single',
  name: _name,
  price: 160,
  oldPrice: oldPrice,
  soldOut: false,
  slots: const [],
);

void main() {
  const colors = HikaColors.light;
  final l10n = lookupAppLocalizations(const Locale('ar'));

  Future<void> pump(WidgetTester tester, Meal meal, {VoidCallback? onTap}) =>
      tester.pumpWidget(
        MaterialApp(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 104,
              child: OtherMealCard(meal: meal, onTap: onTap ?? () {}),
            ),
          ),
        ),
      );

  /// With no photo the photo shows the name too, and it comes first in the
  /// tree, so the title is the last match.
  Finder title() => find.text(_name).last;

  Text textOf(WidgetTester tester, Finder finder) =>
      tester.widget<Text>(finder);

  group('OtherMealCard', () {
    testWidgets(
      'should show the name and the photo when the meal has no photo url',
      (tester) async {
        // Act
        await pump(tester, _meal());

        // Assert
        expect(textOf(tester, title()).maxLines, 2);
        final photo = tester.widget<HikaNetworkImage>(
          find.byType(HikaNetworkImage),
        );
        expect((photo.url, photo.name), (null, _name));
      },
    );

    group('price', () {
      testWidgets('should show the price in green when it has an old price', (
        tester,
      ) async {
        // Act
        await pump(tester, _meal(oldPrice: 180));

        // Assert
        final price = textOf(tester, find.text(l10n.money(160)));
        expect(price.style!.color, colors.positiveDeep);
        expect(find.text(l10n.money(180)), findsNothing);
      });

      testWidgets(
        'should show the price in textPrimary when it has no old price',
        (tester) async {
          // Act
          await pump(tester, _meal());

          // Assert
          final price = textOf(tester, find.text(l10n.money(160)));
          expect(price.style!.color, colors.textPrimary);
        },
      );
    });

    testWidgets('should read name and price as one button label when built', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();
      final label = [_name, l10n.money(160)].join('\n');

      // Act
      await pump(tester, _meal());

      // Assert
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        isSemantics(label: label, isButton: true),
      );
      semantics.dispose();
    });

    testWidgets('should call onTap when the card is tapped', (tester) async {
      // Arrange
      var taps = 0;
      await pump(tester, _meal(), onTap: () => taps++);

      // Act
      await tester.tap(find.byType(OtherMealCard));
      await tester.pumpAndSettle();

      // Assert
      expect(taps, 1);
    });
  });
}
