import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_menu_bloc.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/entities/menu_tile.dart';
import 'package:hika_app/features/menu/domain/usecases/watch_menu.dart';
import 'package:hika_app/features/offers/domain/entities/offers.dart';
import 'package:hika_app/features/offers/domain/entities/promo_code.dart';
import 'package:hika_app/features/offers/domain/usecases/watch_promo_codes.dart';
import 'package:mocktail/mocktail.dart';

class _MockWatchMenu extends Mock implements WatchMenu {}

class _MockWatchPromoCodes extends Mock implements WatchPromoCodes {}

final _noon = DateTime(2026, 12, 15, 12);

PromoCode _code({required int days, String code = 'HIKA20'}) => PromoCode(
  code: code,
  value: const PercentOff(20),
  endsAt: _noon.add(Duration(days: days)),
);

MenuItem _item(
  String id, {
  bool isBestSeller = false,
  bool soldOut = false,
  int? discountDays,
}) => MenuItem(
  id: id,
  categoryId: 'pizza',
  name: 'صنف',
  price: 100,
  isBestSeller: isBestSeller,
  isNew: false,
  soldOut: soldOut,
  discount: discountDays == null
      ? null
      : ItemDiscount(
          percent: 15,
          endsAt: _noon.add(Duration(days: discountDays)),
        ),
);

Menu _menu(List<MenuItem> items) => Menu(
  categories: [MenuCategory(id: 'pizza', name: 'بيتزا', items: items)],
  meals: const [],
);

/// An item the cart may offer as an extra.
MenuItem _extra(
  String id, {
  int price = 20,
  bool soldOut = false,
  bool showInCart = true,
}) => MenuItem(
  id: id,
  categoryId: 'extras',
  name: 'صنف',
  price: price,
  isBestSeller: false,
  isNew: false,
  soldOut: soldOut,
  showInCart: showInCart,
);

/// A cart with one plain line per id.
Cart _cart(List<String> itemIds) => Cart(
  lines: [
    for (final id in itemIds)
      ItemLine(itemId: id, name: 'صنف', qty: 1, unitPrice: 20),
  ],
);

/// The tiles of [_menu] when something in it is not sold out.
const _tiles = <MenuTile>[
  CategoryTile(categoryId: 'pizza', name: 'بيتزا', soldOut: false),
  AllMenuTile(),
];

/// The code or the item id of [offer].
String? _idOf(Offer? offer) => switch (offer) {
  CodeOffer(:final code) => code.code,
  ItemOffer(:final item) => item.id,
  null => null,
};

