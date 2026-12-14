import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/presentation/widgets/meal_sold_out_block.dart';
import 'package:hika_app/features/menu/presentation/widgets/other_meal_card.dart';
import 'package:hika_app/features/menu/presentation/widgets/sold_out_line.dart';

Meal _meal(String id, String name) =>
    Meal(id: id, name: name, price: 160, soldOut: false, slots: const []);

final _others = [
  _meal('single', 'وجبة الفرد'),
  _meal('duo', 'وجبة الاتنين'),
  _meal('family', 'وجبة العيلة الكبيرة مع بيتزا وفطير وحاجة ساقعة'),
];

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));

  /// The block in a 320 wide column, like the sheet.
  Future<void> pump(
    WidgetTester tester,
    List<Meal> others, {
    ValueChanged<Meal>? onOtherTap,
    double textScale = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: 320,
            child: MealSoldOutBlock(
              others: others,
              onOtherTap: onOtherTap ?? (_) {},
            ),
          ),
        ),
      ),
    ),
  );

  group('MealSoldOutBlock', () {
    group('out line', () {
      testWidgets(
        'should show the meal back tomorrow line when there are other meals',
        (tester) async {
          // Act
          await pump(tester, _others);

          // Assert
          expect(
            tester.widget<SoldOutLine>(find.byType(SoldOutLine)).text,
            l10n.mealSoldOutLine,
          );
        },
      );

      testWidgets('should show the line when there are no other meals', (
        tester,
      ) async {
        // Act
        await pump(tester, const []);

        // Assert
        expect(find.text(l10n.mealSoldOutLine), findsOneWidget);
      });
    });

    group('other meals', () {
      testWidgets(
        'should show the title and one card per meal when there are 3',
        (tester) async {
          // Act
          await pump(tester, _others);

          // Assert
          expect(find.text(l10n.mealOthersTitle), findsOneWidget);
          expect(find.byType(OtherMealCard), findsNWidgets(3));
        },
      );

      testWidgets('should read the title as a header when it shows', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, _others);

        // Assert
        expect(
          tester.getSemantics(find.text(l10n.mealOthersTitle)),
          isSemantics(label: l10n.mealOthersTitle, isHeader: true),
        );
        semantics.dispose();
      });

      testWidgets('should keep a third of the row when there is one card', (
        tester,
      ) async {
        // Act
        await pump(tester, [_others.first]);

        // Assert: 320 less 2 gaps of 10, over 3 slots.
        expect(find.byType(OtherMealCard), findsOneWidget);
        expect(tester.getSize(find.byType(OtherMealCard)).width, 100);
      });

      testWidgets('should show no title nor cards when there are none', (
        tester,
      ) async {
        // Act
        await pump(tester, const []);

        // Assert
        expect(find.text(l10n.mealOthersTitle), findsNothing);
        expect(find.byType(OtherMealCard), findsNothing);
      });

      testWidgets(
        'should call onOtherTap with its meal when a card is tapped',
        (tester) async {
          // Arrange
          Meal? tapped;
          await pump(tester, _others, onOtherTap: (meal) => tapped = meal);

          // Act
          await tester.tap(find.byType(OtherMealCard).at(1));
          await tester.pumpAndSettle();

          // Assert
          expect(tapped, _others[1]);
        },
      );
    });

    testWidgets('should not overflow when at font 1.3 at 320 wide', (
      tester,
    ) async {
      // Act
      await pump(tester, _others, textScale: 1.3);

      // Assert
      expect(tester.takeException(), isNull);
    });
  });
}
