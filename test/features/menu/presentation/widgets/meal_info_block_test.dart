import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_badge.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/presentation/widgets/meal_info_block.dart';

const _name = 'وجبة العيلة';

const _pizza = MenuItem(
  id: 'pizza',
  categoryId: 'pizza',
  name: 'بيتزا ميكس لحوم',
  sizes: [
    ItemSize(key: SizeKey.medium, price: 150, soldOut: false),
    ItemSize(key: SizeKey.large, price: 200, soldOut: false),
  ],
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

const _rocket = MenuItem(
  id: 'rocket',
  categoryId: 'rockets',
  name: 'صاروخ فراخ',
  price: 90,
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

const _drink = MenuItem(
  id: 'drink',
  categoryId: 'drinks',
  name: 'بيبسي',
  price: 20,
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

const _pizzaMedium = MealOption(
  item: _pizza,
  size: ItemSize(key: SizeKey.medium, price: 150, soldOut: false),
  priceDiff: 0,
);
const _rocketOption = MealOption(item: _rocket, priceDiff: 0);
const _drinkOption = MealOption(item: _drink, priceDiff: 0);

Meal _meal({int? oldPrice}) => Meal(
  id: 'family',
  name: _name,
  price: 250,
  oldPrice: oldPrice,
  soldOut: false,
  slots: const [
    MealSlot(
      name: 'البيتزا',
      fixed: true,
      options: [_pizzaMedium],
      defaultOption: _pizzaMedium,
    ),
    MealSlot(
      name: 'الصاروخ',
      fixed: false,
      options: [_rocketOption, _drinkOption],
      defaultOption: _rocketOption,
    ),
  ],
);

void main() {
  const colors = HikaColors.light;
  final l10n = lookupAppLocalizations(const Locale('ar'));

  Future<void> pump(
    WidgetTester tester,
    Meal meal, {
    List<MealOption> picks = const [_pizzaMedium, _rocketOption],
    bool isOut = false,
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
          child: MealInfoBlock(meal: meal, picks: picks, isOut: isOut),
        ),
      ),
    ),
  );

  Text textOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text));

  group('MealInfoBlock', () {
    group('name', () {
      testWidgets('should show the name as a header when it builds', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, _meal());

        // Assert
        expect(
          tester.getSemantics(find.text(_name)),
          isSemantics(label: _name, isHeader: true),
        );
        semantics.dispose();
      });
    });

    group('picks line', () {
      testWidgets(
        'should join the picks with the size word when a pick has a size',
        (tester) async {
          // Act
          await pump(tester, _meal());

          // Assert
          expect(
            find.text('بيتزا ميكس لحوم متوسط + صاروخ فراخ'),
            findsOneWidget,
          );
        },
      );

      testWidgets('should follow the selection when a pick changes', (
        tester,
      ) async {
        // Act
        await pump(tester, _meal(), picks: const [_pizzaMedium, _drinkOption]);

        // Assert
        expect(find.text('بيتزا ميكس لحوم متوسط + بيبسي'), findsOneWidget);
        expect(find.textContaining('صاروخ فراخ'), findsNothing);
      });

      testWidgets('should show no picks line when there are no picks', (
        tester,
      ) async {
        // Act
        await pump(tester, _meal(), picks: const []);

        // Assert
        expect(find.textContaining('+'), findsNothing);
        expect(find.text(_name), findsOneWidget);
      });
    });

    group('price and saving', () {
      testWidgets('should strike the old price when it has one', (
        tester,
      ) async {
        // Act
        await pump(tester, _meal(oldPrice: 300));

        // Assert
        expect(
          textOf(tester, l10n.money(300)).style!.decoration,
          TextDecoration.lineThrough,
        );
      });

      testWidgets('should show the positive saving badge when it has one', (
        tester,
      ) async {
        // Act
        await pump(tester, _meal(oldPrice: 300));

        // Assert
        final badge = tester.widget<HikaBadge>(find.byType(HikaBadge));
        expect(badge.label, l10n.menuMealSaving(l10n.money(50)));
        expect(badge.tone, HikaBadgeTone.positive);
      });

      testWidgets('should show the price in positiveDeep when it has one', (
        tester,
      ) async {
        // Act
        await pump(tester, _meal(oldPrice: 300));

        // Assert
        expect(
          textOf(tester, l10n.money(250)).style!.color,
          colors.positiveDeep,
        );
      });

      testWidgets('should hide the old price and saving when it has none', (
        tester,
      ) async {
        // Act
        await pump(tester, _meal());

        // Assert
        expect(find.byType(HikaBadge), findsNothing);
        expect(find.text(l10n.money(300)), findsNothing);
      });

      testWidgets('should show the price in textPrimary when it has none', (
        tester,
      ) async {
        // Act
        await pump(tester, _meal());

        // Assert
        expect(
          textOf(tester, l10n.money(250)).style!.color,
          colors.textPrimary,
        );
      });

      testWidgets('should read the old price with its label when it has one', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, _meal(oldPrice: 300));

        // Assert
        expect(
          find.bySemanticsLabel(l10n.menuOldPriceLabel(l10n.money(300))),
          findsOneWidget,
        );
        semantics.dispose();
      });
    });

    group('meal out', () {
      testWidgets('should show the neutral sold out badge when it is out', (
        tester,
      ) async {
        // Act
        await pump(tester, _meal(), isOut: true);

        // Assert
        final badge = tester.widget<HikaBadge>(find.byType(HikaBadge));
        expect(badge.label, l10n.menuMealSoldOutToday);
        expect(badge.tone, HikaBadgeTone.neutral);
      });

      testWidgets('should show the price in textSecondary when it is out', (
        tester,
      ) async {
        // Act
        await pump(tester, _meal(oldPrice: 300), isOut: true);

        // Assert
        expect(
          textOf(tester, l10n.money(250)).style!.color,
          colors.textSecondary,
        );
      });

      testWidgets('should show no sold out badge when it is not out', (
        tester,
      ) async {
        // Act
        await pump(tester, _meal());

        // Assert
        expect(find.text(l10n.menuMealSoldOutToday), findsNothing);
      });
    });

    for (final isOut in [false, true]) {
      testWidgets('should not overflow at font 1.3 when isOut is $isOut', (
        tester,
      ) async {
        // Act
        await pump(tester, _meal(oldPrice: 300), isOut: isOut, textScale: 1.3);

        // Assert
        expect(tester.takeException(), isNull);
      });
    }
  });
}
