import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_badge.dart';
import 'package:hika_app/core/widgets/hika_link_button.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/home/presentation/widgets/home_item_card.dart';
import 'package:hika_app/features/home/presentation/widgets/home_rows.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/presentation/widgets/meal_card.dart';
import 'package:hika_app/features/offers/domain/entities/offers.dart';
import 'package:hika_app/features/offers/domain/entities/promo_code.dart';
import 'package:hika_app/features/offers/presentation/widgets/code_ticket.dart';
import 'package:hika_app/features/offers/presentation/widgets/item_ticket.dart';

import '../../../../helpers/mock_cart_bloc.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

final _now = DateTime(2026, 12, 17, 20);

/// Has two sizes, so its `+` and its «اطلبه» open the item page.
MenuItem _item(String id) => MenuItem(
  id: id,
  categoryId: 'pizza',
  name: 'بيتزا $id',
  sizes: const [
    ItemSize(key: SizeKey.small, price: 150, soldOut: false),
    ItemSize(key: SizeKey.large, price: 250, soldOut: false),
  ],
  discount: ItemDiscount(percent: 20, endsAt: DateTime(2026, 12, 20)),
  isBestSeller: true,
  isNew: false,
  soldOut: false,
);

Meal _meal(String id) =>
    Meal(id: id, name: 'وجبة $id', price: 160, soldOut: false, slots: const []);

/// The shortest ticket: one line and the end date.
CodeOffer _code(String code) => CodeOffer(
  code: PromoCode(
    code: code,
    value: const PercentOff(20),
    endsAt: DateTime(2026, 12, 20),
  ),
  lastDay: DateTime.utc(2026, 12, 20),
  daysLeft: 3,
);

ItemOffer _itemOffer(String id) => ItemOffer(
  item: _item(id),
  lastDay: DateTime.utc(2026, 12, 20),
  daysLeft: 3,
);

