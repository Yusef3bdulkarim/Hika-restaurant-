import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_illustration.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_empty_view.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/entities/menu_tile.dart';
import 'package:hika_app/features/menu/presentation/widgets/best_sellers_row.dart';
import 'package:hika_app/features/menu/presentation/widgets/category_tiles.dart';
import 'package:hika_app/features/offers/domain/entities/offers.dart';
import 'package:hika_app/features/offers/domain/entities/promo_code.dart';
import 'package:hika_app/features/offers/presentation/widgets/code_ticket.dart';
import 'package:hika_app/features/offers/presentation/widgets/item_ticket.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_cart_bloc.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

const _title = 'السلة فارغة';
const _suggest = 'ابدأ طلبك من القائمة أو من الأصناف التالية';
const _noMenuMessage = 'اختر من القائمة وابدأ طلبك';
const _browse = 'تصفح القائمة';
const _bestSellers = 'الأكثر طلبا';
const _offers = 'عروض وأكواد';
const _allOffers = 'كل العروض';
const _categories = 'الأقسام';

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

final _codeOffer = CodeOffer(
  code: PromoCode(
    code: 'HIKA20',
    value: const PercentOff(20, maxDiscount: 50),
    minOrder: 200,
    endsAt: DateTime(2026, 12, 20, 23),
  ),
  lastDay: DateTime.utc(2026, 12, 20),
  daysLeft: 1,
);

final _itemOffer = ItemOffer(
  item: MenuItem(
    id: 'o1',
    categoryId: 'cat',
    name: 'بيتزا تونة',
    price: 100,
    discount: ItemDiscount(percent: 20, endsAt: DateTime(2026, 12, 20, 23)),
    isBestSeller: false,
    isNew: false,
    soldOut: false,
  ),
  lastDay: DateTime.utc(2026, 12, 20),
  daysLeft: 1,
);

const _tiles = <MenuTile>[
  CategoryTile(categoryId: 'pizza', name: 'بيتزا', soldOut: false),
  AllMenuTile(),
];

