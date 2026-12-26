import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/cart/domain/entities/bill_rules.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/domain/usecases/load_bill_rules.dart';
import 'package:hika_app/features/cart/domain/usecases/preview_cart.dart';
import 'package:hika_app/features/cart/domain/utils/local_bill.dart';
import 'package:hika_app/features/cart/domain/utils/price_lines.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_page_bloc.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/usecases/watch_menu.dart';
import 'package:hika_app/features/offers/domain/entities/promo_code.dart';
import 'package:mocktail/mocktail.dart';

class _MockPreviewCart extends Mock implements PreviewCart {}

class _MockLoadBillRules extends Mock implements LoadBillRules {}

class _MockWatchMenu extends Mock implements WatchMenu {}

typedef _Request = ({String uid, Cart cart, bool useBalance, String? areaId});

const _uid = 'u1';
const _code = 'HIKA10';
final _now = DateTime.utc(2026, 12, 26, 18);
final _codeEnd = DateTime.utc(2026, 12, 31);

ItemLine _pizza(int qty, {int unitPrice = 100}) =>
    ItemLine(itemId: 'i1', name: 'بيتزا', qty: qty, unitPrice: unitPrice);
final _feteer = ItemLine(itemId: 'i2', name: 'فطير', qty: 1, unitPrice: 80);

/// 180.
final _cart1 = Cart(lines: [_pizza(1), _feteer]);

/// 280.
final _cart2 = Cart(lines: [_pizza(2), _feteer]);
final _codeCart1 = _cart1.withPromoCode(_code);
final _codeCart2 = _cart2.withPromoCode(_code);

MenuItem _item(String id, int price, {bool soldOut = false}) => MenuItem(
  id: id,
  categoryId: 'c1',
  name: id,
  price: price,
  isBestSeller: false,
  isNew: false,
  soldOut: soldOut,
);

Menu _menu({int pizza = 100, bool isFeteerOut = false}) => Menu(
  categories: [
    MenuCategory(
      id: 'c1',
      name: 'c1',
      items: [
        _item('i1', pizza),
        _item('i2', 80, soldOut: isFeteerOut),
      ],
    ),
  ],
  meals: const [],
);

DeliveryArea _areaOf(
  String id, {
  AreaFee fee = const FixedFee(amount: 25, minutes: 45),
  bool isOpen = true,
}) => DeliveryArea(
  id: id,
  name: id,
  group: AreaGroup.city,
  fee: fee,
  isOpen: isOpen,
  center: const GeoLocation(lat: 30, lng: 31),
  limitKm: 1,
);

FixedFee _fee(int amount) => FixedFee(amount: amount, minutes: 45);

/// The live area [areaId] costs [fee].
CartPageAreaChanged _area(
  String areaId, {
  int fee = 25,
  String account = _uid,
}) => CartPageAreaChanged(
  uid: account,
  areaId: areaId,
  area: _areaOf(areaId, fee: _fee(fee)),
);

CartPageAreaChanged _pendingArea(String areaId) =>
    CartPageAreaChanged(uid: _uid, areaId: areaId, area: null, isPending: true);

CartPageAreaChanged _noArea({String account = _uid}) =>
    CartPageAreaChanged(uid: account, areaId: null, area: null);

CartPageOpened _opened(
  Cart cart, {
  String? account = _uid,
  bool online = true,
}) => CartPageOpened(uid: account, cart: cart, online: online);

CartPageCartChanged _changed(Cart cart, {String? account = _uid}) =>
    CartPageCartChanged(uid: account, cart: cart);

const _balance = BalanceRule(available: 50, minUse: 20);

/// 180 pounds earn 18, as 180 points.
const _earn = EarnRate(rate: 10, pointsPerPound: 10);

/// 10 percent off.
final _goodCode = GoodCode(
  code: _code,
  rule: CodeRule(value: const PercentOff(10), minOrder: null, endsAt: _codeEnd),
);
const _usedCode = RefusedCode(CodeUsed(code: _code));

BillRules _rules({
  BalanceRule? balance = _balance,
  EarnRate? earn = _earn,
  CheckedCode? code,
}) => BillRules(balance: balance, earn: earn, code: code);

/// The bill of the server for [request], with [rules] and a menu of its own.
CartPreview _answer(
  _Request request, {
  BillRules? rules,
  Menu? menu,
  int fee = 25,
}) => localBill(
  lines: priceLines(request.cart, menu ?? _menu(), _now),
  promoCode: request.cart.promoCode,
  rules: rules ?? _rules(),
  useBalance: request.useBalance,
  freeDeliveryMinOrder: null,
  delivery: switch (request.areaId) {
    final areaId? => (areaId: areaId, area: _areaOf(areaId, fee: _fee(fee))),
    null => null,
  },
  now: _now,
);

/// The last answer of the server, about [cart], kept from an earlier run.
PricedCart _kept({
  BillRules? rules,
  Cart? cart,
  bool useBalance = false,
  String? areaId = 'a1',
  int fee = 25,
}) {
  final priced = cart ?? _cart1;
  return PricedCart(
    cart: priced,
    useBalance: useBalance,
    areaId: areaId,
    preview: _answer(
      (uid: _uid, cart: priced, useBalance: useBalance, areaId: areaId),
      rules: rules,
      fee: fee,
    ),
  );
}

