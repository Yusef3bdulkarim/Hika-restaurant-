import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/meal_selection.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/presentation/widgets/meal_swap_notice.dart';

const _cola = MenuItem(
  id: 'cola',
  categoryId: 'drinks',
  name: 'كوكاكولا',
  price: 20,
  isBestSeller: false,
  isNew: false,
  soldOut: true,
);

const _pizza = MenuItem(
  id: 'pizza',
  categoryId: 'pizza',
  name: 'بيتزا خضار',
  sizes: [ItemSize(key: SizeKey.large, price: 180, soldOut: false)],
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

const _swap = MealSwap(
  slotIndex: 1,
  out: MealOption(item: _cola, priceDiff: 0),
  picked: MealOption(
    item: _pizza,
    size: ItemSize(key: SizeKey.large, price: 180, soldOut: false),
    priceDiff: 0,
  ),
);

void main() {
  const colors = HikaColors.light;
  final l10n = lookupAppLocalizations(const Locale('ar'));
  final text = l10n.mealSwapNotice('كوكاكولا', 'بيتزا خضار كبير');

  Future<void> pump(WidgetTester tester, {double textScale = 1}) =>
      tester.pumpWidget(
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
          home: const Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: MealSwapNotice(swap: _swap),
            ),
          ),
        ),
      );

  group('MealSwapNotice', () {
    testWidgets('should name the out pick and the new pick when it shows', (
      tester,
    ) async {
      // Act
      await pump(tester);

      // Assert
      expect(find.text(text), findsOneWidget);
      expect(
        tester.widget<Text>(find.text(text)).style!.color,
        colors.textPrimary,
      );
    });

    testWidgets('should be a live region when it shows', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester);

      // Assert
      expect(
        tester.getSemantics(find.text(text)),
        isSemantics(label: text, isLiveRegion: true),
      );
      semantics.dispose();
    });

    testWidgets('should not overflow at font 1.3 when it shows', (
      tester,
    ) async {
      // Act
      await pump(tester, textScale: 1.3);

      // Assert
      expect(tester.takeException(), isNull);
    });
  });
}