void main() {
  late _MockWatchMenu mockWatchMenu;
  late _MockWatchPromoCodes mockWatchPromoCodes;
  late StreamController<ApiResult<Menu>> menuController;
  late StreamController<ApiResult<List<PromoCode>>> codesController;
  late DateTime now;

  const menuFailed = ApiFailure<Menu>(NetworkFailure());
  const codesFailed = ApiFailure<List<PromoCode>>(NetworkFailure());

  setUp(() {
    mockWatchMenu = _MockWatchMenu();
    mockWatchPromoCodes = _MockWatchPromoCodes();
    menuController = StreamController.broadcast();
    codesController = StreamController.broadcast();
    now = _noon;
    when(() => mockWatchMenu()).thenAnswer((_) => menuController.stream);
    when(() => mockWatchPromoCodes()).thenAnswer((_) => codesController.stream);
  });

  tearDown(() async {
    await menuController.close();
    await codesController.close();
  });

  CartMenuBloc buildBloc() =>
      CartMenuBloc(mockWatchMenu, mockWatchPromoCodes, clock: () => now);

  // Lets the bloc handle what was added before.
  Future<void> flush() => Future<void>.delayed(Duration.zero);

  Future<void> start(CartMenuBloc bloc) {
    bloc.add(const CartMenuStarted());
    return flush();
  }

  Future<void> sendMenu(ApiResult<Menu> result) {
    menuController.add(result);
    return flush();
  }

  Future<void> sendCodes(ApiResult<List<PromoCode>> result) {
    codesController.add(result);
    return flush();
  }

  group('CartMenuBloc', () {
    test('should start with no menu data when created', () {
      final bloc = buildBloc();
      addTearDown(bloc.close);

      expect(bloc.state, const CartMenuState());
    });

    test('should stop following both sources when closed', () async {
      final bloc = buildBloc();
      await start(bloc);
      final followed = (
        menuController.hasListener,
        codesController.hasListener,
      );

      await bloc.close();

      expect(followed, (true, true));
      expect(
        (menuController.hasListener, codesController.hasListener),
        (false, false),
      );
    });

    group('menu', () {
      final tuna = _item('tuna', isBestSeller: true);
      final soldOut = _item('sausage', isBestSeller: true, soldOut: true);
      final plain = _item('cheese');
      final menu = _menu([tuna, soldOut, plain]);

      blocTest<CartMenuBloc, CartMenuState>(
        'should emit the tiles and the best sellers without the sold out when '
        'the menu arrives',
        build: buildBloc,
        act: (bloc) async {
          await start(bloc);
          await sendMenu(ApiSuccess(menu));
        },
        expect: () => [
          CartMenuState(menu: menu, bestSellers: [tuna], tiles: _tiles),
        ],
      );

      blocTest<CartMenuBloc, CartMenuState>(
        'should emit the new menu data when the menu changes',
        build: buildBloc,
        act: (bloc) async {
          await start(bloc);
          await sendMenu(ApiSuccess(menu));
          await sendMenu(ApiSuccess(_menu([plain])));
        },
        skip: 1,
        expect: () => [
          CartMenuState(menu: _menu([plain]), tiles: _tiles),
        ],
      );

      blocTest<CartMenuBloc, CartMenuState>(
        'should have no menu, best sellers or tiles when the menu fails',
        build: buildBloc,
        act: (bloc) async {
          await start(bloc);
          await sendMenu(menuFailed);
        },
        verify: (bloc) => expect(bloc.state, const CartMenuState()),
      );

      blocTest<CartMenuBloc, CartMenuState>(
        'should keep the last menu when it fails later',
        build: buildBloc,
        act: (bloc) async {
          await start(bloc);
          await sendMenu(ApiSuccess(menu));
          await sendMenu(menuFailed);
        },
        verify: (bloc) => expect(
          bloc.state,
          CartMenuState(menu: menu, bestSellers: [tuna], tiles: _tiles),
        ),
      );

      blocTest<CartMenuBloc, CartMenuState>(
        'should emit the menu when it arrives after a failure',
        build: buildBloc,
        act: (bloc) async {
          await start(bloc);
          await sendMenu(menuFailed);
          await sendMenu(ApiSuccess(menu));
        },
        skip: 1,
        expect: () => [
          CartMenuState(menu: menu, bestSellers: [tuna], tiles: _tiles),
        ],
      );
    });

    group('offer', () {
      void testOffer(
        String description, {
        required ApiResult<List<PromoCode>> codes,
        required ApiResult<Menu> menu,
        required String? expected,
      }) => blocTest<CartMenuBloc, CartMenuState>(
        description,
        build: buildBloc,
        act: (bloc) async {
          await start(bloc);
          await sendCodes(codes);
          await sendMenu(menu);
        },
        verify: (bloc) => expect(_idOf(bloc.state.offer), expected),
      );

      testOffer(
        'should be the code that ends first when two are running',
        codes: ApiSuccess([
          _code(code: 'LATE', days: 10),
          _code(code: 'SOON', days: 1),
        ]),
        menu: ApiSuccess(_menu([_item('tuna')])),
        expected: 'SOON',
      );

      testOffer(
        'should be the discounted item when there is no code',
        codes: const ApiSuccess([]),
        menu: ApiSuccess(_menu([_item('tuna', discountDays: 10)])),
        expected: 'tuna',
      );

      testOffer(
        'should be null when every discounted item is sold out',
        codes: const ApiSuccess([]),
        menu: ApiSuccess(
          _menu([_item('tuna', discountDays: 10, soldOut: true)]),
        ),
        expected: null,
      );

      testOffer(
        'should be null when the only code has ended',
        codes: ApiSuccess([_code(days: -1)]),
        menu: ApiSuccess(_menu([_item('tuna')])),
        expected: null,
      );

      testOffer(
        'should be null when there is no code and no discount',
        codes: const ApiSuccess([]),
        menu: ApiSuccess(_menu([_item('tuna')])),
        expected: null,
      );

      testOffer(
        'should be the discounted item when the codes fail',
        codes: codesFailed,
        menu: ApiSuccess(_menu([_item('tuna', discountDays: 10)])),
        expected: 'tuna',
      );

      testOffer(
        'should be null when the codes fail and no item is discounted',
        codes: codesFailed,
        menu: ApiSuccess(_menu([_item('tuna')])),
        expected: null,
      );

      testOffer(
        'should be the code when the menu fails',
        codes: ApiSuccess([_code(days: 10)]),
        menu: menuFailed,
        expected: 'HIKA20',
      );

      blocTest<CartMenuBloc, CartMenuState>(
        'should emit the offer and no tiles when the codes arrive before the '
        'menu',
        build: buildBloc,
        act: (bloc) async {
          await start(bloc);
          await sendCodes(ApiSuccess([_code(days: 10)]));
        },
        expect: () => [
          CartMenuState(
            offer: CodeOffer(
              code: _code(days: 10),
              lastDay: DateTime.utc(2026, 12, 25),
              daysLeft: 10,
            ),
          ),
        ],
      );

      blocTest<CartMenuBloc, CartMenuState>(
        'should keep the menu data when the codes fail',
        build: buildBloc,
        act: (bloc) async {
          await start(bloc);
          await sendMenu(ApiSuccess(_menu([_item('tuna')])));
          await sendCodes(codesFailed);
        },
        verify: (bloc) => expect(
          bloc.state,
          CartMenuState(menu: _menu([_item('tuna')]), tiles: _tiles),
        ),
      );

      blocTest<CartMenuBloc, CartMenuState>(
        'should show up when a code is added',
        build: buildBloc,
        act: (bloc) async {
          await start(bloc);
          await sendCodes(const ApiSuccess([]));
          await sendCodes(ApiSuccess([_code(days: 10)]));
        },
        verify: (bloc) => expect(_idOf(bloc.state.offer), 'HIKA20'),
      );

      blocTest<CartMenuBloc, CartMenuState>(
        'should go when the code ended before the next answer',
        build: buildBloc,
        act: (bloc) async {
          await start(bloc);
          await sendCodes(ApiSuccess([_code(days: 1)]));
          now = _noon.add(const Duration(days: 2));
          await sendCodes(ApiSuccess([_code(days: 1)]));
        },
        skip: 1,
        expect: () => const [CartMenuState()],
      );
    });

    group('cross-sell', () {
      final can = _extra('can');
      final fries = _extra('fries');
      final ranch = _extra('ranch');
      final cheese = _extra('cheese');
      final garlic = _extra('garlic');
      final five = _menu([can, fries, ranch, cheese, garlic]);

      // Starts a bloc that has [menu] and the row picked for [cart].
      Future<CartMenuBloc> openCart(Menu menu, {Cart? cart}) async {
        final bloc = buildBloc();
        addTearDown(bloc.close);
        await start(bloc);
        await sendMenu(ApiSuccess(menu));
        bloc.add(CartCrossSellRequested(cart ?? _cart(['tuna'])));
        await flush();
        return bloc;
      }

      test('should be the picked items when requested', () async {
        // Act
        final bloc = await openCart(five, cart: _cart(['fries']));

        // Assert
        expect(bloc.state.crossSell, [can, ranch, cheese, garlic]);
      });

      test('should be empty when nothing was requested', () async {
        // Arrange
        final bloc = buildBloc();
        addTearDown(bloc.close);
        await start(bloc);

        // Act
        await sendMenu(ApiSuccess(five));

        // Assert
        expect(bloc.state.crossSell, isEmpty);
      });

      test('should be empty when requested before the menu', () async {
        // Arrange
        final bloc = buildBloc();
        addTearDown(bloc.close);
        await start(bloc);

        // Act
        bloc.add(CartCrossSellRequested(_cart(['tuna'])));
        await flush();

        // Assert
        expect(bloc.state.crossSell, isEmpty);
      });

      test('should be picked for the requested cart when the first menu '
          'arrives after the request', () async {
        // Arrange
        final bloc = buildBloc();
        addTearDown(bloc.close);
        await start(bloc);
        bloc.add(CartCrossSellRequested(_cart(['can'])));
        await flush();

        // Act
        await sendMenu(ApiSuccess(five));

        // Assert
        expect(bloc.state.crossSell, [fries, ranch, cheese, garlic]);
      });

      test('should be picked for the last cart when requested twice before the '
          'first menu', () async {
        // Arrange
        final bloc = buildBloc();
        addTearDown(bloc.close);
        await start(bloc);
        bloc
          ..add(CartCrossSellRequested(_cart(['tuna'])))
          ..add(CartCrossSellRequested(_cart(['can'])));
        await flush();

        // Act
        await sendMenu(ApiSuccess(five));

        // Assert
        expect(bloc.state.crossSell, [fries, ranch, cheese, garlic]);
      });

      test('should be picked when the first menu arrives after the promo '
          'codes', () async {
        // Arrange
        final bloc = buildBloc();
        addTearDown(bloc.close);
        await start(bloc);
        bloc.add(CartCrossSellRequested(_cart(['tuna'])));
        await flush();
        await sendCodes(ApiSuccess([_code(days: 10)]));

        // Act
        await sendMenu(ApiSuccess(five));

        // Assert
        expect(bloc.state.crossSell, [can, fries, ranch, cheese]);
      });

      test('should be empty when the menu fails', () async {
        // Arrange
        final bloc = buildBloc();
        addTearDown(bloc.close);
        await start(bloc);
        bloc.add(CartCrossSellRequested(_cart(['tuna'])));
        await flush();

        // Act
        await sendMenu(menuFailed);

        // Assert
        expect(bloc.state.crossSell, isEmpty);
      });

      test('should be picked when the first menu arrives after a '
          'failure', () async {
        // Arrange
        final bloc = buildBloc();
        addTearDown(bloc.close);
        await start(bloc);
        bloc.add(CartCrossSellRequested(_cart(['tuna'])));
        await flush();
        await sendMenu(menuFailed);

        // Act
        await sendMenu(ApiSuccess(five));

        // Assert
        expect(bloc.state.crossSell, [can, fries, ranch, cheese]);
      });

      test('should stay when the menu fails later', () async {
        // Arrange
        final bloc = await openCart(_menu([can, fries]));

        // Act
        await sendMenu(menuFailed);

        // Assert
        expect(bloc.state.crossSell, [can, fries]);
      });

      test('should stay when the promo codes change', () async {
        // Arrange
        final bloc = await openCart(_menu([can, fries]));

        // Act
        await sendCodes(ApiSuccess([_code(days: 10)]));

        // Assert
        expect(bloc.state.crossSell, [can, fries]);
      });

      test('should have the new price when it changes', () async {
        // Arrange
        final bloc = await openCart(_menu([can, fries]));
        final newCan = _extra('can', price: 30);

        // Act
        await sendMenu(ApiSuccess(_menu([newCan, fries])));

        // Assert
        expect(bloc.state.crossSell, [newCan, fries]);
      });

      test('should lose an item with no replacement when it is sold '
          'out', () async {
        // Arrange
        final bloc = await openCart(five);
        final soldOutCan = _extra('can', soldOut: true);

        // Act
        await sendMenu(
          ApiSuccess(_menu([soldOutCan, fries, ranch, cheese, garlic])),
        );

        // Assert
        expect(bloc.state.crossSell, [fries, ranch, cheese]);
      });

      test('should lose an item with no replacement when it is not flagged '
          'any more', () async {
        // Arrange
        final bloc = await openCart(five);
        final plainCan = _extra('can', showInCart: false);

        // Act
        await sendMenu(
          ApiSuccess(_menu([plainCan, fries, ranch, cheese, garlic])),
        );

        // Assert
        expect(bloc.state.crossSell, [fries, ranch, cheese]);
      });

      test('should lose an item with no replacement when it is gone from the '
          'menu', () async {
        // Arrange
        final bloc = await openCart(five);

        // Act
        await sendMenu(ApiSuccess(_menu([fries, ranch, cheese, garlic])));

        // Assert
        expect(bloc.state.crossSell, [fries, ranch, cheese]);
      });

      test('should have an item back in its place when it is available '
          'again', () async {
        // Arrange
        final bloc = await openCart(_menu([can, fries, ranch]));
        final soldOutFries = _extra('fries', soldOut: true);
        await sendMenu(ApiSuccess(_menu([can, soldOutFries, ranch])));

        // Act
        await sendMenu(ApiSuccess(_menu([can, fries, ranch])));

        // Assert
        expect(bloc.state.crossSell, [can, fries, ranch]);
      });

      test('should not have a newly flagged item when the menu '
          'changes', () async {
        // Arrange
        final bloc = await openCart(_menu([fries]));

        // Act
        await sendMenu(ApiSuccess(_menu([can, fries])));

        // Assert
        expect(bloc.state.crossSell, [fries]);
      });

      test('should have a newly flagged item when requested again', () async {
        // Arrange
        final bloc = await openCart(_menu([fries]));
        await sendMenu(ApiSuccess(_menu([can, fries])));

        // Act
        bloc.add(CartCrossSellRequested(_cart(['tuna'])));
        await flush();

        // Assert
        expect(bloc.state.crossSell, [can, fries]);
      });

      test('should replace an item with the next one when it is in the cart '
          'of the next request', () async {
        // Arrange
        final bloc = await openCart(five);

        // Act
        bloc.add(CartCrossSellRequested(_cart(['tuna', 'can'])));
        await flush();

        // Assert
        expect(bloc.state.crossSell, [fries, ranch, cheese, garlic]);
      });
    });
  });
}
