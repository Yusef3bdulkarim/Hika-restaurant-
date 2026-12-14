import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_network_image.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/presentation/widgets/meal_slots_section.dart';

const _pizza = MenuItem(
  id: 'pizza',
  categoryId: 'pizza',
  name: 'بيتزا ميكس لحوم',
  sizes: [ItemSize(key: SizeKey.medium, price: 150, soldOut: false)],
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

const _fixedName = 'البيتزا';
const _rocketSlotName = 'الصاروخ';
const _drinkSlotName = 'المشروب';

const _slots = [
  MealSlot(
    name: _fixedName,
    fixed: true,
    options: [_pizzaMedium],
    defaultOption: _pizzaMedium,
  ),
  MealSlot(
    name: _rocketSlotName,
    fixed: false,
    options: [_rocketOption],
    defaultOption: _rocketOption,
  ),
  MealSlot(
    name: _drinkSlotName,
    fixed: false,
    options: [_drinkOption],
    defaultOption: _drinkOption,
  ),
];

const _picks = [_pizzaMedium, _rocketOption, _drinkOption];

/// [text] outside the thumbs: a thumb with no photo shows the pick name too.
Finder _pickText(String text) => find.byElementPredicate(
  (element) =>
      element.widget is Text &&
      (element.widget as Text).data == text &&
      element.findAncestorWidgetOfExactType<HikaNetworkImage>() == null,
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));

  Future<void> pump(
    WidgetTester tester, {
    ValueChanged<int>? onChange,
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
          child: MealSlotsSection(
            slots: _slots,
            picks: _picks,
            onChange: onChange,
          ),
        ),
      ),
    ),
  );

  group('MealSlotsSection', () {
    testWidgets('should show the title as a header when it builds', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, onChange: (_) {});

      // Assert
      expect(
        tester.getSemantics(find.text(l10n.mealSlotsTitle)),
        isSemantics(label: l10n.mealSlotsTitle, isHeader: true),
      );
      semantics.dispose();
    });

    testWidgets('should show each slot name and pick when it builds', (
      tester,
    ) async {
      // Act
      await pump(tester, onChange: (_) {});

      // Assert
      expect(find.text(_fixedName), findsOneWidget);
      expect(_pickText('بيتزا ميكس لحوم متوسط'), findsOneWidget);
      expect(find.text(_rocketSlotName), findsOneWidget);
      expect(_pickText('صاروخ فراخ'), findsOneWidget);
      expect(find.text(_drinkSlotName), findsOneWidget);
      expect(_pickText('بيبسي'), findsOneWidget);
    });

    testWidgets(
      'should show the fixed label and no change link when a slot is fixed',
      (tester) async {
        // Act
        await pump(tester, onChange: (_) {});

        // Assert
        expect(find.text(l10n.mealSlotFixed), findsOneWidget);
        expect(find.text(l10n.mealSlotChange), findsNWidgets(2));
        expect(
          find.bySemanticsLabel(l10n.mealSlotChangeLabel(_fixedName)),
          findsNothing,
        );
      },
    );

    testWidgets(
      'should read the change link with the slot name when a screen reader is on',
      (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, onChange: (_) {});

        // Assert
        expect(
          find.bySemanticsLabel(l10n.mealSlotChangeLabel(_rocketSlotName)),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(l10n.mealSlotChangeLabel(_drinkSlotName)),
          findsOneWidget,
        );
        semantics.dispose();
      },
    );

    testWidgets('should pass the slot index when its change link is tapped', (
      tester,
    ) async {
      // Arrange
      final tapped = <int>[];
      await pump(tester, onChange: tapped.add);

      // Act
      await tester.tap(find.text(l10n.mealSlotChange).last);
      await tester.pump();

      // Assert
      expect(tapped, [2]);
    });

    testWidgets('should show no change link when onChange is null', (
      tester,
    ) async {
      // Act
      await pump(tester);

      // Assert
      expect(find.text(l10n.mealSlotChange), findsNothing);
      expect(_pickText('صاروخ فراخ'), findsOneWidget);
    });

    for (final readOnly in [false, true]) {
      testWidgets(
        'should not overflow at font 1.3 when read only is $readOnly',
        (tester) async {
          // Act
          await pump(
            tester,
            onChange: readOnly ? null : (_) {},
            textScale: 1.3,
          );

          // Assert
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