void main() {
  late _MockPreviewCart previewCart;
  late _MockLoadBillRules loadBillRules;
  late _MockWatchMenu watchMenu;
  late StreamController<ApiResult<Menu>> menus;
  late DateTime now;
  late CartPageBloc bloc;
  late List<CartPageState> states;

  setUpAll(
    () => registerFallbackValue((
      uid: '',
      cart: Cart.empty,
      useBalance: false,
      areaId: null,
    )),
  );

  setUp(() {
    now = _now;
    menus = StreamController<ApiResult<Menu>>();
    previewCart = _MockPreviewCart();
    loadBillRules = _MockLoadBillRules();
    watchMenu = _MockWatchMenu();
    when(watchMenu.call).thenAnswer((_) => menus.stream);
    when(() => loadBillRules(any()))
        .thenAnswer((_) async => const ApiSuccess(null));
    bloc = CartPageBloc(
      previewCart,
      loadBillRules,
      watchMenu,
      clock: () => now,
    );
    states = [];
    bloc.stream.listen(states.add);
  });

  tearDown(() async {
    await bloc.close();
    await menus.close();
  });

  /// Lets every event and every answer that is on its way arrive.
  Future<void> settle() => pumpEventQueue();

  Future<void> send(CartPageEvent event) async {
    bloc.add(event);
    await settle();
  }

  Future<void> sendMenu(ApiResult<Menu> menu) async {
    menus.add(menu);
    await settle();
  }

  /// The server answers every request as [answer] says.
  void stubAnswer(CartPreview Function(_Request request) answer) {
    when(() => previewCart(any())).thenAnswer(
      (call) async =>
          ApiSuccess(answer(call.positionalArguments.single as _Request)),
    );
  }

  /// The server knows these [rules].
  void stubRules(BillRules rules) =>
      stubAnswer((request) => _answer(request, rules: rules));

  /// The phone kept [answer] from an earlier run.
  void stubKept(PricedCart answer) =>
      when(() => loadBillRules(_uid))
          .thenAnswer((_) async => ApiSuccess(answer));

  void stubFailure([Failure failure = const ServerFailure()]) {
    when(() => previewCart(any())).thenAnswer((_) async => ApiFailure(failure));
  }

  /// The next calls wait. Gives one completer per call, in order.
  List<Completer<ApiResult<CartPreview>>> stubSlow() {
    final calls = <Completer<ApiResult<CartPreview>>>[];
    when(() => previewCart(any())).thenAnswer((_) {
      calls.add(Completer());
      return calls.last.future;
    });
    return calls;
  }

  void verifyCalls(int count) => count == 0
      ? verifyNever(() => previewCart(any()))
      : verify(() => previewCart(any())).called(count);

  _Request requestOf(
    Cart cart, {
    String account = _uid,
    bool useBalance = false,
    String? areaId = 'a1',
  }) => (uid: account, cart: cart, useBalance: useBalance, areaId: areaId);

  /// The account has the menu and the area a1, which costs 25, and nothing is
  /// opened or asked yet.
  Future<void> enter() async {
    menus.add(ApiSuccess(_menu()));
    bloc
      ..add(const CartPageAccountChanged(uid: _uid))
      ..add(_area('a1'));
    await settle();
  }

  /// The page was opened on [cart] and the server answered, with [rules].
  Future<void> openAnswered([Cart? cart, BillRules? rules]) async {
    await enter();
    stubRules(rules ?? _rules());
    await send(_opened(cart ?? _cart1));
    verifyCalls(1);
    expect(bloc.state.isChecking, isFalse);
    states.clear();
  }

  group('CartPageBloc', () {
    test('should start with an empty cart and no call when it is made', () {
      expect(bloc.state, const CartPageState());
      verifyCalls(0);
    });

    test(
      'should watch the shared menu once when the page opens twice',
      () async {
        await openAnswered();

        await send(_opened(_cart1));

        verify(watchMenu.call).called(1);
      },
    );

    group('a new bill at once', () {
      for (final (name, event, total, pickupTotal)
          in <(String, CartPageEvent, int, int)>[
            ('a quantity changes', _changed(_cart2), 305, 280),
            ('a line is removed', _changed(Cart(lines: [_pizza(1)])), 125, 100),
            (
              'the balance switch goes on',
              const CartBalanceToggled(true),
              155,
              130,
            ),
            ('another area is chosen', _area('a2', fee: 40), 220, 180),
            ('the fee of the area changes', _area('a1', fee: 30), 210, 180),
            ('there is no area any more', _noArea(), 180, 180),
            (
              'the free delivery is reached',
              const CartPageFreeDeliveryChanged(150),
              180,
              180,
            ),
          ]) {
        test('should be one new state with 0 calls when $name', () async {
          await openAnswered();

          await send(event);

          expect(states, hasLength(1));
          expect(states.single.bill?.total, total);
          expect(states.single.pickupBill?.total, pickupTotal);
          expect(states.single.isChecking, isFalse);
          verifyCalls(0);
        });
      }

      test('should have the new prices with 0 calls when the menu '
          'changes', () async {
        await openAnswered();

        await sendMenu(ApiSuccess(_menu(pizza: 120, isFeteerOut: true)));

        expect(states, hasLength(1));
        expect(states.single.bill?.total, 145);
        expect(states.single.statuses, {
          _pizza(1).key: const LinePriceChanged(
            unitPrice: 120,
            oldUnitPrice: 100,
          ),
          _feteer.key: const LineSoldOut(unitPrice: 80),
        });
        verifyCalls(0);
      });

      test('should have the bill with 0 calls when an item is added from '
          'outside before the first visit', () async {
        await enter();

        await send(_changed(_cart1));

        expect(bloc.state.bill?.total, 205);
        expect(bloc.state.pickupBill?.total, 180);
        verifyCalls(0);
      });

      test('should follow the points and the balance to the new quantity when '
          'the rules are known', () async {
        await openAnswered();

        await send(_changed(_cart2));

        expect(bloc.state.bill?.points, const Points(points: 280, value: 28));
        expect(bloc.state.bill?.balance?.available, 50);
      });

      test('should keep the switch when the cart changes', () async {
        await openAnswered();
        await send(const CartBalanceToggled(true));

        await send(_changed(_cart2));

        expect(bloc.state.useBalance, isTrue);
        expect(bloc.state.bill?.total, 255);
      });

      test('should keep the switch when the cart is emptied', () async {
        await openAnswered();
        await send(const CartBalanceToggled(true));

        await send(_changed(Cart.empty));

        expect(bloc.state.useBalance, isTrue);
        expect(bloc.state.bill, isNull);
        expect(bloc.state.pickupBill, isNull);
      });

      test('should move the switch with 0 calls when the cart is '
          'empty', () async {
        await enter();

        await send(const CartBalanceToggled(true));

        expect(bloc.state.useBalance, isTrue);
        verifyCalls(0);
      });
    });

    group('the menu', () {
      /// The account and its area are here, the menu is not.
      Future<void> enterWithoutMenu() async {
        bloc
          ..add(const CartPageAccountChanged(uid: _uid))
          ..add(_area('a1'));
        await settle();
      }

      test(
        'should leave the prices of the cart in the bill when it is not here '
        'yet',
        () async {
          await enterWithoutMenu();

          await send(_changed(Cart(lines: [_pizza(1, unitPrice: 90)])));

          expect(bloc.state.bill?.total, 115);
          expect(bloc.state.statuses, {
            _pizza(1).key: const LineOk(unitPrice: 90),
          });
        },
      );

      test('should leave the prices of the cart in the bill when it fails '
          'first', () async {
        await enterWithoutMenu();
        await sendMenu(const ApiFailure(NetworkFailure()));

        await send(_changed(_cart1));

        expect(bloc.state.bill?.total, 205);
      });

      test('should keep the last good prices when it fails later', () async {
        await openAnswered();
        await sendMenu(ApiSuccess(_menu(pizza: 120)));
        states.clear();

        await sendMenu(const ApiFailure(ServerFailure()));

        expect(states, isEmpty);
        expect(bloc.state.bill?.total, 225);
      });
    });

    group('the area', () {
      Future<void> enterWithoutArea() async {
        menus.add(ApiSuccess(_menu()));
        await send(const CartPageAccountChanged(uid: _uid));
        stubRules(_rules());
      }

      test('should leave only the pickup bill, with the lines, when it is not '
          'known', () async {
        await enterWithoutArea();

        await send(_opened(_cart1));

        expect(bloc.state.bill, isNull);
        expect(bloc.state.pickupBill?.total, 180);
        expect(bloc.state.statuses, hasLength(2));
        expect(bloc.state.isChecking, isTrue);
        verifyCalls(0);
      });

      test(
        'should give the bill in one state when its live data comes',
        () async {
          await enterWithoutArea();
          bloc
            ..add(_pendingArea('a1'))
            ..add(_changed(_cart1));
          await settle();
          expect(bloc.state.bill, isNull);
          states.clear();

          await send(_area('a1'));

          expect(states.single.bill?.total, 205);
          verifyCalls(0);
        },
      );

      test('should end the wait of the visit with one call when its id is '
          'known and its data is not', () async {
        await enterWithoutArea();
        await send(_opened(_cart1));

        await send(_pendingArea('a1'));
        await send(_area('a1'));

        verify(() => previewCart(requestOf(_cart1))).called(1);
        verifyNoMoreInteractions(previewCart);
      });

      test(
        'should have the bill of the server when the answer comes before the '
        'live data',
        () async {
          await enterWithoutArea();
          await send(_pendingArea('a1'));

          await send(_opened(_cart1));

          expect(bloc.state.bill?.total, 205);
        },
      );

      test(
        'should keep the bill of the server when the menu changes before the '
        'live data',
        () async {
          await enterWithoutArea();
          await send(_pendingArea('a1'));
          await send(_opened(_cart1));

          await sendMenu(ApiSuccess(_menu(pizza: 120)));

          expect(bloc.state.bill?.total, 205);
        },
      );

      test('should have no bill when the cart changes after that '
          'answer', () async {
        await enterWithoutArea();
        await send(_pendingArea('a1'));
        await send(_opened(_cart1));

        await send(_changed(_cart2));

        expect(bloc.state.bill, isNull);
        expect(bloc.state.pickupBill?.total, 280);
      });

      test('should give a bill with no fee when none is chosen', () async {
        await enterWithoutArea();
        await send(_noArea());

        await send(_opened(_cart1));

        expect(bloc.state.bill?.total, 180);
        expect(bloc.state.bill?.delivery, isNull);
        verify(() => previewCart(requestOf(_cart1, areaId: null))).called(1);
      });

      test(
        'should be missing in the bill when it is no longer there',
        () async {
          await openAnswered();

          await send(
            const CartPageAreaChanged(uid: _uid, areaId: 'a1', area: null),
          );

          expect(
            bloc.state.bill?.delivery,
            const DeliveryAreaMissing(areaId: 'a1'),
          );
        },
      );

      test('should change nothing when it is of another account', () async {
        await openAnswered();

        await send(_area('a2', fee: 40, account: 'u2'));

        expect(states, isEmpty);
      });

      test('should not be in the bill of this account when it came early for '
          'the next one', () async {
        await openAnswered();
        await send(_area('a2', fee: 40, account: 'u2'));

        await send(_changed(_cart2));

        expect(bloc.state.bill, isNull);
        expect(bloc.state.pickupBill?.total, 280);
      });

      test('should be used when it came before its account', () async {
        await openAnswered();
        await send(_area('a2', fee: 40, account: 'u2'));
        stubAnswer((request) => _answer(request, fee: 40));

        await send(_opened(_cart1, account: 'u2'));

        expect(bloc.state.bill?.total, 220);
        verify(
          () => previewCart(requestOf(_cart1, account: 'u2', areaId: 'a2')),
        ).called(1);
      });

      test('should make no call when the cart was not opened yet', () async {
        await enterWithoutArea();

        await send(_area('a1'));

        verifyCalls(0);
      });
    });

    group('CartPageOpened', () {
      test('should show the bill in the state that asks when it is the first '
          'visit', () async {
        await enter();
        stubSlow();
        states.clear();

        await send(_opened(_cart1));

        expect(states.single.bill?.total, 205);
        expect(states.single.isChecking, isTrue);
        verifyCalls(1);
      });

      test('should ask once when an item was added from outside, then not '
          'again', () async {
        await openAnswered();
        await send(_changed(_cart2));
        verifyCalls(0);

        await send(_opened(_cart2));
        verify(() => previewCart(requestOf(_cart2))).called(1);
        states.clear();

        await send(_opened(_cart2));
        expect(states, isEmpty);
        verifyNoMoreInteractions(previewCart);
      });

      for (final (name, change, cart, calls)
          in <(String, CartPageEvent, Cart, int)>[
            ('the balance switch', const CartBalanceToggled(true), _cart1, 1),
            ('the area', _area('a2'), _cart1, 1),
            ('the cart', _changed(_cart2), _cart2, 1),
            ('only the fee of the area', _area('a1', fee: 30), _cart1, 0),
          ]) {
        test('should ask $calls times when $name changed since the last '
            'answer', () async {
          await openAnswered();
          await send(change);

          await send(_opened(cart));

          verifyCalls(calls);
        });
      }

      group('with the live prices', () {
        final accepted = _cart1.withPrices({_pizza(1).key: 120});

        /// The bill has a price change, and the customer left the page.
        Future<void> openAccepted() async {
          await openAnswered();
          await sendMenu(ApiSuccess(_menu(pizza: 120)));
          await send(_changed(accepted));
        }

        test('should not ask when the cart only took them over', () async {
          await openAccepted();

          await send(_opened(accepted));

          expect(bloc.state.statuses.values, everyElement(isA<LineOk>()));
          expect(bloc.state.bill?.total, 225);
          verifyCalls(0);
        });

        test('should ask once when a quantity changed too', () async {
          await openAccepted();
          final cart = accepted.withQty(_pizza(1).key, 2);
          await send(_changed(cart));

          await send(_opened(cart));

          verifyCalls(1);
        });

        test('should ask once when a price is not the live one', () async {
          await openAnswered();
          final cart = _cart1.withPrices({_pizza(1).key: 110});
          await send(_changed(cart));

          await send(_opened(cart));

          verifyCalls(1);
        });
      });

      test('should ask once in all when it opens again while the server is '
          'asked', () async {
        await enter();
        stubSlow();
        await send(_opened(_cart1));

        await send(_opened(_cart1));

        verifyCalls(1);
      });

      test('should ask about the new cart when it changed while the server is '
          'asked', () async {
        await enter();
        stubSlow();
        await send(_opened(_cart1));
        await send(_changed(_cart2));

        await send(_opened(_cart2));

        verify(() => previewCart(requestOf(_cart1))).called(1);
        verify(() => previewCart(requestOf(_cart2))).called(1);
      });

      test('should ask once when the same lines come back to an emptied '
          'cart', () async {
        await openAnswered();
        await send(_changed(Cart.empty));
        await send(_changed(_cart1));

        await send(_opened(_cart1));

        verifyCalls(1);
      });

      for (final (name, event, state) in [
        ('the cart is empty', _opened(Cart.empty), const CartPageState()),
        (
          'there is no account',
          _opened(_cart1, account: null),
          CartPageState(cart: _cart1),
        ),
      ]) {
        test('should have no bill and no call when $name', () async {
          await enter();

          await send(event);

          expect(bloc.state, state);
          verifyCalls(0);
        });
      }
    });

    group('the kept rules', () {
      test('should give the balance and the points at once when the page opens '
          'in a new run', () async {
        stubKept(_kept());
        await enter();
        stubSlow();
        states.clear();

        await send(_opened(_cart1));

        final bill = states.single.bill;
        expect(bill?.balance?.available, 50);
        expect(bill?.points, const Points(points: 180, value: 18));
        expect(states.single.hasRules, isTrue);
      });

      test('should give no balance and no points until the answer when there '
          'are none', () async {
        await enter();
        final calls = stubSlow();
        await send(_opened(_cart1));
        expect(bloc.state.hasRules, isFalse);
        expect(bloc.state.bill?.balance, isNull);
        expect(bloc.state.bill?.points, isNull);

        calls.single.complete(ApiSuccess(_answer(requestOf(_cart1))));
        await settle();

        expect(bloc.state.hasRules, isTrue);
        expect(bloc.state.bill?.balance?.available, 50);
        expect(bloc.state.bill?.points, isNotNull);
      });

      test('should be read before the server is asked when the account comes '
          'with the visit', () async {
        final kept = Completer<ApiResult<PricedCart?>>();
        when(() => loadBillRules(_uid)).thenAnswer((_) => kept.future);
        await enter();
        stubRules(_rules());
        await send(_opened(_cart1));
        verifyCalls(0);

        kept.complete(ApiSuccess(_kept()));
        await settle();

        verifyCalls(1);
      });

      test('should give the discount with 0 calls when they have the code that '
          'is set', () async {
        stubKept(
          _kept(
            rules: _rules(code: _goodCode),
            cart: _codeCart1,
          ),
        );
        await enter();
        await send(_changed(_cart1));

        await send(_changed(_codeCart1));

        expect(
          bloc.state.codeOf(_codeCart1),
          const CodeApplied(code: _code, discount: 18),
        );
        verifyCalls(0);
      });
    });

    group('a new code', () {
      const applied = CodeApplied(code: _code, discount: 18);

      test(
        'should have no discount before the answer and the discount after it '
        'when it is good',
        () async {
          await openAnswered();
          final calls = stubSlow();

          await send(_changed(_codeCart1));
          expect(states.single.codeCheck, CodeCheck.checking);
          expect(states.single.codeOf(_codeCart1), isNull);
          expect(states.single.bill?.total, 205);

          calls.single.complete(
            ApiSuccess(
              _answer(requestOf(_codeCart1), rules: _rules(code: _goodCode)),
            ),
          );
          await settle();

          expect(bloc.state.codeCheck, CodeCheck.none);
          expect(bloc.state.codeOf(_codeCart1), applied);
          expect(bloc.state.bill?.total, 187);
          expect(bloc.state.pickupBill?.total, 162);
          verifyCalls(1);
        },
      );

      test('should be asked about once when it is set before any '
          'visit', () async {
        await enter();
        stubRules(_rules(code: _goodCode));
        await send(_changed(_cart1));

        await send(_changed(_codeCart1));

        expect(bloc.state.codeOf(_codeCart1), applied);
        verifyCalls(1);
      });

      test(
        'should have the right discount with 0 calls when a quantity changes '
        'after it',
        () async {
          await openAnswered(_codeCart1, _rules(code: _goodCode));

          await send(_changed(_codeCart2));

          expect(
            states.single.codeOf(_codeCart2),
            const CodeApplied(code: _code, discount: 28),
          );
          expect(states.single.bill?.total, 277);
          verifyCalls(0);
        },
      );

      test('should make 0 calls when a confirmed one is removed and set '
          'again', () async {
        await openAnswered(_codeCart1, _rules(code: _goodCode));
        await send(_changed(_cart1));

        await send(_changed(_codeCart1));

        expect(bloc.state.codeOf(_codeCart1), applied);
        expect(bloc.state.codeCheck, CodeCheck.none);
        verifyCalls(0);
      });

      test('should have its refusal and no discount when it is '
          'refused', () async {
        await openAnswered();
        stubRules(_rules(code: _usedCode));

        await send(_changed(_codeCart1));

        expect(bloc.state.codeOf(_codeCart1), const CodeUsed(code: _code));
        expect(bloc.state.codeCheck, CodeCheck.none);
        expect(bloc.state.bill?.total, 205);
        verifyCalls(1);
      });

      for (final (name, event) in [
        ('set again', _changed(_codeCart1)),
        ('tried again while it is on the cart', const CartPageRetried()),
      ]) {
        test('should be asked about again, with no old refusal, when a refused '
            'one is $name', () async {
          await openAnswered(_codeCart1, _rules(code: _usedCode));
          if (event is CartPageCartChanged) await send(_changed(_cart1));
          stubSlow();

          await send(event);

          expect(bloc.state.codeOf(_codeCart1), isNull);
          expect(bloc.state.codeCheck, CodeCheck.checking);
          expect(bloc.state.bill?.balance?.available, 50);
          verifyCalls(1);
        });
      }

      test('should be asked about again when a confirmed one that ended since '
          'is set again', () async {
        await openAnswered(_codeCart1, _rules(code: _goodCode));
        await send(_changed(_cart1));
        now = _codeEnd;
        stubSlow();

        await send(_changed(_codeCart1));

        expect(bloc.state.codeCheck, CodeCheck.checking);
        verifyCalls(1);
      });

      test('should make 0 calls when the cart is empty', () async {
        await enter();

        await send(_changed(Cart(promoCode: _code)));

        expect(bloc.state.codeCheck, CodeCheck.none);
        verifyCalls(0);
      });

      test('should wait with no call when the area is not known', () async {
        menus.add(ApiSuccess(_menu()));
        await send(const CartPageAccountChanged(uid: _uid));
        stubRules(_rules(code: _goodCode));
        await send(_changed(_codeCart1));
        expect(bloc.state.codeCheck, CodeCheck.checking);
        verifyCalls(0);

        await send(_area('a1'));

        expect(bloc.state.codeOf(_codeCart1), applied);
        verifyCalls(1);
      });

      test('should be asked about once in all when it is removed and set again '
          'during the check', () async {
        await openAnswered();
        stubSlow();
        await send(_changed(_codeCart1));
        await send(_changed(_cart1));

        await send(_changed(_codeCart1));

        verifyCalls(1);
      });

      test('should be asked about at once when a visit is still '
          'asked', () async {
        await enter();
        stubSlow();
        await send(_opened(_cart1));

        await send(_changed(_codeCart1));

        verify(() => previewCart(requestOf(_cart1))).called(1);
        verify(() => previewCart(requestOf(_codeCart1))).called(1);
      });
    });

    group('an answer', () {
      test('should bring its rules to the cart as it is now when the cart '
          'changed meanwhile', () async {
        await enter();
        final calls = stubSlow();
        await send(_opened(_codeCart1));
        await send(_changed(_codeCart2));

        calls.single.complete(
          ApiSuccess(
            _answer(requestOf(_codeCart1), rules: _rules(code: _goodCode)),
          ),
        );
        await settle();

        expect(bloc.state.cart, _codeCart2);
        expect(
          bloc.state.codeOf(_codeCart2),
          const CodeApplied(code: _code, discount: 28),
        );
        expect(bloc.state.bill?.total, 277);
        expect(bloc.state.bill?.points, const Points(points: 280, value: 28));
        expect(bloc.state.isChecking, isFalse);
        verifyCalls(1);
      });

      test('should bring its balance only when the code was removed '
          'meanwhile', () async {
        await enter();
        final calls = stubSlow();
        await send(_opened(_codeCart1));
        await send(_changed(_cart1));

        calls.single.complete(
          ApiSuccess(
            _answer(requestOf(_codeCart1), rules: _rules(code: _goodCode)),
          ),
        );
        await settle();

        expect(bloc.state.bill?.code, isNull);
        expect(bloc.state.bill?.total, 205);
        expect(bloc.state.bill?.balance?.available, 50);
      });

      test('should leave the code to its own check when it is about the cart '
          'without it', () async {
        await enter();
        final calls = stubSlow();
        await send(_opened(_cart1));
        await send(_changed(_codeCart1));

        calls.first.complete(ApiSuccess(_answer(requestOf(_cart1))));
        await settle();

        expect(bloc.state.codeCheck, CodeCheck.checking);
        expect(bloc.state.bill?.balance?.available, 50);
      });

      test('should not replace the rules of a newer one when it comes '
          'late', () async {
        await enter();
        final calls = stubSlow();
        await send(_opened(_cart1));
        await send(_changed(_codeCart1));
        calls.last.complete(
          ApiSuccess(
            _answer(requestOf(_codeCart1), rules: _rules(code: _goodCode)),
          ),
        );
        await settle();

        calls.first.complete(
          ApiSuccess(
            _answer(
              requestOf(_cart1),
              rules: _rules(
                balance: const BalanceRule(available: 90, minUse: 20),
              ),
            ),
          ),
        );
        await settle();

        expect(bloc.state.bill?.balance?.available, 50);
        expect(bloc.state.codeOf(_codeCart1), isA<CodeApplied>());
      });

      test('should take the place of the bill when it has another '
          'total', () async {
        await enter();
        stubAnswer((request) => _answer(request, menu: _menu(pizza: 120)));

        await send(_opened(_cart1));

        expect(bloc.state.bill?.total, 225);
        expect(bloc.state.statuses[_pizza(1).key], isA<LinePriceChanged>());
      });

      test('should be left out when it is for the last account', () async {
        await enter();
        final calls = stubSlow();
        await send(_opened(_cart1));
        await send(_changed(_cart1, account: 'u2'));
        states.clear();

        calls.single.complete(ApiSuccess(_answer(requestOf(_cart1))));
        await settle();

        expect(states, isEmpty);
        expect(bloc.state.hasRules, isFalse);
      });
    });

    group('a failed check', () {
      for (final (name, failure) in [
        ('there is no network', const NetworkFailure()),
        ('the server fails', const ServerFailure()),
      ]) {
        test('should leave the full bill when $name', () async {
          await enter();
          stubFailure(failure);

          await send(_opened(_cart1));

          expect(bloc.state.bill?.total, 205);
          expect(bloc.state.codeCheck, CodeCheck.none);
          expect(bloc.state.isChecking, isFalse);
        });

        test('should say the code was not checked when $name', () async {
          await openAnswered();
          stubFailure(failure);

          await send(_changed(_codeCart1));

          expect(bloc.state.codeCheck, CodeCheck.failed);
          expect(bloc.state.bill?.total, 205);
          expect(bloc.state.bill?.balance?.available, 50);
        });
      }

      test('should not say it of a code that is confirmed when the visit '
          'fails', () async {
        await openAnswered(_codeCart1, _rules(code: _goodCode));
        await send(_changed(_codeCart2));
        stubFailure();

        await send(_opened(_codeCart2));

        expect(bloc.state.codeCheck, CodeCheck.none);
        expect(bloc.state.bill?.total, 277);
      });

      test('should be made with 0 calls when the page opens offline', () async {
        await enter();

        await send(_opened(_codeCart1, online: false));

        expect(bloc.state.bill?.total, 205);
        expect(bloc.state.codeCheck, CodeCheck.failed);
        verifyCalls(0);
      });

      test('should be made again once when the connection is back', () async {
        await enter();
        stubFailure(const NetworkFailure());
        await send(_opened(_codeCart1));
        verifyCalls(1);
        await send(const CartPageOnlineChanged(online: false));
        stubRules(_rules(code: _goodCode));

        await send(const CartPageOnlineChanged(online: true));
        await send(const CartPageOnlineChanged(online: false));
        await send(const CartPageOnlineChanged(online: true));

        expect(bloc.state.codeOf(_codeCart1), isA<CodeApplied>());
        verifyCalls(1);
      });

      test('should be made again once when a visit with no code was '
          'offline', () async {
        await enter();
        stubRules(_rules());
        await send(_opened(_cart1, online: false));

        await send(const CartPageOnlineChanged(online: true));

        expect(bloc.state.bill?.balance?.available, 50);
        verifyCalls(1);
      });

      test('should not be made again when the code was removed '
          'since', () async {
        await openAnswered();
        stubFailure();
        await send(_changed(_codeCart1));
        await send(_changed(_cart1));
        verifyCalls(1);

        await send(const CartPageOnlineChanged(online: true));

        expect(bloc.state.codeCheck, CodeCheck.none);
        verifyCalls(0);
      });

      test('should be made with 0 calls when the cart changes after '
          'it', () async {
        await enter();
        stubFailure();
        await send(_opened(_codeCart1));
        verifyCalls(1);

        await send(_changed(_codeCart2));

        expect(bloc.state.codeCheck, CodeCheck.failed);
        verifyCalls(0);
      });

      test('should be asked again when the page opens again', () async {
        await enter();
        stubFailure();
        await send(_opened(_cart1));

        await send(_opened(_cart1));

        verifyCalls(2);
      });

      test('should be left out when a newer check runs', () async {
        await enter();
        final calls = stubSlow();
        await send(_opened(_cart1));
        await send(_changed(_codeCart1));

        calls.first.complete(const ApiFailure(ServerFailure()));
        await settle();

        expect(bloc.state.codeCheck, CodeCheck.checking);
      });
    });

    group('CartPageOnlineChanged', () {
      for (final online in [true, false]) {
        test('should make 0 calls when it is $online and nothing is '
            'missing', () async {
          await openAnswered();

          await send(CartPageOnlineChanged(online: online));

          expect(states, isEmpty);
          verifyCalls(0);
        });
      }

      test('should end the check as failed when the connection goes during '
          'it', () async {
        await openAnswered();
        stubSlow();
        await send(_changed(_codeCart1));

        await send(const CartPageOnlineChanged(online: false));

        expect(bloc.state.codeCheck, CodeCheck.failed);
      });

      test('should still use the answer when it comes after the connection '
          'went', () async {
        await openAnswered();
        final calls = stubSlow();
        await send(_changed(_codeCart1));
        await send(const CartPageOnlineChanged(online: false));

        calls.single.complete(
          ApiSuccess(
            _answer(requestOf(_codeCart1), rules: _rules(code: _goodCode)),
          ),
        );
        await settle();
        await send(const CartPageOnlineChanged(online: true));

        expect(bloc.state.codeOf(_codeCart1), isA<CodeApplied>());
        verifyCalls(1);
      });

      test('should ask once more when the connection went and came during the '
          'check', () async {
        await openAnswered();
        stubSlow();
        await send(_changed(_codeCart1));

        await send(const CartPageOnlineChanged(online: false));
        await send(const CartPageOnlineChanged(online: true));

        expect(bloc.state.codeCheck, CodeCheck.checking);
        verifyCalls(2);
      });

      test('should make 0 calls when the page was never opened', () async {
        await enter();
        await send(_changed(_cart1));

        await send(const CartPageOnlineChanged(online: false));
        await send(const CartPageOnlineChanged(online: true));

        verifyCalls(0);
      });
    });

    group('CartPageRetried', () {
      test('should check the code again when its check failed', () async {
        await openAnswered();
        stubFailure();
        await send(_changed(_codeCart1));
        verifyCalls(1);
        stubRules(_rules(code: _goodCode));

        await send(const CartPageRetried());

        expect(bloc.state.codeOf(_codeCart1), isA<CodeApplied>());
        expect(bloc.state.codeCheck, CodeCheck.none);
        verifyCalls(1);
      });

      test('should make 0 calls when the answer is here', () async {
        await openAnswered(_codeCart1, _rules(code: _goodCode));

        await send(const CartPageRetried());

        expect(states, isEmpty);
        verifyCalls(0);
      });

      test(
        'should make no other call when the server is still asked',
        () async {
          await enter();
          stubSlow();
          await send(_opened(_codeCart1));

          await send(const CartPageRetried());

          verifyCalls(1);
        },
      );

      test('should make 0 calls when it is offline', () async {
        await enter();
        await send(_opened(_codeCart1, online: false));

        await send(const CartPageRetried());

        expect(bloc.state.codeCheck, CodeCheck.failed);
        verifyCalls(0);
      });

      test('should make 0 calls when the cart is empty', () async {
        await enter();

        await send(const CartPageRetried());
        await send(_changed(_cart1));

        verifyCalls(0);
      });
    });

    group('another account', () {
      for (final (name, event) in <(String, CartPageEvent)>[
        ('comes', const CartPageAccountChanged(uid: 'u2')),
        ('opens an equal cart', _opened(_codeCart1, account: 'u2')),
        ('changes the cart', _changed(_codeCart1, account: 'u2')),
        ('is none', const CartPageAccountChanged(uid: null)),
      ]) {
        test('should see nothing of the last one, in no state, when it '
            '$name', () async {
          await openAnswered(_codeCart1, _rules(code: _goodCode));
          await send(const CartBalanceToggled(true));
          await send(_area('a1', fee: 30));
          expect(bloc.state.feeChange, isNotNull);
          stubSlow();
          states.clear();

          await send(event);

          expect(states, isNotEmpty);
          for (final state in states) {
            expect(state.bill, isNull);
            expect(state.hasRules, isFalse);
            expect(state.useBalance, isFalse);
            expect(state.feeChange, isNull);
            expect(state.codeOf(_codeCart1), isNull);
            expect(state.pickupBill?.balance, isNull);
            expect(state.pickupBill?.points, isNull);
          }
        });
      }

      test('should be asked for once when it opens the page', () async {
        await openAnswered();

        await send(_area('a1', account: 'u2'));
        await send(_opened(_cart1, account: 'u2'));

        verify(() => previewCart(requestOf(_cart1, account: 'u2'))).called(1);
        verifyNoMoreInteractions(previewCart);
      });

      test('should make no other call when it is told after the page '
          'opened', () async {
        await openAnswered();
        await send(_area('a1', account: 'u2'));
        await send(_opened(_cart1, account: 'u2'));
        verifyCalls(1);
        states.clear();

        await send(const CartPageAccountChanged(uid: 'u2'));

        expect(states, isEmpty);
        verifyCalls(0);
      });

      test('should not get the kept rules of the last one when they are read '
          'late', () async {
        final kept = Completer<ApiResult<PricedCart?>>();
        when(() => loadBillRules(_uid)).thenAnswer((_) => kept.future);
        await send(const CartPageAccountChanged(uid: _uid));
        await send(_changed(_cart1, account: 'u2'));

        kept.complete(ApiSuccess(_kept()));
        await settle();

        expect(bloc.state.hasRules, isFalse);
      });

      test('should wait for its area again when the first account comes '
          'back', () async {
        await openAnswered();
        await send(const CartPageAccountChanged(uid: 'u2'));

        await send(_opened(_cart1));

        expect(bloc.state.bill, isNull);
        expect(bloc.state.isChecking, isTrue);
        verifyCalls(0);
      });
    });

    group('CartBillOutdated', () {
      test('should emit nothing and make 0 calls when it is added', () async {
        await openAnswered();

        await send(const CartBillOutdated());

        expect(states, isEmpty);
        verifyCalls(0);
      });

      test('should make the next visit ask once, then not again', () async {
        await openAnswered();
        await send(const CartBillOutdated());

        await send(_opened(_cart1));
        verifyCalls(1);

        await send(_opened(_cart1));
        verifyCalls(0);
      });

      test('should make a retry ask once', () async {
        await openAnswered();
        await send(const CartBillOutdated());

        await send(const CartPageRetried());

        verifyCalls(1);
      });

      test('should make an offline retry ask once when the connection is '
          'back', () async {
        await openAnswered();
        await send(const CartPageOnlineChanged(online: false));
        await send(const CartBillOutdated());
        await send(const CartPageRetried());
        verifyCalls(0);

        await send(const CartPageOnlineChanged(online: true));

        verifyCalls(1);
      });

      test('should make one call in all when the cart changes before the '
          'visit', () async {
        await openAnswered();
        await send(const CartBillOutdated());
        await send(_changed(_cart2));

        await send(_opened(_cart2));

        verifyCalls(1);
      });

      test('should not end the check that runs, and make the next visit ask '
          'again', () async {
        await enter();
        final calls = stubSlow();
        await send(_opened(_cart1));
        await send(const CartBillOutdated());

        calls.single.complete(ApiSuccess(_answer(requestOf(_cart1))));
        await settle();
        expect(bloc.state.bill?.balance?.available, 50);
        await send(_opened(_cart1));

        verifyCalls(2);
      });
    });

    group('CartRulesReceived', () {
      CartRulesReceived received(
        Cart cart,
        BillRules rules, {
        String account = _uid,
      }) => CartRulesReceived(
        uid: account,
        answer: _answer(requestOf(cart), rules: rules),
      );

      test(
        'should replace the balance, the rate and the code with 0 calls when '
        'an order was answered',
        () async {
          await openAnswered(_codeCart1, _rules(code: _goodCode));

          await send(
            received(
              _codeCart1,
              _rules(
                balance: const BalanceRule(available: 30, minUse: 20),
                earn: null,
                code: _usedCode,
              ),
            ),
          );

          expect(states, hasLength(1));
          expect(states.single.bill?.balance?.available, 30);
          expect(states.single.bill?.points, isNull);
          expect(states.single.codeOf(_codeCart1), const CodeUsed(code: _code));
          expect(states.single.bill?.total, 205);
          verifyCalls(0);
        },
      );

      test('should not bring the refused code back when a quantity changes '
          'after it', () async {
        await openAnswered(_codeCart1, _rules(code: _goodCode));
        await send(received(_codeCart1, _rules(code: _usedCode)));

        await send(_changed(_codeCart2));

        expect(bloc.state.codeOf(_codeCart2), const CodeUsed(code: _code));
        verifyCalls(0);
      });

      test(
        'should keep the refusal of the code when the order was sent with no '
        'code',
        () async {
          await openAnswered(_codeCart1, _rules(code: _usedCode));

          await send(received(_cart1, _rules()));

          expect(bloc.state.codeOf(_codeCart1), const CodeUsed(code: _code));
        },
      );

      test('should change nothing when it is for another account', () async {
        await openAnswered();

        await send(received(_cart1, _rules(balance: null), account: 'u2'));

        expect(states, isEmpty);
      });

      test('should not be replaced when a call made before it is '
          'answered', () async {
        await enter();
        final calls = stubSlow();
        await send(_opened(_cart1));
        await send(
          received(
            _cart1,
            _rules(balance: const BalanceRule(available: 30, minUse: 20)),
          ),
        );

        calls.single.complete(ApiSuccess(_answer(requestOf(_cart1))));
        await settle();

        expect(bloc.state.bill?.balance?.available, 30);
        expect(bloc.state.isChecking, isFalse);
      });

      test('should end a failed check when it tells about the code', () async {
        await openAnswered();
        stubFailure();
        await send(_changed(_codeCart1));
        expect(bloc.state.codeCheck, CodeCheck.failed);

        await send(received(_codeCart1, _rules(code: _goodCode)));

        expect(bloc.state.codeCheck, CodeCheck.none);
        expect(bloc.state.codeOf(_codeCart1), isA<CodeApplied>());
      });
    });

    group('strip', () {
      test('should be how much is left when the config has a free '
          'delivery', () async {
        await openAnswered();

        await send(const CartPageFreeDeliveryChanged(200));

        expect(
          bloc.state.strip,
          const FreeDeliveryLeft(left: 20, progress: 0.9),
        );
      });

      test('should be none when there is no bill yet', () async {
        await send(const CartPageFreeDeliveryChanged(200));

        await send(_opened(_cart1));

        expect(bloc.state.strip, const NoStrip());
      });

      for (final (name, event) in [
        ('the cart is emptied', _changed(Cart.empty)),
        ('the offer ends', const CartPageFreeDeliveryChanged(null)),
      ]) {
        test('should go when $name', () async {
          await openAnswered();
          await send(const CartPageFreeDeliveryChanged(200));

          await send(event);

          expect(bloc.state.strip, const NoStrip());
        });
      }
    });

    group('feeChange', () {
      const unseen = (from: 25, to: 35);

      /// The fee went from 25 to 35, and the customer was not told.
      Future<void> openChanged() async {
        await openAnswered();
        await send(_area('a1', fee: 35));
        expect(bloc.state.feeChange, unseen);
        states.clear();
      }

      CartPageAreaChanged areaWith(DeliveryArea? area) =>
          CartPageAreaChanged(uid: _uid, areaId: 'a1', area: area);
      final byPhone = areaWith(
        _areaOf('a1', fee: const FeeByPhone(minutes: null)),
      );
      final closed = areaWith(_areaOf('a1', isOpen: false));
      final missing = areaWith(null);

      test('should be null when the bill is the first one', () async {
        await openAnswered();

        expect(bloc.state.feeChange, isNull);
      });

      for (final (name, event, expected)
          in <(String, CartPageEvent, CartFeeChange?)>[
            (
              'set when the fee of the area changes',
              _area('a1', fee: 35),
              unseen,
            ),
            (
              'set when another area has another fee',
              _area('a2', fee: 35),
              unseen,
            ),
            ('null when another area has the same fee', _area('a2'), null),
            ('null when the new fee is told by phone', byPhone, null),
            ('null when the new area is closed', closed, null),
            ('null when the new area is missing', missing, null),
            ('null when there is no area any more', _noArea(), null),
          ]) {
        test('should be $name', () async {
          await openAnswered();

          await send(event);

          expect(bloc.state.feeChange, expected);
        });
      }

      for (final (name, first) in [
        ('was told by phone', byPhone),
        ('was of a closed area', closed),
        ('was of a missing area', missing),
        ('was of no area', _noArea()),
      ]) {
        test('should be null when the last fee $name', () async {
          await openAnswered();
          await send(first);

          await send(_area('a1', fee: 35));

          expect(bloc.state.feeChange, isNull);
        });
      }

      for (final (name, event) in [
        ('is told by phone', byPhone),
        ('is of a closed area', closed),
        ('is of a missing area', missing),
        ('is of no area', _noArea()),
        ('is free', const CartPageFreeDeliveryChanged(100)),
        ('is the first one again', _area('a1')),
      ]) {
        test('should go before it is seen when the new fee $name', () async {
          await openChanged();

          await send(event);

          expect(bloc.state.feeChange, isNull);
        });
      }

      test('should be set when the last delivery was free with another '
          'fee', () async {
        await openAnswered();
        await send(const CartPageFreeDeliveryChanged(200));
        await send(_changed(_cart2));
        expect(bloc.state.bill?.deliveryFee, 0);
        stubAnswer((request) => _answer(request, fee: 35));

        await send(_opened(_cart2));

        expect(bloc.state.feeChange, unseen);
      });

      test('should be null when the last delivery was free with the same '
          'fee', () async {
        await openAnswered();
        await send(const CartPageFreeDeliveryChanged(200));
        await send(_changed(_cart2));

        await send(_changed(_cart1));

        expect(bloc.state.bill?.deliveryFee, 25);
        expect(bloc.state.feeChange, isNull);
      });

      test('should start from the fee of the free bill when that bill came '
          'after a change not seen', () async {
        await openChanged();
        await send(const CartPageFreeDeliveryChanged(100));
        await send(const CartPageFreeDeliveryChanged(null));

        await send(_area('a1', fee: 40));

        expect(bloc.state.feeChange, (from: 35, to: 40));
      });

      test('should keep the first fee when the fee changes again before it is '
          'seen', () async {
        await openChanged();

        await send(_area('a1', fee: 40));

        expect(bloc.state.feeChange, (from: 25, to: 40));
      });

      test('should be set when the server has another fee than the '
          'phone', () async {
        await enter();
        stubAnswer((request) => _answer(request, fee: 35));

        await send(_opened(_cart1));

        expect(bloc.state.feeChange, unseen);
      });

      for (final (name, event) in <(String, CartPageEvent)>[
        ('the cart changes', _changed(_cart2)),
        ('the switch moves', const CartBalanceToggled(true)),
        ('the data of another area is not here', _pendingArea('a2')),
      ]) {
        test('should stay when $name', () async {
          await openChanged();

          await send(event);

          expect(bloc.state.feeChange, unseen);
        });
      }

      test('should stay when a check fails', () async {
        await openChanged();
        stubFailure();

        await send(_opened(_cart2));

        expect(bloc.state.feeChange, unseen);
      });

      test('should start from the last bill when there was none in '
          'between', () async {
        await openAnswered();
        await send(_pendingArea('a2'));

        await send(_area('a2', fee: 35));

        expect(bloc.state.feeChange, unseen);
      });

      for (final (name, event) in <(String, CartPageEvent)>[
        ('the cart is emptied', _changed(Cart.empty)),
        ('there is no account', _changed(_cart1, account: null)),
      ]) {
        test('should go when $name', () async {
          await openChanged();

          await send(event);

          expect(bloc.state.feeChange, isNull);
        });
      }

      test('should be null when the first bill of another account has another '
          'fee', () async {
        await openAnswered();
        await send(_area('a1', fee: 35, account: 'u2'));

        await send(_changed(_cart1, account: 'u2'));

        expect(bloc.state.bill?.deliveryFee, 35);
        expect(bloc.state.feeChange, isNull);
      });

      group('in a new run', () {
        /// The first bill of the run: [_cart1] to a1, which costs [fee], with no
        /// answer from the server yet.
        Future<void> openNewRun(PricedCart kept, {int fee = 35}) async {
          stubKept(kept);
          await enter();
          await send(_area('a1', fee: fee));
          stubSlow();
          await send(_opened(_cart1));
        }

        test('should be set when the fee is not the kept one', () async {
          await openNewRun(_kept());

          expect(bloc.state.feeChange, unseen);
        });

        test('should be set when the kept fee is read after the first '
            'bill', () async {
          final kept = Completer<ApiResult<PricedCart?>>();
          when(() => loadBillRules(_uid)).thenAnswer((_) => kept.future);
          await enter();
          await send(_area('a1', fee: 35));
          await send(_changed(_cart1));
          expect(bloc.state.feeChange, isNull);

          kept.complete(ApiSuccess(_kept()));
          await settle();

          expect(bloc.state.feeChange, unseen);
        });

        test('should not come back when it was seen', () async {
          await openNewRun(_kept());
          await send(const CartFeeChangeSeen());

          await send(_changed(_cart2));
          await send(_opened(_cart1));

          expect(bloc.state.feeChange, isNull);
        });

        test('should be null when the fee is the kept one', () async {
          await openNewRun(_kept(), fee: 25);

          expect(bloc.state.feeChange, isNull);
        });

        for (final (name, kept) in [
          ('cart', _kept(cart: _cart2)),
          ('switch', _kept(useBalance: true)),
          ('area', _kept(areaId: 'a2')),
        ]) {
          test(
            'should be null when the kept fee is of another $name',
            () async {
              await openNewRun(kept);

              expect(bloc.state.bill?.deliveryFee, 35);
              expect(bloc.state.feeChange, isNull);
            },
          );
        }

        test('should be null when the kept cart comes back after another '
            'one', () async {
          await openNewRun(_kept(cart: _cart2));

          await send(_changed(_cart2));

          expect(bloc.state.feeChange, isNull);
        });
      });

      group('CartFeeChangeSeen', () {
        test('should clear only the change when it is added', () async {
          await openChanged();
          final before = bloc.state;

          await send(const CartFeeChangeSeen());

          expect(states, [
            CartPageState(
              cart: before.cart,
              bill: before.bill,
              pickupBill: before.pickupBill,
              hasRules: true,
            ),
          ]);
        });

        test('should leave no change when the cart opens again', () async {
          await openChanged();
          await send(const CartFeeChangeSeen());
          states.clear();

          await send(_opened(_cart1));

          expect(states, isEmpty);
        });

        test('should start from the seen fee when the fee changes '
            'again', () async {
          await openChanged();
          await send(const CartFeeChangeSeen());

          await send(_area('a1', fee: 40));

          expect(bloc.state.feeChange, (from: 35, to: 40));
        });

        test('should not end the check that runs when it is added', () async {
          await openChanged();
          final calls = stubSlow();
          await send(_opened(_cart2));

          await send(const CartFeeChangeSeen());
          calls.single.complete(
            ApiSuccess(
              _answer(
                requestOf(_cart2),
                rules: _rules(
                  balance: const BalanceRule(available: 90, minUse: 20),
                ),
                fee: 35,
              ),
            ),
          );
          await settle();

          expect(bloc.state.bill?.balance?.available, 90);
          verifyCalls(1);
        });
      });
    });

    group('close', () {
      test('should stop the menu when it is closed', () async {
        await bloc.close();

        expect(menus.hasListener, isFalse);
      });

      test('should emit nothing when the answer comes after it', () async {
        await enter();
        final calls = stubSlow();
        await send(_opened(_cart1));
        states.clear();
        await bloc.close();

        calls.single.complete(ApiSuccess(_answer(requestOf(_cart1))));
        await settle();

        expect(states, isEmpty);
      });
    });
  });

  group('CartPageState', () {
    CartPageState stateWith(Cart cart, Menu menu, {BillRules? rules}) =>
        CartPageState(
          cart: cart,
          pickupBill: _answer(
            requestOf(cart, areaId: null),
            menu: menu,
            rules: rules,
          ),
        );

    group('nothingToOrder', () {
      const nothing = Menu(categories: [], meals: []);

      test('should be true when no line is billed', () {
        expect(stateWith(_cart1, nothing).nothingToOrder, isTrue);
      });

      test('should be false when one line is billed', () {
        final state = stateWith(_cart1, _menu(isFeteerOut: true));

        expect(state.nothingToOrder, isFalse);
      });

      test('should be false when a line has no status yet', () {
        expect(CartPageState(cart: _cart1).nothingToOrder, isFalse);
      });

      test('should be false when the cart is empty', () {
        expect(const CartPageState().nothingToOrder, isFalse);
      });
    });

    group('codeOf', () {
      final state = stateWith(
        _codeCart1,
        _menu(),
        rules: _rules(code: _goodCode),
      );

      test('should be the code of the bill when another cart has the same '
          'code', () {
        expect(state.codeOf(_codeCart2), isA<CodeApplied>());
      });

      test('should be null when the cart has another code', () {
        expect(state.codeOf(_cart1.withPromoCode('OLD10')), isNull);
      });

      test('should be null when the cart has no code', () {
        expect(state.codeOf(_cart1), isNull);
      });

      test('should be null when there is no bill', () {
        expect(const CartPageState().codeOf(_codeCart1), isNull);
      });
    });
  });
}
