import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/presentation/widgets/best_seller_card.dart';
import 'package:hika_app/features/menu/presentation/widgets/best_sellers_row.dart';
import 'package:hika_app/features/menu/presentation/widgets/quick_add_button.dart';

import '../../../../helpers/mock_cart_bloc.dart';

const _simple = MenuItem(
  id: 'b1',
  categoryId: 'cat',
  name: 'بطاطس',
  price: 30,
  isBestSeller: true,
  isNew: false,
  soldOut: false,
);

const _sized = MenuItem(
  id: 'b2',
  categoryId: 'cat',
  name: 'بيتزا',
  sizes: [
    ItemSize(key: SizeKey.small, price: 100, soldOut: false),
    ItemSize(key: SizeKey.large, price: 140, soldOut: false),
  ],
  isBestSeller: true,
  isNew: false,
  soldOut: false,
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));
  final now = DateTime(2026, 12, 19, 13);

  /// Pumps the row and returns the items it asked to open.
  Future<List<MenuItem>> pump(WidgetTester tester) async {
    final opened = <MenuItem>[];
    await tester.pumpWidget(
      BlocProvider<CartBloc>.value(
        value: mockCartBloc(),
        child: MaterialApp(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: BestSellersRow(
                items: const [_simple, _sized],
                now: now,
                onOpen: opened.add,
              ),
            ),
          ),
        ),
      ),
    );
    return opened;
  }

  group('BestSellersRow', () {
    testWidgets('should show one card per item in order when it has items', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      final cards = tester.widgetList<BestSellerCard>(
        find.byType(BestSellerCard),
      );
      expect([for (final card in cards) card.item], [_simple, _sized]);
    });

    testWidgets('should open the item when its card is tapped', (tester) async {
      // Arrange
      final opened = await pump(tester);

      // Act
      await tester.tap(find.text(l10n.money(30)));

      // Assert
      expect(opened, [_simple]);
    });

    testWidgets('should open the item when the plus of a sized item is '
        'tapped', (tester) async {
      // Arrange
      final opened = await pump(tester);

      // Act
      await tester.tap(find.bySemanticsLabel(l10n.menuChooseSize(_sized.name)));

      // Assert
      expect(opened, [_sized]);
    });

    testWidgets('should show the quick add when the item has nothing to '
        'choose', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      final button = tester.widget<QuickAddButton>(find.byType(QuickAddButton));
      expect(button.item, _simple);
    });
  });
}
