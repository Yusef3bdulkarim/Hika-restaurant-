import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/usecases/accept_line_prices.dart';
import 'package:hika_app/features/cart/domain/usecases/add_to_cart.dart';
import 'package:hika_app/features/cart/domain/usecases/change_line_qty.dart';
import 'package:hika_app/features/cart/domain/usecases/clear_cart.dart';
import 'package:hika_app/features/cart/domain/usecases/empty_cart.dart';
import 'package:hika_app/features/cart/domain/usecases/load_cart.dart';
import 'package:hika_app/features/cart/domain/usecases/replace_line.dart';
import 'package:hika_app/features/cart/domain/usecases/restore_cart.dart';
import 'package:hika_app/features/cart/domain/usecases/return_lines.dart';
import 'package:hika_app/features/cart/domain/usecases/set_promo_code.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockLoadCart extends Mock implements LoadCart {}

class _MockAddToCart extends Mock implements AddToCart {}

class _MockChangeLineQty extends Mock implements ChangeLineQty {}

class _MockSetPromoCode extends Mock implements SetPromoCode {}

class _MockReplaceLine extends Mock implements ReplaceLine {}

class _MockAcceptLinePrices extends Mock implements AcceptLinePrices {}

class _MockClearCart extends Mock implements ClearCart {}

class _MockRestoreCart extends Mock implements RestoreCart {}

class _MockEmptyCart extends Mock implements EmptyCart {}

class _MockReturnLines extends Mock implements ReturnLines {}

