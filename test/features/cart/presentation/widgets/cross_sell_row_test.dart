import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/cart/presentation/widgets/cross_sell_card.dart';
import 'package:hika_app/features/cart/presentation/widgets/cross_sell_row.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

import '../../../../helpers/mock_cart_bloc.dart';

const _title = 'أضف إلى طلبك';

MenuItem _item(String id, String name, int price) => MenuItem(
  id: id,
  categoryId: 'sides',
  name: name,
  price: price,
  isBestSeller: false,
  isNew: false,
  soldOut: false,
  showInCart: true,
);

final _can = _item('can', 'كانز', 20);
final _fries = _item('fries', 'باكيت بطاطس كبير بالجبنة الشيدر', 30);
final _cheese = _item('cheese', 'صوص جبنة', 15);

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));
  final now = DateTime(2026, 12, 19, 13);

  /// Pumps the row on a 360 wide screen and returns the items it asked to
  /// open.
  Future<List<MenuItem>> pump(
    WidgetTester tester, {
    required List<MenuItem> items,
    CartState cart = const CartState(),
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final opened = <MenuItem>[];
    await tester.pumpWidget(
      BlocProvider<CartBloc>.value(
        value: mockCartBloc(initial: cart),
        child: MaterialApp(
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
            body: SingleChildScrollView(
              child: CrossSellRow(items: items, now: now, onOpen: opened.add),
            ),
          ),
        ),
      ),
    );
    return opened;
  }

  group('CrossSellRow', () {
    testWidgets('should show the title over the cards when it has items', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, items: [_can]);

      // Assert
      expect(
        tester.getBottomLeft(find.text(_title)).dy,
        lessThan(tester.getTopLeft(find.byType(CrossSellCard)).dy),
      );
    });

    testWidgets('should show one card per item in order when it has items', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, items: [_can, _fries, _cheese]);

      // Assert
      final cards = tester.widgetList<CrossSellCard>(
        find.byType(CrossSellCard),
      );
      expect([for (final card in cards) card.item], [_can, _fries, _cheese]);
    });

    testWidgets('should show the name and the price of every item when it has '
        'items', (tester) async {
      // Arrange + Act
      await pump(tester, items: [_can, _cheese]);

      // Assert: the placeholder of the photo shows the name too.
      for (final item in [_can, _cheese]) {
        expect(find.text(item.name), findsNWidgets(2));
        expect(find.text(l10n.money(item.price!)), findsOneWidget);
      }
    });

    testWidgets('should show nothing when there are no items', (tester) async {
      // Arrange + Act
      await pump(tester, items: const []);

      // Assert
      expect(find.text(_title), findsNothing);
      expect(tester.getSize(find.byType(CrossSellRow)).height, 0);
    });

    testWidgets('should open the item of the card when it is tapped', (
      tester,
    ) async {
      // Arrange
      final opened = await pump(tester, items: [_can, _cheese]);

      // Act
      await tester.tap(find.text(l10n.money(15)));

      // Assert
      expect(opened, [_cheese]);
    });

    testWidgets('should lay out with no overflow when a name takes two lines '
        'and the font is 130 %', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        items: [_fries, _can, _cheese],
        cart: CartState(
          uid: 'u1',
          cart: Cart(
            lines: [
              ItemLine(
                itemId: _fries.id,
                name: _fries.name,
                qty: 3,
                unitPrice: 30,
              ),
            ],
          ),
        ),
        textScale: 1.3,
      );

      // Assert
      expect(tester.takeException(), isNull);
    });
  });
}
