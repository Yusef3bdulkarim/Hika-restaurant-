import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_menu_bloc.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/usecases/watch_menu.dart';
import 'package:hika_app/features/offers/domain/entities/promo_code.dart';
import 'package:hika_app/features/offers/domain/usecases/watch_promo_codes.dart';
import 'package:mocktail/mocktail.dart';

class _MockWatchMenu extends Mock implements WatchMenu {}

class _MockWatchPromoCodes extends Mock implements WatchPromoCodes {}

final _noon = DateTime(2026, 12, 15, 12);

PromoCode _code({required int days}) => PromoCode(
  code: 'HIKA20',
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
        'should emit the best sellers without the sold out when the menu '
        'arrives',
        build: buildBloc,
        act: (bloc) async {
          await start(bloc);
          await sendMenu(ApiSuccess(menu));
        },
        expect: () => [
          CartMenuState(menu: menu, bestSellers: [tuna]),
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
          CartMenuState(menu: _menu([plain])),
        ],
      );

      blocTest<CartMenuBloc, CartMenuState>(
        'should have no menu and no best sellers when the menu fails',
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
        verify: (bloc) =>
            expect(bloc.state, CartMenuState(menu: menu, bestSellers: [tuna])),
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
          CartMenuState(menu: menu, bestSellers: [tuna]),
        ],
      );
    });

    group('hasOffers', () {
      void testHasOffers(
        String description, {
        required ApiResult<List<PromoCode>> codes,
        required ApiResult<Menu> menu,
        required bool expected,
      }) => blocTest<CartMenuBloc, CartMenuState>(
        description,
        build: buildBloc,
        act: (bloc) async {
          await start(bloc);
          await sendCodes(codes);
          await sendMenu(menu);
        },
        verify: (bloc) => expect(bloc.state.hasOffers, expected),
      );

      testHasOffers(
        'should be true when a code is running',
        codes: ApiSuccess([_code(days: 10)]),
        menu: ApiSuccess(_menu([_item('tuna')])),
        expected: true,
      );

      testHasOffers(
        'should be true when an offer ends soon',
        codes: ApiSuccess([_code(days: 1)]),
        menu: ApiSuccess(_menu([_item('tuna')])),
        expected: true,
      );

      testHasOffers(
        'should be true when an item is discounted',
        codes: const ApiSuccess([]),
        menu: ApiSuccess(_menu([_item('tuna', discountDays: 10)])),
        expected: true,
      );

      testHasOffers(
        'should be false when the only code has ended',
        codes: ApiSuccess([_code(days: -1)]),
        menu: ApiSuccess(_menu([_item('tuna')])),
        expected: false,
      );

      testHasOffers(
        'should be false when there is no code and no discount',
        codes: const ApiSuccess([]),
        menu: ApiSuccess(_menu([_item('tuna')])),
        expected: false,
      );

      testHasOffers(
        'should count the discounted items when the codes fail',
        codes: codesFailed,
        menu: ApiSuccess(_menu([_item('tuna', discountDays: 10)])),
        expected: true,
      );

      testHasOffers(
        'should be false when the codes fail and no item is discounted',
        codes: codesFailed,
        menu: ApiSuccess(_menu([_item('tuna')])),
        expected: false,
      );

      testHasOffers(
        'should count the codes when the menu fails',
        codes: ApiSuccess([_code(days: 10)]),
        menu: menuFailed,
        expected: true,
      );

      blocTest<CartMenuBloc, CartMenuState>(
        'should turn true when a code is added',
        build: buildBloc,
        act: (bloc) async {
          await start(bloc);
          await sendCodes(const ApiSuccess([]));
          await sendCodes(ApiSuccess([_code(days: 10)]));
        },
        skip: 1,
        expect: () => const [CartMenuState(hasOffers: true)],
      );

      blocTest<CartMenuBloc, CartMenuState>(
        'should turn false when the code ended before the next answer',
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
  });
}