void main() {
  late _MockLoadCart mockLoadCart;
  late _MockAddToCart mockAddToCart;
  late _MockChangeLineQty mockChangeLineQty;
  late _MockSetPromoCode mockSetPromoCode;
  late _MockReplaceLine mockReplaceLine;
  late _MockAcceptLinePrices mockAcceptLinePrices;
  late _MockClearCart mockClearCart;
  late _MockRestoreCart mockRestoreCart;
  late _MockEmptyCart mockEmptyCart;
  late _MockReturnLines mockReturnLines;

  const uid = 'u1';
  final line = ItemLine(itemId: 'i1', name: 'بيتزا', qty: 1, unitPrice: 100);
  final otherLine = ItemLine(itemId: 'i2', name: 'فطير', qty: 2, unitPrice: 80);
  final storedCart = Cart(lines: [otherLine]);
  final addedCart = Cart(lines: [otherLine, line]);
  final seeded = CartState(uid: uid, cart: storedCart);
  const loadFailed = CartState(uid: uid, loadFailed: true);
  const cleared = CartState(uid: uid, notice: CartClearedNotice(1));

  setUpAll(() {
    registerFallbackValue((uid: '', cart: Cart.empty, line: line));
    registerFallbackValue((uid: '', cart: Cart.empty, key: '', qty: 0));
    registerFallbackValue((uid: '', cart: Cart.empty, code: null));
    registerFallbackValue((uid: '', cart: Cart.empty, oldKey: '', line: line));
    registerFallbackValue((uid: '', cart: Cart.empty, prices: <String, int>{}));
    registerFallbackValue((uid: '', cart: Cart.empty));
    registerFallbackValue((uid: '', cart: Cart.empty, lines: <CartLine>[]));
    registerFallbackValue((
      uid: '',
      cart: Cart.empty,
      lines: <CartLine>[],
      promoCode: null,
      onlyIfEmpty: false,
    ));
  });

  setUp(() {
    mockLoadCart = _MockLoadCart();
    mockAddToCart = _MockAddToCart();
    mockChangeLineQty = _MockChangeLineQty();
    mockSetPromoCode = _MockSetPromoCode();
    mockReplaceLine = _MockReplaceLine();
    mockAcceptLinePrices = _MockAcceptLinePrices();
    mockClearCart = _MockClearCart();
    mockRestoreCart = _MockRestoreCart();
    mockEmptyCart = _MockEmptyCart();
    mockReturnLines = _MockReturnLines();
  });

  CartBloc buildBloc() => CartBloc(
    mockLoadCart,
    mockAddToCart,
    mockChangeLineQty,
    mockSetPromoCode,
    mockReplaceLine,
    mockAcceptLinePrices,
    mockClearCart,
    mockRestoreCart,
    mockEmptyCart,
    mockReturnLines,
  );

  void stubLoad(ApiResult<Cart> result) {
    when(() => mockLoadCart(any())).thenAnswer((_) async => result);
  }

  void stubAdd(ApiResult<CartAdd> result) {
    when(() => mockAddToCart(any())).thenAnswer((_) async => result);
  }

  void stubQty(ApiResult<Cart> result) {
    when(() => mockChangeLineQty(any())).thenAnswer((_) async => result);
  }

  void stubPromo(ApiResult<Cart> result) {
    when(() => mockSetPromoCode(any())).thenAnswer((_) async => result);
  }

  void stubReplace(ApiResult<CartReplace> result) {
    when(() => mockReplaceLine(any())).thenAnswer((_) async => result);
  }

  void stubPrices(ApiResult<Cart> result) {
    when(() => mockAcceptLinePrices(any())).thenAnswer((_) async => result);
  }

  void stubClear(ApiResult<Cart> result) {
    when(() => mockClearCart(any())).thenAnswer((_) async => result);
  }

  void stubRestore(ApiResult<Cart> result) {
    when(() => mockRestoreCart(any())).thenAnswer((_) async => result);
  }

  void stubEmpty(ApiResult<Cart> result) {
    when(() => mockEmptyCart(any())).thenAnswer((_) async => result);
  }

  void stubReturn(ApiResult<Cart?> result) {
    when(() => mockReturnLines(any())).thenAnswer((_) async => result);
  }

  group('CartBloc', () {
    test('should start with no account and an empty cart when created', () {
      final bloc = buildBloc();

      expect(bloc.state, const CartState());

      bloc.close();
    });

    group('CartUserChanged', () {
      blocTest<CartBloc, CartState>(
        'should emit the stored cart when a new account loads it',
        build: () {
          stubLoad(ApiSuccess(storedCart));
          return buildBloc();
        },
        act: (bloc) => bloc.add(const CartUserChanged(uid)),
        expect: () => [seeded],
        verify: (_) => verify(() => mockLoadCart(uid)).called(1),
      );

      blocTest<CartBloc, CartState>(
        'should emit an empty cart marked load failed with no notice when the '
        'load fails',
        build: () {
          stubLoad(const ApiFailure(CacheFailure()));
          return buildBloc();
        },
        act: (bloc) => bloc.add(const CartUserChanged(uid)),
        expect: () => const [loadFailed],
      );

      blocTest<CartBloc, CartState>(
        'should emit nothing and not load when the account is the same',
        build: buildBloc,
        seed: () => seeded,
        act: (bloc) => bloc.add(const CartUserChanged(uid)),
        expect: () => const <CartState>[],
        verify: (_) => verifyNever(() => mockLoadCart(any())),
      );

      blocTest<CartBloc, CartState>(
        'should emit nothing when there is still no account',
        build: buildBloc,
        act: (bloc) => bloc.add(const CartUserChanged(null)),
        expect: () => const <CartState>[],
        verify: (_) => verifyNever(() => mockLoadCart(any())),
      );

      blocTest<CartBloc, CartState>(
        'should emit an empty cart with no account when the account leaves',
        build: buildBloc,
        seed: () => seeded,
        act: (bloc) => bloc.add(const CartUserChanged(null)),
        expect: () => const [CartState()],
        verify: (_) => verifyNever(() => mockLoadCart(any())),
      );

      blocTest<CartBloc, CartState>(
        'should emit the other account cart when the account changes',
        build: () {
          stubLoad(ApiSuccess(addedCart));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc.add(const CartUserChanged('u2')),
        expect: () => [CartState(uid: 'u2', cart: addedCart)],
        verify: (_) => verify(() => mockLoadCart('u2')).called(1),
      );
    });

    group('CartReloaded', () {
      late Completer<ApiResult<Cart>> reload;

      blocTest<CartBloc, CartState>(
        'should emit the stored cart with load failed off when the read works',
        build: () {
          stubLoad(ApiSuccess(storedCart));
          return buildBloc();
        },
        seed: () => loadFailed,
        act: (bloc) => bloc.add(const CartReloaded()),
        expect: () => [seeded],
        verify: (_) => verify(() => mockLoadCart(uid)).called(1),
      );

      blocTest<CartBloc, CartState>(
        'should emit a new load failed state each time when the read keeps '
        'failing',
        build: () {
          stubLoad(const ApiFailure(CacheFailure()));
          return buildBloc();
        },
        seed: () => loadFailed,
        act: (bloc) => bloc
          ..add(const CartReloaded())
          ..add(const CartReloaded()),
        expect: () => const [
          CartState(
            uid: uid,
            loadFailed: true,
            notice: CartSaveFailedNotice(1),
          ),
          CartState(
            uid: uid,
            loadFailed: true,
            notice: CartSaveFailedNotice(2),
          ),
        ],
      );

      blocTest<CartBloc, CartState>(
        'should emit nothing and not load when the last load worked',
        build: buildBloc,
        seed: () => seeded,
        act: (bloc) => bloc.add(const CartReloaded()),
        expect: () => const <CartState>[],
        verify: (_) => verifyNever(() => mockLoadCart(any())),
      );

      blocTest<CartBloc, CartState>(
        'should emit nothing and not load when there is no account',
        build: buildBloc,
        act: (bloc) => bloc.add(const CartReloaded()),
        expect: () => const <CartState>[],
        verify: (_) => verifyNever(() => mockLoadCart(any())),
      );

      blocTest<CartBloc, CartState>(
        'should end with no cart when the account leaves during the read',
        build: () {
          reload = Completer<ApiResult<Cart>>();
          when(() => mockLoadCart(any())).thenAnswer((_) => reload.future);
          return buildBloc();
        },
        seed: () => loadFailed,
        act: (bloc) async {
          bloc
            ..add(const CartReloaded())
            ..add(const CartUserChanged(null));
          await Future<void>.delayed(Duration.zero);
          reload.complete(ApiSuccess(storedCart));
        },
        expect: () => [seeded, const CartState()],
      );

      blocTest<CartBloc, CartState>(
        'should add to the cart read again when the add comes during the read',
        build: () {
          reload = Completer<ApiResult<Cart>>();
          when(() => mockLoadCart(any())).thenAnswer((_) => reload.future);
          stubAdd(ApiSuccess((cart: addedCart, capped: false)));
          return buildBloc();
        },
        seed: () => loadFailed,
        act: (bloc) async {
          bloc
            ..add(const CartReloaded())
            ..add(CartLineAdded(line));
          await Future<void>.delayed(Duration.zero);
          reload.complete(ApiSuccess(storedCart));
        },
        expect: () => [seeded, CartState(uid: uid, cart: addedCart)],
        verify: (_) => verify(
          () => mockAddToCart((uid: uid, cart: storedCart, line: line)),
        ).called(1),
      );
    });

    group('CartLineAdded', () {
      blocTest<CartBloc, CartState>(
        'should emit the saved cart with no notice when the add succeeds',
        build: () {
          stubAdd(ApiSuccess((cart: addedCart, capped: false)));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc.add(CartLineAdded(line)),
        expect: () => [CartState(uid: uid, cart: addedCart)],
        verify: (_) => verify(
          () => mockAddToCart((uid: uid, cart: storedCart, line: line)),
        ).called(1),
      );

      blocTest<CartBloc, CartState>(
        'should emit a capped notice when the add was capped',
        build: () {
          stubAdd(ApiSuccess((cart: addedCart, capped: true)));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc.add(CartLineAdded(line)),
        expect: () => [
          CartState(
            uid: uid,
            cart: addedCart,
            notice: const CartCappedNotice(1),
          ),
        ],
      );

      blocTest<CartBloc, CartState>(
        'should keep the cart with a save failed notice when the save fails',
        build: () {
          stubAdd(const ApiFailure(CacheFailure()));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc.add(CartLineAdded(line)),
        expect: () => [
          CartState(
            uid: uid,
            cart: storedCart,
            notice: const CartSaveFailedNotice(1),
          ),
        ],
      );

      blocTest<CartBloc, CartState>(
        'should emit a save failed notice and not save when there is no account',
        build: buildBloc,
        act: (bloc) => bloc.add(CartLineAdded(line)),
        expect: () => const [CartState(notice: CartSaveFailedNotice(1))],
        verify: (_) => verifyNever(() => mockAddToCart(any())),
      );

      blocTest<CartBloc, CartState>(
        'should emit two notices when the same capped add is sent twice',
        build: () {
          stubAdd(ApiSuccess((cart: addedCart, capped: true)));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc
          ..add(CartLineAdded(line))
          ..add(CartLineAdded(line)),
        expect: () => [
          CartState(
            uid: uid,
            cart: addedCart,
            notice: const CartCappedNotice(1),
          ),
          CartState(
            uid: uid,
            cart: addedCart,
            notice: const CartCappedNotice(2),
          ),
        ],
      );

      late Completer<ApiResult<Cart>> load;

      blocTest<CartBloc, CartState>(
        'should add to the loaded cart when the add comes during the load',
        build: () {
          load = Completer<ApiResult<Cart>>();
          when(() => mockLoadCart(any())).thenAnswer((_) => load.future);
          stubAdd(ApiSuccess((cart: addedCart, capped: false)));
          return buildBloc();
        },
        act: (bloc) async {
          bloc
            ..add(const CartUserChanged(uid))
            ..add(CartLineAdded(line));
          await Future<void>.delayed(Duration.zero);
          load.complete(ApiSuccess(storedCart));
        },
        expect: () => [seeded, CartState(uid: uid, cart: addedCart)],
        verify: (_) => verify(
          () => mockAddToCart((uid: uid, cart: storedCart, line: line)),
        ).called(1),
      );

      blocTest<CartBloc, CartState>(
        'should add to the stored cart read again when the last load failed',
        build: () {
          stubLoad(ApiSuccess(storedCart));
          stubAdd(ApiSuccess((cart: addedCart, capped: false)));
          return buildBloc();
        },
        seed: () => loadFailed,
        act: (bloc) => bloc.add(CartLineAdded(line)),
        expect: () => [CartState(uid: uid, cart: addedCart)],
        verify: (_) {
          verify(() => mockLoadCart(uid)).called(1);
          verify(() => mockAddToCart((uid: uid, cart: storedCart, line: line)))
              .called(1);
        },
      );

      blocTest<CartBloc, CartState>(
        'should emit a save failed notice and not save when the stored cart '
        'still cannot be read',
        build: () {
          stubLoad(const ApiFailure(CacheFailure()));
          return buildBloc();
        },
        seed: () => loadFailed,
        act: (bloc) => bloc.add(CartLineAdded(line)),
        expect: () => const [
          CartState(
            uid: uid,
            loadFailed: true,
            notice: CartSaveFailedNotice(1),
          ),
        ],
        verify: (_) => verifyNever(() => mockAddToCart(any())),
      );

      blocTest<CartBloc, CartState>(
        'should show the stored cart read again when the save after it fails',
        build: () {
          stubLoad(ApiSuccess(storedCart));
          stubAdd(const ApiFailure(CacheFailure()));
          return buildBloc();
        },
        seed: () => loadFailed,
        act: (bloc) => bloc.add(CartLineAdded(line)),
        expect: () => [
          CartState(
            uid: uid,
            cart: storedCart,
            notice: const CartSaveFailedNotice(1),
          ),
        ],
      );

      blocTest<CartBloc, CartState>(
        'should not read the stored cart again when the last load succeeded',
        build: () {
          stubAdd(ApiSuccess((cart: addedCart, capped: false)));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc.add(CartLineAdded(line)),
        verify: (_) => verifyNever(() => mockLoadCart(any())),
      );
    });

    group('CartLineQtyChanged', () {
      blocTest<CartBloc, CartState>(
        'should emit the saved cart with no notice when the change succeeds',
        build: () {
          stubQty(const ApiSuccess(Cart.empty));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc.add(CartLineQtyChanged(otherLine.key, 0)),
        expect: () => const [CartState(uid: uid)],
        verify: (_) => verify(
          () => mockChangeLineQty((
            uid: uid,
            cart: storedCart,
            key: otherLine.key,
            qty: 0,
          )),
        ).called(1),
      );

      blocTest<CartBloc, CartState>(
        'should keep the cart with a save failed notice when the save fails',
        build: () {
          stubQty(const ApiFailure(CacheFailure()));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc.add(CartLineQtyChanged(otherLine.key, 3)),
        expect: () => [
          CartState(
            uid: uid,
            cart: storedCart,
            notice: const CartSaveFailedNotice(1),
          ),
        ],
      );

      blocTest<CartBloc, CartState>(
        'should emit a save failed notice and not save when there is no account',
        build: buildBloc,
        act: (bloc) => bloc.add(CartLineQtyChanged(otherLine.key, 3)),
        expect: () => const [CartState(notice: CartSaveFailedNotice(1))],
        verify: (_) => verifyNever(() => mockChangeLineQty(any())),
      );

      blocTest<CartBloc, CartState>(
        'should change the stored cart read again when the last load failed',
        build: () {
          stubLoad(ApiSuccess(storedCart));
          stubQty(const ApiSuccess(Cart.empty));
          return buildBloc();
        },
        seed: () => loadFailed,
        act: (bloc) => bloc.add(CartLineQtyChanged(otherLine.key, 0)),
        expect: () => const [CartState(uid: uid)],
        verify: (_) => verify(
          () => mockChangeLineQty((
            uid: uid,
            cart: storedCart,
            key: otherLine.key,
            qty: 0,
          )),
        ).called(1),
      );

      blocTest<CartBloc, CartState>(
        'should emit a save failed notice and not save when the stored cart '
        'still cannot be read',
        build: () {
          stubLoad(const ApiFailure(CacheFailure()));
          return buildBloc();
        },
        seed: () => loadFailed,
        act: (bloc) => bloc.add(CartLineQtyChanged(otherLine.key, 3)),
        expect: () => const [
          CartState(
            uid: uid,
            loadFailed: true,
            notice: CartSaveFailedNotice(1),
          ),
        ],
        verify: (_) => verifyNever(() => mockChangeLineQty(any())),
      );
    });

    group('CartLineReplaced', () {
      final nextCart = Cart(lines: [line]);

      blocTest<CartBloc, CartState>(
        'should emit the saved cart with no notice when the change succeeds',
        build: () {
          stubReplace(
            ApiSuccess((cart: nextCart, merged: false, capped: false)),
          );
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc.add(CartLineReplaced(otherLine.key, line)),
        expect: () => [CartState(uid: uid, cart: nextCart)],
        verify: (_) => verify(
          () => mockReplaceLine((
            uid: uid,
            cart: storedCart,
            oldKey: otherLine.key,
            line: line,
          )),
        ).called(1),
      );

      blocTest<CartBloc, CartState>(
        'should emit a merged notice when the line joined another one',
        build: () {
          stubReplace(
            ApiSuccess((cart: nextCart, merged: true, capped: false)),
          );
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc.add(CartLineReplaced(otherLine.key, line)),
        expect: () => [
          CartState(
            uid: uid,
            cart: nextCart,
            notice: const CartMergedNotice(1),
          ),
        ],
      );

      blocTest<CartBloc, CartState>(
        'should emit only the merged notice when the line was merged and capped',
        build: () {
          stubReplace(ApiSuccess((cart: nextCart, merged: true, capped: true)));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc.add(CartLineReplaced(otherLine.key, line)),
        expect: () => [
          CartState(
            uid: uid,
            cart: nextCart,
            notice: const CartMergedNotice(1),
          ),
        ],
      );

      blocTest<CartBloc, CartState>(
        'should emit a capped notice when the line was only capped',
        build: () {
          stubReplace(
            ApiSuccess((cart: nextCart, merged: false, capped: true)),
          );
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc.add(CartLineReplaced(otherLine.key, line)),
        expect: () => [
          CartState(
            uid: uid,
            cart: nextCart,
            notice: const CartCappedNotice(1),
          ),
        ],
      );

      blocTest<CartBloc, CartState>(
        'should keep the cart with a save failed notice when the save fails',
        build: () {
          stubReplace(const ApiFailure(CacheFailure()));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc.add(CartLineReplaced(otherLine.key, line)),
        expect: () => [
          CartState(
            uid: uid,
            cart: storedCart,
            notice: const CartSaveFailedNotice(1),
          ),
        ],
      );

      blocTest<CartBloc, CartState>(
        'should emit a save failed notice and not save when there is no account',
        build: buildBloc,
        act: (bloc) => bloc.add(CartLineReplaced(otherLine.key, line)),
        expect: () => const [CartState(notice: CartSaveFailedNotice(1))],
        verify: (_) => verifyNever(() => mockReplaceLine(any())),
      );

      blocTest<CartBloc, CartState>(
        'should change the stored cart read again when the last load failed',
        build: () {
          stubLoad(ApiSuccess(storedCart));
          stubReplace(
            ApiSuccess((cart: nextCart, merged: false, capped: false)),
          );
          return buildBloc();
        },
        seed: () => loadFailed,
        act: (bloc) => bloc.add(CartLineReplaced(otherLine.key, line)),
        expect: () => [CartState(uid: uid, cart: nextCart)],
        verify: (_) => verify(
          () => mockReplaceLine((
            uid: uid,
            cart: storedCart,
            oldKey: otherLine.key,
            line: line,
          )),
        ).called(1),
      );

      blocTest<CartBloc, CartState>(
        'should emit a save failed notice and not save when the stored cart '
        'still cannot be read',
        build: () {
          stubLoad(const ApiFailure(CacheFailure()));
          return buildBloc();
        },
        seed: () => loadFailed,
        act: (bloc) => bloc.add(CartLineReplaced(otherLine.key, line)),
        expect: () => const [
          CartState(
            uid: uid,
            loadFailed: true,
            notice: CartSaveFailedNotice(1),
          ),
        ],
        verify: (_) => verifyNever(() => mockReplaceLine(any())),
      );
    });

    group('CartPricesAccepted', () {
      final prices = {otherLine.key: 90};
      final nextCart = Cart(lines: [otherLine.withUnitPrice(90)]);

      blocTest<CartBloc, CartState>(
        'should emit the saved cart with no notice when the change succeeds',
        build: () {
          stubPrices(ApiSuccess(nextCart));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc.add(CartPricesAccepted(prices)),
        expect: () => [CartState(uid: uid, cart: nextCart)],
        verify: (_) => verify(
          () => mockAcceptLinePrices((
            uid: uid,
            cart: storedCart,
            prices: prices,
          )),
        ).called(1),
      );

      blocTest<CartBloc, CartState>(
        'should keep the cart with a save failed notice when the save fails',
        build: () {
          stubPrices(const ApiFailure(CacheFailure()));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc.add(CartPricesAccepted(prices)),
        expect: () => [
          CartState(
            uid: uid,
            cart: storedCart,
            notice: const CartSaveFailedNotice(1),
          ),
        ],
      );

      blocTest<CartBloc, CartState>(
        'should emit a save failed notice and not save when there is no account',
        build: buildBloc,
        act: (bloc) => bloc.add(CartPricesAccepted(prices)),
        expect: () => const [CartState(notice: CartSaveFailedNotice(1))],
        verify: (_) => verifyNever(() => mockAcceptLinePrices(any())),
      );

      blocTest<CartBloc, CartState>(
        'should change the stored cart read again when the last load failed',
        build: () {
          stubLoad(ApiSuccess(storedCart));
          stubPrices(ApiSuccess(nextCart));
          return buildBloc();
        },
        seed: () => loadFailed,
        act: (bloc) => bloc.add(CartPricesAccepted(prices)),
        expect: () => [CartState(uid: uid, cart: nextCart)],
        verify: (_) => verify(
          () => mockAcceptLinePrices((
            uid: uid,
            cart: storedCart,
            prices: prices,
          )),
        ).called(1),
      );

      blocTest<CartBloc, CartState>(
        'should emit a save failed notice and not save when the stored cart '
        'still cannot be read',
        build: () {
          stubLoad(const ApiFailure(CacheFailure()));
          return buildBloc();
        },
        seed: () => loadFailed,
        act: (bloc) => bloc.add(CartPricesAccepted(prices)),
        expect: () => const [
          CartState(
            uid: uid,
            loadFailed: true,
            notice: CartSaveFailedNotice(1),
          ),
        ],
        verify: (_) => verifyNever(() => mockAcceptLinePrices(any())),
      );
    });

    group('CartCleared', () {
      final promoCart = Cart(lines: [otherLine], promoCode: 'HIKA20');
      final clearedPromoCart = Cart(promoCode: 'HIKA20');

      blocTest<CartBloc, CartState>(
        'should emit no lines, the same code and a cleared notice when the '
        'clear succeeds',
        build: () {
          stubClear(ApiSuccess(clearedPromoCart));
          return buildBloc();
        },
        seed: () => CartState(uid: uid, cart: promoCart),
        act: (bloc) => bloc.add(const CartCleared()),
        expect: () => [
          CartState(
            uid: uid,
            cart: clearedPromoCart,
            notice: const CartClearedNotice(1),
          ),
        ],
        verify: (_) =>
            verify(() => mockClearCart((uid: uid, cart: promoCart))).called(1),
      );

      blocTest<CartBloc, CartState>(
        'should keep the lines with a save failed notice when the save fails',
        build: () {
          stubClear(const ApiFailure(CacheFailure()));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc.add(const CartCleared()),
        expect: () => [
          CartState(
            uid: uid,
            cart: storedCart,
            notice: const CartSaveFailedNotice(1),
          ),
        ],
      );

      blocTest<CartBloc, CartState>(
        'should emit no notice and not save when the cart has no lines',
        build: buildBloc,
        seed: () => const CartState(uid: uid),
        act: (bloc) => bloc.add(const CartCleared()),
        expect: () => const <CartState>[],
        verify: (_) => verifyNever(() => mockClearCart(any())),
      );

      blocTest<CartBloc, CartState>(
        'should emit a save failed notice and not save when there is no account',
        build: buildBloc,
        act: (bloc) => bloc.add(const CartCleared()),
        expect: () => const [CartState(notice: CartSaveFailedNotice(1))],
        verify: (_) => verifyNever(() => mockClearCart(any())),
      );

      blocTest<CartBloc, CartState>(
        'should clear the stored cart read again when the last load failed',
        build: () {
          stubLoad(ApiSuccess(storedCart));
          stubClear(const ApiSuccess(Cart.empty));
          return buildBloc();
        },
        seed: () => loadFailed,
        act: (bloc) => bloc.add(const CartCleared()),
        expect: () => const [cleared],
        verify: (_) =>
            verify(() => mockClearCart((uid: uid, cart: storedCart))).called(1),
      );

      blocTest<CartBloc, CartState>(
        'should show the stored cart with no notice and not save when the one '
        'read again has no lines',
        build: () {
          stubLoad(ApiSuccess(clearedPromoCart));
          return buildBloc();
        },
        seed: () => loadFailed,
        act: (bloc) => bloc.add(const CartCleared()),
        expect: () => [CartState(uid: uid, cart: clearedPromoCart)],
        verify: (_) => verifyNever(() => mockClearCart(any())),
      );

      blocTest<CartBloc, CartState>(
        'should emit a save failed notice and not save when the stored cart '
        'still cannot be read',
        build: () {
          stubLoad(const ApiFailure(CacheFailure()));
          return buildBloc();
        },
        seed: () => loadFailed,
        act: (bloc) => bloc.add(const CartCleared()),
        expect: () => const [
          CartState(
            uid: uid,
            loadFailed: true,
            notice: CartSaveFailedNotice(1),
          ),
        ],
        verify: (_) => verifyNever(() => mockClearCart(any())),
      );
    });

    group('CartRestoreRequested', () {
      // A record compares its list by identity, so the lines are checked apart.
      void verifyRestored(List<CartLine> lines) {
        final params =
            verify(() => mockRestoreCart(captureAny())).captured.single
                as ({String uid, Cart cart, List<CartLine> lines});
        expect((params.uid, params.cart), (uid, Cart.empty));
        expect(params.lines, lines);
      }

      void verifyNotRestored() => verifyNever(() => mockRestoreCart(any()));

      setUp(() {
        stubClear(const ApiSuccess(Cart.empty));
        stubRestore(ApiSuccess(storedCart));
      });

      blocTest<CartBloc, CartState>(
        'should put the cleared lines back with no notice when it comes after '
        'a clear',
        build: buildBloc,
        seed: () => seeded,
        act: (bloc) => bloc
          ..add(const CartCleared())
          ..add(const CartRestoreRequested()),
        expect: () => [cleared, seeded],
        verify: (_) => verifyRestored([otherLine]),
      );

      blocTest<CartBloc, CartState>(
        'should do nothing when nothing was cleared',
        build: buildBloc,
        seed: () => const CartState(uid: uid),
        act: (bloc) => bloc.add(const CartRestoreRequested()),
        expect: () => const <CartState>[],
        verify: (_) => verifyNotRestored(),
      );

      blocTest<CartBloc, CartState>(
        'should do nothing when there is no account',
        build: buildBloc,
        act: (bloc) => bloc.add(const CartRestoreRequested()),
        expect: () => const <CartState>[],
        verify: (_) => verifyNotRestored(),
      );

      blocTest<CartBloc, CartState>(
        'should restore once when it is sent twice',
        build: buildBloc,
        seed: () => seeded,
        act: (bloc) => bloc
          ..add(const CartCleared())
          ..add(const CartRestoreRequested())
          ..add(const CartRestoreRequested()),
        expect: () => [cleared, seeded],
        verify: (_) => verifyRestored([otherLine]),
      );

      blocTest<CartBloc, CartState>(
        'should do nothing when the clear was not saved',
        build: () {
          stubClear(const ApiFailure(CacheFailure()));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc
          ..add(const CartCleared())
          ..add(const CartRestoreRequested()),
        expect: () => [
          CartState(
            uid: uid,
            cart: storedCart,
            notice: const CartSaveFailedNotice(1),
          ),
        ],
        verify: (_) => verifyNotRestored(),
      );

      blocTest<CartBloc, CartState>(
        'should do nothing when a line was added after the clear',
        build: () {
          stubAdd(ApiSuccess((cart: Cart(lines: [line]), capped: false)));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc
          ..add(const CartCleared())
          ..add(CartLineAdded(line))
          ..add(const CartRestoreRequested()),
        expect: () => [
          cleared,
          CartState(
            uid: uid,
            cart: Cart(lines: [line]),
          ),
        ],
        verify: (_) => verifyNotRestored(),
      );

      blocTest<CartBloc, CartState>(
        'should do nothing when the line added after the clear was removed',
        build: () {
          stubAdd(ApiSuccess((cart: Cart(lines: [line]), capped: false)));
          stubQty(const ApiSuccess(Cart.empty));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc
          ..add(const CartCleared())
          ..add(CartLineAdded(line))
          ..add(CartLineQtyChanged(line.key, 0))
          ..add(const CartRestoreRequested()),
        skip: 2,
        expect: () => const [CartState(uid: uid)],
        verify: (_) => verifyNotRestored(),
      );

      blocTest<CartBloc, CartState>(
        'should do nothing when the account changed after the clear',
        build: () {
          stubLoad(const ApiSuccess(Cart.empty));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc
          ..add(const CartCleared())
          ..add(const CartUserChanged('u2'))
          ..add(const CartRestoreRequested()),
        expect: () => const [cleared, CartState(uid: 'u2')],
        verify: (_) => verifyNotRestored(),
      );

      blocTest<CartBloc, CartState>(
        'should do nothing when the account left and came back after the clear',
        build: () {
          stubLoad(const ApiSuccess(Cart.empty));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc
          ..add(const CartCleared())
          ..add(const CartUserChanged(null))
          ..add(const CartUserChanged(uid))
          ..add(const CartRestoreRequested()),
        expect: () => const [cleared, CartState(), CartState(uid: uid)],
        verify: (_) => verifyNotRestored(),
      );

      blocTest<CartBloc, CartState>(
        'should do nothing when the promo code changed after the clear',
        build: () {
          stubPromo(ApiSuccess(Cart(promoCode: 'HIKA20')));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc
          ..add(const CartCleared())
          ..add(const CartPromoCodeSet('HIKA20'))
          ..add(const CartRestoreRequested()),
        expect: () => [
          cleared,
          CartState(
            uid: uid,
            cart: Cart(promoCode: 'HIKA20'),
          ),
        ],
        verify: (_) => verifyNotRestored(),
      );

      blocTest<CartBloc, CartState>(
        'should put the lines back when an event after the clear left the cart '
        'equal',
        build: () {
          stubPrices(const ApiSuccess(Cart.empty));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc
          ..add(const CartCleared())
          ..add(CartPricesAccepted({otherLine.key: 90}))
          ..add(const CartRestoreRequested()),
        expect: () => [cleared, const CartState(uid: uid), seeded],
        verify: (_) => verifyRestored([otherLine]),
      );

      blocTest<CartBloc, CartState>(
        'should put the lines back when a change after the clear was not saved',
        build: () {
          stubAdd(const ApiFailure(CacheFailure()));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc
          ..add(const CartCleared())
          ..add(CartLineAdded(line))
          ..add(const CartRestoreRequested()),
        expect: () => [
          cleared,
          const CartState(uid: uid, notice: CartSaveFailedNotice(2)),
          seeded,
        ],
        verify: (_) => verifyRestored([otherLine]),
      );

      blocTest<CartBloc, CartState>(
        'should put the lines back when the clear was sent twice',
        build: buildBloc,
        seed: () => seeded,
        act: (bloc) => bloc
          ..add(const CartCleared())
          ..add(const CartCleared())
          ..add(const CartRestoreRequested()),
        expect: () => [cleared, const CartState(uid: uid), seeded],
        verify: (_) => verifyRestored([otherLine]),
      );

      blocTest<CartBloc, CartState>(
        'should put back only the lines of the last clear when there were two',
        build: () {
          stubAdd(ApiSuccess((cart: Cart(lines: [line]), capped: false)));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc
          ..add(const CartCleared())
          ..add(CartLineAdded(line))
          ..add(const CartCleared())
          ..add(const CartRestoreRequested()),
        verify: (_) => verifyRestored([line]),
      );

      blocTest<CartBloc, CartState>(
        'should put back the lines of the stored cart when the clear read it '
        'again after a failed load',
        build: () {
          stubLoad(ApiSuccess(storedCart));
          return buildBloc();
        },
        seed: () => loadFailed,
        act: (bloc) => bloc
          ..add(const CartCleared())
          ..add(const CartRestoreRequested()),
        expect: () => [cleared, seeded],
        verify: (_) => verifyRestored([otherLine]),
      );

      blocTest<CartBloc, CartState>(
        'should keep the cart empty with a save failed notice when the save '
        'fails',
        build: () {
          stubRestore(const ApiFailure(CacheFailure()));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc
          ..add(const CartCleared())
          ..add(const CartRestoreRequested()),
        expect: () => const [
          cleared,
          CartState(uid: uid, notice: CartSaveFailedNotice(2)),
        ],
      );
    });

    group('CartOrdered', () {
      final orderedCart = Cart(lines: [otherLine, line], promoCode: 'HIKA20');

      blocTest<CartBloc, CartState>(
        'should emit no lines, no code and the notice with the order id when '
        'the save works',
        build: () {
          stubEmpty(const ApiSuccess(Cart.empty));
          return buildBloc();
        },
        seed: () => CartState(uid: uid, cart: orderedCart),
        act: (bloc) => bloc.add(const CartOrdered('o1')),
        expect: () => const [
          CartState(uid: uid, notice: CartOrderedNotice(1, 'o1')),
        ],
        verify: (_) => verify(() => mockEmptyCart(uid)).called(1),
      );

      blocTest<CartBloc, CartState>(
        'should emit an empty cart with no notice when the save fails',
        build: () {
          stubEmpty(const ApiFailure(CacheFailure()));
          return buildBloc();
        },
        seed: () => CartState(uid: uid, cart: orderedCart),
        act: (bloc) => bloc.add(const CartOrdered('o1')),
        expect: () => const [CartState(uid: uid)],
      );

      blocTest<CartBloc, CartState>(
        'should do nothing when there is no account',
        build: buildBloc,
        act: (bloc) => bloc.add(const CartOrdered('o1')),
        expect: () => const <CartState>[],
        verify: (_) => verifyNever(() => mockEmptyCart(any())),
      );

      blocTest<CartBloc, CartState>(
        'should not put the cleared lines back when the undo comes after it',
        build: () {
          stubClear(const ApiSuccess(Cart.empty));
          stubEmpty(const ApiSuccess(Cart.empty));
          stubRestore(ApiSuccess(storedCart));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc
          ..add(const CartCleared())
          ..add(const CartOrdered('o1'))
          ..add(const CartRestoreRequested()),
        expect: () => const [
          cleared,
          CartState(uid: uid, notice: CartOrderedNotice(2, 'o1')),
        ],
        verify: (_) => verifyNever(() => mockRestoreCart(any())),
      );

      blocTest<CartBloc, CartState>(
        'should have only the added line when a line is added right after it',
        build: () {
          stubEmpty(const ApiSuccess(Cart.empty));
          stubAdd(ApiSuccess((cart: Cart(lines: [line]), capped: false)));
          return buildBloc();
        },
        seed: () => CartState(uid: uid, cart: orderedCart),
        act: (bloc) => bloc
          ..add(const CartOrdered('o1'))
          ..add(CartLineAdded(line)),
        expect: () => [
          const CartState(uid: uid, notice: CartOrderedNotice(1, 'o1')),
          CartState(
            uid: uid,
            cart: Cart(lines: [line]),
          ),
        ],
        verify: (_) => verify(
          () => mockAddToCart((uid: uid, cart: Cart.empty, line: line)),
        ).called(1),
      );

      test('should not be equal when only the order id differs', () {
        expect(
          const CartOrderedNotice(1, 'o1'),
          isNot(const CartOrderedNotice(1, 'o2')),
        );
      });
    });

    group('CartOrderReturned', () {
      // One list: the use case gets the lines of the event as they are.
      final orderLines = [line];
      final returnedCart = Cart(lines: orderLines, promoCode: 'HIKA20');
      final returned = CartOrderReturned(
        orderId: 'o1',
        lines: orderLines,
        promoCode: 'HIKA20',
        onlyIfEmpty: true,
      );

      blocTest<CartBloc, CartState>(
        'should emit the returned cart and the returned notice when the save '
        'works',
        build: () {
          stubReturn(ApiSuccess(returnedCart));
          return buildBloc();
        },
        seed: () => const CartState(uid: uid),
        act: (bloc) => bloc.add(returned),
        expect: () => [
          CartState(
            uid: uid,
            cart: returnedCart,
            notice: const CartReturnedNotice(
              1,
              'o1',
              CartReturnResult.returned,
            ),
          ),
        ],
        verify: (_) => verify(
          () => mockReturnLines((
            uid: uid,
            cart: Cart.empty,
            lines: orderLines,
            promoCode: 'HIKA20',
            onlyIfEmpty: true,
          )),
        ).called(1),
      );

      blocTest<CartBloc, CartState>(
        'should pass onlyIfEmpty false to the use case when the return is '
        'forced',
        build: () {
          stubReturn(ApiSuccess(addedCart));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc.add(
          CartOrderReturned(
            orderId: 'o1',
            lines: orderLines,
            promoCode: null,
            onlyIfEmpty: false,
          ),
        ),
        expect: () => [
          CartState(
            uid: uid,
            cart: addedCart,
            notice: const CartReturnedNotice(
              1,
              'o1',
              CartReturnResult.returned,
            ),
          ),
        ],
        verify: (_) => verify(
          () => mockReturnLines((
            uid: uid,
            cart: storedCart,
            lines: orderLines,
            promoCode: null,
            onlyIfEmpty: false,
          )),
        ).called(1),
      );

      blocTest<CartBloc, CartState>(
        'should keep the cart and emit cartBusy when the use case leaves a '
        'cart with lines',
        build: () {
          stubReturn(const ApiSuccess(null));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc.add(returned),
        expect: () => [
          CartState(
            uid: uid,
            cart: storedCart,
            notice: const CartReturnedNotice(
              1,
              'o1',
              CartReturnResult.cartBusy,
            ),
          ),
        ],
      );

      blocTest<CartBloc, CartState>(
        'should keep the cart and emit failed when the save fails',
        build: () {
          stubReturn(const ApiFailure(CacheFailure()));
          return buildBloc();
        },
        seed: () => const CartState(uid: uid),
        act: (bloc) => bloc.add(returned),
        expect: () => const [
          CartState(
            uid: uid,
            notice: CartReturnedNotice(1, 'o1', CartReturnResult.failed),
          ),
        ],
      );

      blocTest<CartBloc, CartState>(
        'should emit failed without a return when the stored cart still cannot '
        'be read',
        build: () {
          stubLoad(const ApiFailure(CacheFailure()));
          return buildBloc();
        },
        seed: () => loadFailed,
        act: (bloc) => bloc.add(returned),
        expect: () => const [
          CartState(
            uid: uid,
            loadFailed: true,
            notice: CartReturnedNotice(1, 'o1', CartReturnResult.failed),
          ),
        ],
        verify: (_) => verifyNever(() => mockReturnLines(any())),
      );

      blocTest<CartBloc, CartState>(
        'should return into the stored cart read again when the last load '
        'failed',
        build: () {
          stubLoad(ApiSuccess(storedCart));
          stubReturn(const ApiSuccess(null));
          return buildBloc();
        },
        seed: () => loadFailed,
        act: (bloc) => bloc.add(returned),
        expect: () => [
          CartState(
            uid: uid,
            cart: storedCart,
            notice: const CartReturnedNotice(
              1,
              'o1',
              CartReturnResult.cartBusy,
            ),
          ),
        ],
        verify: (_) => verify(
          () => mockReturnLines((
            uid: uid,
            cart: storedCart,
            lines: orderLines,
            promoCode: 'HIKA20',
            onlyIfEmpty: true,
          )),
        ).called(1),
      );

      blocTest<CartBloc, CartState>(
        'should do nothing when there is no account',
        build: buildBloc,
        act: (bloc) => bloc.add(returned),
        expect: () => const <CartState>[],
        verify: (_) => verifyNever(() => mockReturnLines(any())),
      );

      blocTest<CartBloc, CartState>(
        'should emit cartBusy when a line is added right before it',
        build: () {
          stubAdd(ApiSuccess((cart: Cart(lines: [otherLine]), capped: false)));
          stubReturn(const ApiSuccess(null));
          return buildBloc();
        },
        seed: () => const CartState(uid: uid),
        act: (bloc) => bloc
          ..add(CartLineAdded(otherLine))
          ..add(returned),
        expect: () => [
          CartState(uid: uid, cart: storedCart),
          CartState(
            uid: uid,
            cart: storedCart,
            notice: const CartReturnedNotice(
              1,
              'o1',
              CartReturnResult.cartBusy,
            ),
          ),
        ],
        verify: (_) => verify(
          () => mockReturnLines((
            uid: uid,
            cart: storedCart,
            lines: orderLines,
            promoCode: 'HIKA20',
            onlyIfEmpty: true,
          )),
        ).called(1),
      );

      test('should not be equal when only the result differs', () {
        expect(
          const CartReturnedNotice(1, 'o1', CartReturnResult.returned),
          isNot(const CartReturnedNotice(1, 'o1', CartReturnResult.cartBusy)),
        );
      });
    });

    group('CartPromoCodeSet', () {
      final promoCart = Cart(lines: [otherLine], promoCode: 'HIKA20');
      final oldPromoCart = Cart(lines: [otherLine], promoCode: 'FETEER15');

      blocTest<CartBloc, CartState>(
        'should emit a replaced notice when another code was in the cart',
        build: () {
          stubPromo(ApiSuccess(promoCart));
          return buildBloc();
        },
        seed: () => CartState(uid: uid, cart: oldPromoCart),
        act: (bloc) => bloc.add(const CartPromoCodeSet('HIKA20')),
        expect: () => [
          CartState(
            uid: uid,
            cart: promoCart,
            notice: const CartPromoReplacedNotice(1),
          ),
        ],
      );

      blocTest<CartBloc, CartState>(
        'should emit a new notice when a code is replaced twice',
        build: () {
          when(() => mockSetPromoCode(any())).thenAnswer((invocation) async {
            final params =
                invocation.positionalArguments.single
                    as ({String uid, Cart cart, String? code});
            return ApiSuccess(params.cart.withPromoCode(params.code));
          });
          return buildBloc();
        },
        seed: () => CartState(uid: uid, cart: oldPromoCart),
        act: (bloc) => bloc
          ..add(const CartPromoCodeSet('HIKA20'))
          ..add(const CartPromoCodeSet('FETEER15')),
        expect: () => [
          CartState(
            uid: uid,
            cart: promoCart,
            notice: const CartPromoReplacedNotice(1),
          ),
          CartState(
            uid: uid,
            cart: oldPromoCart,
            notice: const CartPromoReplacedNotice(2),
          ),
        ],
      );

      blocTest<CartBloc, CartState>(
        'should emit no notice when the same code is set again',
        build: () {
          stubPromo(ApiSuccess(promoCart));
          return buildBloc();
        },
        // An old notice in the state, so the same cart is still a new state.
        seed: () => CartState(
          uid: uid,
          cart: promoCart,
          notice: const CartPromoReplacedNotice(1),
        ),
        act: (bloc) => bloc.add(const CartPromoCodeSet('HIKA20')),
        expect: () => [CartState(uid: uid, cart: promoCart)],
      );

      blocTest<CartBloc, CartState>(
        'should emit no notice when the code is cleared',
        build: () {
          stubPromo(ApiSuccess(storedCart));
          return buildBloc();
        },
        seed: () => CartState(uid: uid, cart: oldPromoCart),
        act: (bloc) => bloc.add(const CartPromoCodeSet(null)),
        expect: () => [seeded],
      );

      blocTest<CartBloc, CartState>(
        'should keep the old code with a save failed notice when replacing it '
        'fails',
        build: () {
          stubPromo(const ApiFailure(CacheFailure()));
          return buildBloc();
        },
        seed: () => CartState(uid: uid, cart: oldPromoCart),
        act: (bloc) => bloc.add(const CartPromoCodeSet('HIKA20')),
        expect: () => [
          CartState(
            uid: uid,
            cart: oldPromoCart,
            notice: const CartSaveFailedNotice(1),
          ),
        ],
      );

      blocTest<CartBloc, CartState>(
        'should emit a replaced notice when the old code is in the stored cart '
        'read again after a failed load',
        build: () {
          stubLoad(ApiSuccess(oldPromoCart));
          stubPromo(ApiSuccess(promoCart));
          return buildBloc();
        },
        seed: () => loadFailed,
        act: (bloc) => bloc.add(const CartPromoCodeSet('HIKA20')),
        expect: () => [
          CartState(
            uid: uid,
            cart: promoCart,
            notice: const CartPromoReplacedNotice(1),
          ),
        ],
      );

      blocTest<CartBloc, CartState>(
        'should emit the saved cart with no notice when the change succeeds',
        build: () {
          stubPromo(ApiSuccess(promoCart));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc.add(const CartPromoCodeSet('HIKA20')),
        expect: () => [CartState(uid: uid, cart: promoCart)],
        verify: (_) => verify(
          () => mockSetPromoCode((uid: uid, cart: storedCart, code: 'HIKA20')),
        ).called(1),
      );

      blocTest<CartBloc, CartState>(
        'should keep the cart with a save failed notice when the save fails',
        build: () {
          stubPromo(const ApiFailure(CacheFailure()));
          return buildBloc();
        },
        seed: () => seeded,
        act: (bloc) => bloc.add(const CartPromoCodeSet('HIKA20')),
        expect: () => [
          CartState(
            uid: uid,
            cart: storedCart,
            notice: const CartSaveFailedNotice(1),
          ),
        ],
      );

      blocTest<CartBloc, CartState>(
        'should emit a save failed notice and not save when there is no account',
        build: buildBloc,
        act: (bloc) => bloc.add(const CartPromoCodeSet('HIKA20')),
        expect: () => const [CartState(notice: CartSaveFailedNotice(1))],
        verify: (_) => verifyNever(() => mockSetPromoCode(any())),
      );

      blocTest<CartBloc, CartState>(
        'should set the code on the stored cart read again when the last load '
        'failed',
        build: () {
          stubLoad(ApiSuccess(storedCart));
          stubPromo(ApiSuccess(promoCart));
          return buildBloc();
        },
        seed: () => loadFailed,
        act: (bloc) => bloc.add(const CartPromoCodeSet('HIKA20')),
        expect: () => [CartState(uid: uid, cart: promoCart)],
        verify: (_) => verify(
          () => mockSetPromoCode((uid: uid, cart: storedCart, code: 'HIKA20')),
        ).called(1),
      );

      blocTest<CartBloc, CartState>(
        'should emit a save failed notice and not save when the stored cart '
        'still cannot be read',
        build: () {
          stubLoad(const ApiFailure(CacheFailure()));
          return buildBloc();
        },
        seed: () => loadFailed,
        act: (bloc) => bloc.add(const CartPromoCodeSet('HIKA20')),
        expect: () => const [
          CartState(
            uid: uid,
            loadFailed: true,
            notice: CartSaveFailedNotice(1),
          ),
        ],
        verify: (_) => verifyNever(() => mockSetPromoCode(any())),
      );

      blocTest<CartBloc, CartState>(
        'should emit the new code with no notice when another code is replaced '
        'and announceReplaced is false',
        build: () {
          stubPromo(ApiSuccess(promoCart));
          return buildBloc();
        },
        seed: () => CartState(uid: uid, cart: oldPromoCart),
        act: (bloc) =>
            bloc.add(const CartPromoCodeSet('HIKA20', announceReplaced: false)),
        expect: () => [CartState(uid: uid, cart: promoCart)],
      );

      blocTest<CartBloc, CartState>(
        'should emit a save failed notice when the save fails and '
        'announceReplaced is false',
        build: () {
          stubPromo(const ApiFailure(CacheFailure()));
          return buildBloc();
        },
        seed: () => CartState(uid: uid, cart: oldPromoCart),
        act: (bloc) =>
            bloc.add(const CartPromoCodeSet('HIKA20', announceReplaced: false)),
        expect: () => [
          CartState(
            uid: uid,
            cart: oldPromoCart,
            notice: const CartSaveFailedNotice(1),
          ),
        ],
      );

      test('should not be equal when only announceReplaced differs', () {
        const announced = CartPromoCodeSet('HIKA20');
        const silent = CartPromoCodeSet('HIKA20', announceReplaced: false);

        expect(silent, isNot(announced));
      });
    });
  });
}