// A photo placeholder shows the name too, before the name under it, so the
// tests tap the last one.
void main() {
  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    double textScale = 1,
  }) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final authBloc = _MockAuthBloc();
    whenListen(
      authBloc,
      const Stream<AuthState>.empty(),
      initialState: const AuthGuest(),
    );
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<CartBloc>.value(value: mockCartBloc()),
        ],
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
          home: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      ),
    );
    await tester.pump();
  }

  group('HomeSection', () {
    testWidgets('should read the title as a heading', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        const HomeSection(title: 'الأقسام', child: SizedBox()),
      );

      // Assert
      expect(
        tester.getSemantics(find.text('الأقسام')),
        isSemantics(label: 'الأقسام', isHeader: true),
      );
    });

    testWidgets('should put the action at the end of the title line', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        const HomeSection(
          title: 'العروض',
          action: Text('رابط'),
          child: SizedBox(),
        ),
      );

      // Assert
      expect(tester.getTopLeft(find.text('رابط')).dx, 16);
      expect(
        tester.getCenter(find.text('رابط')).dy,
        tester.getCenter(find.text('العروض')).dy,
      );
    });
  });

  group('HomeBestSellers', () {
    testWidgets('should show the cards in order under the title', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HomeBestSellers(
          items: [_item('a'), _item('b')],
          now: _now,
          onOpen: (_) {},
        ),
      );

      // Assert
      expect(find.text('الأكثر طلبا'), findsOneWidget);
      final cards = tester.widgetList<HomeItemCard>(find.byType(HomeItemCard));
      expect([for (final card in cards) card.item.id], ['a', 'b']);
    });

    testWidgets('should open the item when its card is tapped', (tester) async {
      // Arrange
      MenuItem? opened;
      await pump(
        tester,
        HomeBestSellers(
          items: [_item('a'), _item('b')],
          now: _now,
          onOpen: (item) => opened = item,
        ),
      );

      // Act
      await tester.tap(find.text('بيتزا b').last);

      // Assert
      expect(opened?.id, 'b');
    });

    testWidgets('should show no best seller badge when an item is a best '
        'seller', (tester) async {
      // Arrange
      const mix = MenuItem(
        id: 'mix',
        categoryId: 'pizza',
        name: 'بيتزا ميكس',
        price: 170,
        isBestSeller: true,
        isNew: false,
        soldOut: false,
      );

      // Act
      await pump(
        tester,
        HomeBestSellers(items: const [mix], now: _now, onOpen: (_) {}),
      );

      // Assert
      expect(find.byType(HikaBadge), findsNothing);
    });

    testWidgets('should open the item when the + of an item with sizes is '
        'tapped', (tester) async {
      // Arrange
      MenuItem? opened;
      await pump(
        tester,
        HomeBestSellers(
          items: [_item('a')],
          now: _now,
          onOpen: (item) => opened = item,
        ),
      );

      // Act
      await tester.tap(find.bySemanticsLabel('اختيار حجم بيتزا a'));

      // Assert
      expect(opened?.id, 'a');
    });
  });

  group('HomeNewItems', () {
    MenuItem newItem(String id) => MenuItem(
      id: id,
      categoryId: 'feteer',
      name: 'فطير $id',
      price: 180,
      isBestSeller: false,
      isNew: true,
      soldOut: false,
    );

    testWidgets('should show the cards in order under the title', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HomeNewItems(
          items: [newItem('a'), newItem('b')],
          now: _now,
          onOpen: (_) {},
        ),
      );

      // Assert
      expect(find.text('جديد'), findsOneWidget);
      final cards = tester.widgetList<HomeItemCard>(find.byType(HomeItemCard));
      expect([for (final card in cards) card.item.id], ['a', 'b']);
    });

    testWidgets('should have no show all link when built', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HomeNewItems(items: [newItem('a')], now: _now, onOpen: (_) {}),
      );

      // Assert
      expect(find.byType(HikaLinkButton), findsNothing);
    });

    testWidgets('should show no new badge when an item is new', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HomeNewItems(items: [newItem('a')], now: _now, onOpen: (_) {}),
      );

      // Assert
      expect(
        find.descendant(
          of: find.byType(HomeItemCard),
          matching: find.byType(HikaBadge),
        ),
        findsNothing,
      );
    });

    testWidgets('should open the item when its card is tapped', (tester) async {
      // Arrange
      MenuItem? opened;
      await pump(
        tester,
        HomeNewItems(
          items: [newItem('a'), newItem('b')],
          now: _now,
          onOpen: (item) => opened = item,
        ),
      );

      // Act
      await tester.tap(find.text('فطير b').last);

      // Assert
      expect(opened?.id, 'b');
    });
  });

  group('HomeMeals', () {
    testWidgets('should show the cards in order under the title', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HomeMeals(meals: [_meal('a'), _meal('b')], onOpen: (_) {}),
      );

      // Assert
      expect(find.text('الوجبات'), findsOneWidget);
      final cards = tester.widgetList<MealCard>(find.byType(MealCard));
      expect([for (final card in cards) card.meal.id], ['a', 'b']);
    });

    for (final (name, target) in [
      ('card', () => find.text('وجبة a').last),
      ('+', () => find.bySemanticsLabel('اختيار مكونات وجبة a')),
    ]) {
      testWidgets('should open the meal when its $name is tapped', (
        tester,
      ) async {
        // Arrange
        Meal? opened;
        await pump(
          tester,
          HomeMeals(meals: [_meal('a')], onOpen: (meal) => opened = meal),
        );

        // Act
        await tester.tap(target());

        // Assert
        expect(opened?.id, 'a');
      });
    }
  });

  group('HomeOffers', () {
    Widget offers(
      List<Offer> offers, {
      ValueChanged<MenuItem>? onOpenItem,
      VoidCallback? onShowAll,
    }) => HomeOffers(
      offers: offers,
      now: _now,
      onOpenItem: onOpenItem ?? (_) {},
      onShowAll: onShowAll ?? () {},
    );

    testWidgets('should show a 300 wide ticket per offer, in order', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, offers([_code('HIKA20'), _itemOffer('a')]));

      // Assert
      final code = tester.getRect(find.byType(CodeTicket));
      final item = tester.getRect(find.byType(ItemTicket));
      expect(code.width, 300);
      expect(item.width, 300);
      expect(item.right, lessThan(code.left));
    });

    for (final textScale in [1.0, 1.3]) {
      testWidgets('should make the tickets equal in height when the text '
          'scale is $textScale', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          offers([
            _code('HIKA20'),
            CodeOffer(
              code: PromoCode(
                code: 'FETEER15',
                value: const AmountOff(15),
                minOrder: 200,
                endsAt: DateTime(2026, 12, 20),
              ),
              lastDay: DateTime.utc(2026, 12, 20),
              daysLeft: 3,
            ),
          ]),
          textScale: textScale,
        );

        // Assert
        final heights = {
          for (final element in find.byType(CodeTicket).evaluate())
            element.size!.height,
        };
        expect(heights, hasLength(1));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('should open the item when its ticket is tapped', (
      tester,
    ) async {
      // Arrange
      MenuItem? opened;
      await pump(
        tester,
        offers([_itemOffer('a')], onOpenItem: (item) => opened = item),
      );

      // Act
      await tester.tap(find.text('بيتزا a').last);

      // Assert
      expect(opened?.id, 'a');
    });

    testWidgets('should show all the offers when «عرض الكل» is tapped', (
      tester,
    ) async {
      // Arrange
      var calls = 0;
      await pump(tester, offers([_code('HIKA20')], onShowAll: () => calls++));

      // Act
      await tester.tap(find.text('عرض الكل'));

      // Assert
      expect(calls, 1);
    });
  });
}
