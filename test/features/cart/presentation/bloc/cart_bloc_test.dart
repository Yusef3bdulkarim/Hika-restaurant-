import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/usecases/add_to_cart.dart';
import 'package:hika_app/features/cart/domain/usecases/change_line_qty.dart';
import 'package:hika_app/features/cart/domain/usecases/load_cart.dart';
import 'package:hika_app/features/cart/domain/usecases/set_promo_code.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockLoadCart extends Mock implements LoadCart {}

class _MockAddToCart extends Mock implements AddToCart {}

class _MockChangeLineQty extends Mock implements ChangeLineQty {}

class _MockSetPromoCode extends Mock implements SetPromoCode {}

void main() {
  late _MockLoadCart mockLoadCart;
  late _MockAddToCart mockAddToCart;
  late _MockChangeLineQty mockChangeLineQty;
  late _MockSetPromoCode mockSetPromoCode;

  const uid = 'u1';
  final line = ItemLine(itemId: 'i1', name: 'بيتزا', qty: 1, unitPrice: 100);
  final otherLine = ItemLine(itemId: 'i2', name: 'فطير', qty: 2, unitPrice: 80);
  final storedCart = Cart(lines: [otherLine]);
  final addedCart = Cart(lines: [otherLine, line]);
  final seeded = CartState(uid: uid, cart: storedCart);
  const loadFailed = CartState(uid: uid, loadFailed: true);

  setUpAll(() {
    registerFallbackValue((uid: '', cart: Cart.empty, line: line));
    registerFallbackValue((uid: '', cart: Cart.empty, key: '', qty: 0));
    registerFallbackValue((uid: '', cart: Cart.empty, code: null));
  });

  setUp(() {
    mockLoadCart = _MockLoadCart();
    mockAddToCart = _MockAddToCart();
    mockChangeLineQty = _MockChangeLineQty();
    mockSetPromoCode = _MockSetPromoCode();
  });

  CartBloc buildBloc() => CartBloc(
    mockLoadCart,
    mockAddToCart,
    mockChangeLineQty,
    mockSetPromoCode,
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
    });
  });
}
