import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_icon_button.dart';
import 'package:hika_app/core/widgets/hika_network_image.dart';
import 'package:hika_app/core/widgets/hika_pressable.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/presentation/widgets/meal_swap_sheet.dart';

const _chicken = MenuItem(
  id: 'chicken',
  categoryId: 'rockets',
  name: 'صاروخ فراخ',
  price: 90,
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

const _beef = MenuItem(
  id: 'beef',
  categoryId: 'rockets',
  name: 'صاروخ لحمة',
  price: 120,
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

const _sausage = MenuItem(
  id: 'sausage',
  categoryId: 'rockets',
  name: 'صاروخ سجق',
  price: 90,
  isBestSeller: false,
  isNew: false,
  soldOut: true,
);

const _chickenOption = MealOption(item: _chicken, priceDiff: 0);
const _beefOption = MealOption(item: _beef, priceDiff: 30);
const _sausageOption = MealOption(item: _sausage, priceDiff: 0);

const _slotName = 'الصاروخ';

const _slot = MealSlot(
  name: _slotName,
  fixed: false,
  options: [_chickenOption, _beefOption, _sausageOption],
  defaultOption: _chickenOption,
);

const _openText = 'فتح';

/// [text] outside the thumbs: a thumb with no photo shows the name too.
Finder _rowText(String text) => find.byElementPredicate(
  (element) =>
      element.widget is Text &&
      (element.widget as Text).data == text &&
      element.findAncestorWidgetOfExactType<HikaNetworkImage>() == null,
);

/// The tappable row that holds [name].
Finder _row(String name) =>
    find.ancestor(of: _rowText(name), matching: find.byType(HikaPressable));

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));

  /// Pumps a button that opens the sheet with [_chickenOption] checked, taps
  /// it and returns the list the sheet result is added to once it closes.
  Future<List<MealOption?>> open(
    WidgetTester tester, {
    double textScale = 1,
  }) async {
    final results = <MealOption?>[];
    await tester.pumpWidget(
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
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => results.add(
                await showMealSwapSheet(
                  context,
                  slot: _slot,
                  current: _chickenOption,
                ),
              ),
              child: const Text(_openText),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text(_openText));
    await tester.pumpAndSettle();
    return results;
  }

  group('showMealSwapSheet', () {
    testWidgets('should show the title as a route header when it opens', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await open(tester);

      // Assert
      expect(
        tester.getSemantics(find.text(l10n.mealSwapTitle(_slotName))),
        isSemantics(
          label: l10n.mealSwapTitle(_slotName),
          isHeader: true,
          namesRoute: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('should show the price line when it opens', (tester) async {
      // Act
      await open(tester);

      // Assert
      expect(find.text(l10n.mealSwapSubtitle), findsOneWidget);
    });

    testWidgets('should show every option in data order when it opens', (
      tester,
    ) async {
      // Act
      await open(tester);

      // Assert
      final chickenY = tester.getTopLeft(_rowText(_chicken.name)).dy;
      final beefY = tester.getTopLeft(_rowText(_beef.name)).dy;
      final sausageY = tester.getTopLeft(_rowText(_sausage.name)).dy;
      expect(chickenY, lessThan(beefY));
      expect(beefY, lessThan(sausageY));
    });

    testWidgets('should show no extra label when an option is free', (
      tester,
    ) async {
      // Act
      await open(tester);

      // Assert
      expect(
        find.descendant(
          of: _row(_chicken.name),
          matching: find.text(l10n.mealSwapNoExtra),
        ),
        findsOneWidget,
      );
    });

    testWidgets('should show the extra price when an option costs more', (
      tester,
    ) async {
      // Act
      await open(tester);

      // Assert
      expect(
        find.descendant(
          of: _row(_beef.name),
          matching: find.text(l10n.mealSwapExtra(l10n.money(30))),
        ),
        findsOneWidget,
      );
    });

    testWidgets('should show the sold out label when an option is out', (
      tester,
    ) async {
      // Act
      await open(tester);

      // Assert
      expect(
        find.descendant(
          of: _row(_sausage.name),
          matching: find.text(l10n.menuSoldOutToday),
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'should read an option as a checked radio when it is the current one',
      (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await open(tester);

        // Assert
        expect(
          tester.getSemantics(_row(_chicken.name)),
          isSemantics(
            label: '${_chicken.name}\n${l10n.mealSwapNoExtra}',
            isButton: true,
            hasCheckedState: true,
            isChecked: true,
            isInMutuallyExclusiveGroup: true,
            hasTapAction: true,
          ),
        );
        semantics.dispose();
      },
    );

    testWidgets(
      'should read an option as not checked when it is not the current one',
      (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await open(tester);

        // Assert
        expect(
          tester.getSemantics(_row(_beef.name)),
          isSemantics(
            label: '${_beef.name}\n${l10n.mealSwapExtra(l10n.money(30))}',
            isButton: true,
            hasCheckedState: true,
            isChecked: false,
            isInMutuallyExclusiveGroup: true,
            hasTapAction: true,
          ),
        );
        semantics.dispose();
      },
    );

    testWidgets('should return the option and close when an option is tapped', (
      tester,
    ) async {
      // Arrange
      final results = await open(tester);

      // Act
      await tester.tap(_row(_beef.name));
      await tester.pumpAndSettle();

      // Assert
      expect(results, [_beefOption]);
      expect(find.text(l10n.mealSwapTitle(_slotName)), findsNothing);
    });

    testWidgets('should stay open when a sold out option is tapped', (
      tester,
    ) async {
      // Arrange
      final results = await open(tester);

      // Act
      await tester.tap(_row(_sausage.name));
      await tester.pumpAndSettle();

      // Assert
      expect(results, isEmpty);
      expect(find.text(l10n.mealSwapTitle(_slotName)), findsOneWidget);
    });

    testWidgets('should return null when the close button is tapped', (
      tester,
    ) async {
      // Arrange
      final results = await open(tester);

      // Act
      await tester.tap(find.byType(HikaIconButton));
      await tester.pumpAndSettle();

      // Assert
      expect(results, [null]);
      expect(find.text(l10n.mealSwapTitle(_slotName)), findsNothing);
    });

    testWidgets('should not overflow at font 1.3 when it opens', (
      tester,
    ) async {
      // Act
      await open(tester, textScale: 1.3);

      // Assert
      expect(tester.takeException(), isNull);
    });
  });
}