final _simpleLine = ItemLine(
  itemId: 'b1',
  name: 'بطاطس',
  qty: 1,
  unitPrice: 30,
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));
  final now = DateTime(2026, 12, 19, 13);

  setUpAll(() => registerFallbackValue(CartLineAdded(_simpleLine)));

  late MockCartBloc cartBloc;
  late List<MenuItem> opened;
  late int browsed;
  late int offersOpened;
  late List<MenuTile> openedTiles;

  setUp(() {
    cartBloc = mockCartBloc();
    opened = [];
    browsed = 0;
    offersOpened = 0;
    openedTiles = [];
  });

  Future<void> pump(
    WidgetTester tester, {
    List<MenuItem> bestSellers = const [_simple, _sized],
    Offer? offer,
    List<MenuTile> tiles = _tiles,
    Size size = const Size(360, 1200),
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final authBloc = _MockAuthBloc();
    whenListen(
      authBloc,
      const Stream<AuthState>.empty(),
      initialState: const AuthSignedIn(AppUser(uid: 'u1', hasProfile: true)),
    );
    // The account gate of the quick add needs a router.
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: CartEmptyView(
              bestSellers: bestSellers,
              offer: offer,
              tiles: tiles,
              now: now,
              onBrowseMenu: () => browsed++,
              onOpenItem: opened.add,
              onOpenOffers: () => offersOpened++,
              onOpenTile: openedTiles.add,
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<CartBloc>.value(value: cartBloc),
        ],
        child: MaterialApp.router(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          routerConfig: router,
        ),
      ),
    );
  }

  double topOf(WidgetTester tester, Finder finder) =>
      tester.getTopLeft(finder).dy;

  group('CartEmptyView', () {
    testWidgets('should show the card, the best sellers, the offer and the '
        'categories in this order when it has them all', (tester) async {
      // Arrange + Act
      await pump(tester, offer: _codeOffer);

      // Assert
      final tops = [
        for (final finder in [
          find.text(_title),
          find.text(_browse),
          find.text(_bestSellers),
          find.byType(BestSellersRow),
          find.text(_offers),
          find.byType(CodeTicket),
          find.text(_categories),
          find.byType(CategoryTiles),
        ])
          topOf(tester, finder),
      ];
      expect(tops, [...tops]..sort());
    });

    testWidgets('should keep 20 over the title when it follows the ticket', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, offer: _codeOffer);

      // Assert
      expect(
        topOf(tester, find.text(_categories)) -
            tester.getBottomLeft(find.byType(CodeTicket)).dy,
        20,
      );
    });

    testWidgets('should keep 12 over the title when it follows the best '
        'sellers', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert: the row keeps the other 8 under its cards.
      expect(
        topOf(tester, find.text(_categories)) -
            tester.getBottomLeft(find.byType(BestSellersRow)).dy,
        12,
      );
    });

    group('card', () {
      testWidgets('should show the title and suggest what follows when there '
          'are sections', (tester) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        expect(find.text(_title), findsOneWidget);
        expect(find.text(_suggest), findsOneWidget);
        expect(find.text(_noMenuMessage), findsNothing);
      });

      testWidgets('should be alone with its own line when there is nothing to '
          'show', (tester) async {
        // Arrange + Act
        await pump(tester, bestSellers: const [], tiles: const []);

        // Assert
        expect(find.text(_noMenuMessage), findsOneWidget);
        expect(find.text(_suggest), findsNothing);
        expect(find.text(_bestSellers), findsNothing);
        expect(find.text(_offers), findsNothing);
        expect(find.text(_categories), findsNothing);
      });

      testWidgets('should have no drawing and no icon when shown', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, bestSellers: const [], tiles: const []);

        // Assert
        expect(find.byType(HikaIllustration), findsNothing);
        expect(find.byType(HikaIcon), findsNothing);
      });

      testWidgets('should ask for the menu when the button is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester);

        // Act
        await tester.tap(find.text(_browse));

        // Assert
        expect(browsed, 1);
      });
    });

    group('best sellers', () {
      testWidgets('should leave out only the row and its title when there are '
          'no items', (tester) async {
        // Arrange + Act
        await pump(tester, bestSellers: const [], offer: _codeOffer);

        // Assert
        expect(find.byType(BestSellersRow), findsNothing);
        expect(find.text(_bestSellers), findsNothing);
        expect(find.byType(CodeTicket), findsOneWidget);
        expect(find.byType(CategoryTiles), findsOneWidget);
      });

      testWidgets('should open the item when its card is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester);

        // Act
        await tester.tap(find.text(l10n.money(30)));

        // Assert
        expect(opened, [_simple]);
      });

      testWidgets('should open the item when the plus of a sized item is '
          'tapped', (tester) async {
        // Arrange
        await pump(tester);

        // Act
        await tester.tap(
          find.bySemanticsLabel(l10n.menuChooseSize(_sized.name)),
        );

        // Assert
        expect(opened, [_sized]);
      });

      testWidgets('should add the item when the plus of a simple item is '
          'tapped', (tester) async {
        // Arrange
        await pump(tester);

        // Act
        await tester.tap(find.bySemanticsLabel(l10n.menuAddItem(_simple.name)));
        await tester.pump();

        // Assert
        verify(() => cartBloc.add(CartLineAdded(_simpleLine))).called(1);
        expect(opened, isEmpty);
      });
    });

    group('offer', () {
      testWidgets('should leave out only the ticket and its title when there '
          'is no offer', (tester) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        expect(find.text(_offers), findsNothing);
        expect(find.text(_allOffers), findsNothing);
        expect(find.byType(CodeTicket), findsNothing);
        expect(find.byType(ItemTicket), findsNothing);
        expect(find.byType(BestSellersRow), findsOneWidget);
        expect(find.byType(CategoryTiles), findsOneWidget);
      });

      testWidgets('should show the ticket of the item when the offer is an '
          'item', (tester) async {
        // Arrange + Act
        await pump(tester, offer: _itemOffer);

        // Assert
        final ticket = tester.widget<ItemTicket>(find.byType(ItemTicket));
        expect(ticket.offer, _itemOffer);
        expect(find.byType(CodeTicket), findsNothing);
      });

      testWidgets('should open the item when its ticket is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, offer: _itemOffer);

        // Act
        await tester.tap(find.text(l10n.money(80)));

        // Assert
        expect(opened, [_itemOffer.item]);
      });

      testWidgets('should ask for the offers when «كل العروض» is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, offer: _codeOffer);

        // Act
        await tester.tap(find.text(_allOffers));

        // Assert
        expect(offersOpened, 1);
      });
    });

    group('categories', () {
      testWidgets('should leave out only the tiles and their title when there '
          'are none', (tester) async {
        // Arrange + Act
        await pump(tester, tiles: const [], offer: _codeOffer);

        // Assert
        expect(find.byType(CategoryTiles), findsNothing);
        expect(find.text(_categories), findsNothing);
        expect(find.byType(BestSellersRow), findsOneWidget);
        expect(find.byType(CodeTicket), findsOneWidget);
      });

      testWidgets('should open the tile when it is tapped', (tester) async {
        // Arrange
        await pump(tester);

        // Act
        await tester.tap(find.text(l10n.homeAllMenu));

        // Assert
        expect(openedTiles, [const AllMenuTile()]);
      });
    });

    for (final (name, offer) in [('code', _codeOffer), ('item', _itemOffer)]) {
      testWidgets('should scroll to the last tile with the $name ticket when '
          'the font is 130 % on 360 × 640', (tester) async {
        // Arrange
        await pump(
          tester,
          offer: offer,
          size: const Size(360, 640),
          textScale: 1.3,
        );
        final last = find.text(l10n.homeAllMenu);
        expect(tester.getRect(last).bottom, greaterThan(640));

        // Act
        await tester.ensureVisible(last);
        await tester.pump();

        // Assert: an overflow would fail the test by itself.
        expect(tester.getRect(last).bottom, lessThanOrEqualTo(640));
      });
    }
  });
}
