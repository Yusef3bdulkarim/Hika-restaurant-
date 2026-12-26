import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_bill.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/domain/usecases/load_last_bill.dart';
import 'package:hika_app/features/cart/domain/usecases/preview_cart.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_page_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockPreviewCart extends Mock implements PreviewCart {}

class _MockLoadLastBill extends Mock implements LoadLastBill {}

/// A fake clock for the debounce. The bloc also waits on futures that run on
/// the real event loop (a cancelled stream), so each step lets both finish.
class _FakeClock {
  final _async = FakeAsync();

  T run<T>(T Function() body) => _async.run((_) => body());

  Future<void> settle() async {
    for (var i = 0; i < 5; i++) {
      _async.flushMicrotasks();
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<void> elapse(Duration duration) async {
    await settle();
    _async.elapse(duration);
    await settle();
  }
}

void main() {
  late _MockPreviewCart mockPreviewCart;
  late _MockLoadLastBill mockLoadLastBill;

  const uid = 'u1';
  const debounce = Duration(milliseconds: 400);

  ItemLine pizza(int qty, {int unitPrice = 100}) =>
      ItemLine(itemId: 'i1', name: 'بيتزا', qty: qty, unitPrice: unitPrice);
  final feteer = ItemLine(itemId: 'i2', name: 'فطير', qty: 1, unitPrice: 80);
  final cart1 = Cart(lines: [pizza(1), feteer]);
  final cart2 = Cart(lines: [pizza(2), feteer]);
  final cart3 = Cart(lines: [pizza(3), feteer]);
  final cart4 = Cart(lines: [pizza(4), feteer]);

  CartPreview preview(
    int total, [
    Map<String, LineStatus> lines = const {},
    FreeDelivery? freeDelivery,
  ]) => CartPreview(
    lines: lines,
    subtotal: total,
    code: null,
    codeRule: null,
    freeDelivery: freeDelivery,
    balance: null,
    points: null,
    earn: null,
    deliveryFee: null,
    delivery: null,
    savings: 0,
    total: total,
  );

  const soldOut = LineSoldOut(unitPrice: 80);
  const priceChanged = LinePriceChanged(unitPrice: 120, oldUnitPrice: 100);
  final bothStatuses = {pizza(1).key: priceChanged, feteer.key: soldOut};

  final preview1 = preview(180);
  final preview2 = preview(280);
  final fullBill1 = FullBill(preview: preview1);
  final fullBill2 = FullBill(preview: preview2);
  final localBill = LocalBill(
    subtotal: 100,
    unavailable: {feteer.key: soldOut},
  );

  ({String uid, Cart cart, bool useBalance, String? areaId}) request(
    Cart cart, {
    String account = uid,
    String? areaId,
  }) => (uid: account, cart: cart, useBalance: false, areaId: areaId);

  CartPageState pricingState(
    Cart cart, {
    CartBill? bill,
    Map<String, LineStatus> statuses = const {},
  }) => CartPageState(
    cart: cart,
    pricing: CartPricing.pricing,
    bill: bill,
    statuses: statuses,
  );

  CartPageState readyState(Cart cart, CartPreview preview) => CartPageState(
    cart: cart,
    pricing: CartPricing.ready,
    bill: FullBill(preview: preview),
    statuses: preview.lines,
  );

  CartPageState localState(Cart cart, CartPricing pricing) => CartPageState(
    cart: cart,
    pricing: pricing,
    bill: localBill,
    statuses: localBill.unavailable,
  );

  setUpAll(() => registerFallbackValue(request(Cart.empty)));

  setUp(() {
    mockPreviewCart = _MockPreviewCart();
    mockLoadLastBill = _MockLoadLastBill();
    when(() => mockLoadLastBill(any())).thenAnswer(
      (_) async => ApiSuccess(LocalBill(subtotal: 100, unavailable: const {})),
    );
  });

  CartPageAreaChanged areaChanged(String? areaId, {String account = uid}) =>
      CartPageAreaChanged(uid: account, areaId: areaId);

  /// The area of no account is known yet.
  CartPageBloc buildBlocWithoutArea() =>
      CartPageBloc(mockPreviewCart, mockLoadLastBill);

  /// The account has no area chosen.
  CartPageBloc buildBloc() => buildBlocWithoutArea()..add(areaChanged(null));

  CartPageOpened opened(
    Cart cart, {
    String? account = uid,
    bool online = true,
  }) => CartPageOpened(uid: account, cart: cart, online: online);

  CartPageCartChanged changed(Cart cart, {String? account = uid}) =>
      CartPageCartChanged(uid: account, cart: cart);

  void stubPreview(Cart cart, ApiResult<CartPreview> result) {
    when(() => mockPreviewCart(request(cart))).thenAnswer((_) async => result);
  }

  /// The server answers for [cart] only when the completer is completed.
  Completer<ApiResult<CartPreview>> stubSlowPreview(Cart cart) {
    final answer = Completer<ApiResult<CartPreview>>();
    when(() => mockPreviewCart(request(cart))).thenAnswer((_) => answer.future);
    return answer;
  }

  void stubLastBill(CartBill bill) {
    when(() => mockLoadLastBill(any()))
        .thenAnswer((_) async => ApiSuccess(bill));
  }

  /// Runs [body] with a bloc on a fake clock and the states it emits.
  Future<void> onFakeClock(
    Future<void> Function(
      _FakeClock clock,
      CartPageBloc bloc,
      List<CartPageState> states,
    )
    body, {
    CartPageBloc Function()? build,
  }) async {
    final clock = _FakeClock();
    final bloc = clock.run(build ?? buildBloc);
    final states = <CartPageState>[];
    final subscription = bloc.stream.listen(states.add);
    await body(clock, bloc, states);
    await subscription.cancel();
    unawaited(bloc.close());
    await clock.settle();
  }

  group('CartPageBloc', () {
    test('should start idle with an empty cart', () {
      // Arrange
      final bloc = buildBloc();
      addTearDown(bloc.close);

      // Assert
      expect(bloc.state, const CartPageState());
    });

    group('CartPageOpened', () {
      blocTest<CartPageBloc, CartPageState>(
        'should show the skeleton then the bill when there is no saved bill',
        setUp: () => stubPreview(cart1, ApiSuccess(preview1)),
        build: buildBloc,
        act: (bloc) => bloc.add(opened(cart1)),
        expect: () => [pricingState(cart1), readyState(cart1, preview1)],
      );

      blocTest<CartPageBloc, CartPageState>(
        'should show the saved bill while pricing when it is of the same cart',
        setUp: () {
          stubLastBill(fullBill1);
          stubPreview(cart1, ApiSuccess(preview2));
        },
        build: buildBloc,
        act: (bloc) => bloc.add(opened(cart1)),
        expect: () => [
          pricingState(cart1),
          pricingState(cart1, bill: fullBill1),
          readyState(cart1, preview2),
        ],
      );

      blocTest<CartPageBloc, CartPageState>(
        'should show only the lines that are out when the saved bill is local',
        setUp: () {
          stubLastBill(localBill);
          stubPreview(cart1, ApiSuccess(preview1));
        },
        build: buildBloc,
        act: (bloc) => bloc.add(opened(cart1)),
        expect: () => [
          pricingState(cart1),
          pricingState(cart1, statuses: {feteer.key: soldOut}),
          readyState(cart1, preview1),
        ],
      );

      test('should price at once when it is opened', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubPreview(cart1, ApiSuccess(preview1));

          // Act
          bloc.add(opened(cart1));
          await clock.settle();

          // Assert
          expect(states.last, readyState(cart1, preview1));
        });
      });

      blocTest<CartPageBloc, CartPageState>(
        'should keep its bill without a call when the same cart opens again',
        setUp: () => stubPreview(cart1, ApiSuccess(preview(180, bothStatuses))),
        build: buildBloc,
        act: (bloc) async {
          bloc.add(opened(cart1));
          await bloc.stream.firstWhere((s) => s.pricing == CartPricing.ready);
          bloc.add(opened(cart1));
        },
        skip: 2,
        expect: () => <CartPageState>[],
        verify: (bloc) {
          expect(bloc.state, readyState(cart1, preview(180, bothStatuses)));
          verify(() => mockPreviewCart(request(cart1))).called(1);
        },
      );

      blocTest<CartPageBloc, CartPageState>(
        'should price again when the same cart opens with another code',
        setUp: () {
          stubPreview(cart1, ApiSuccess(preview1));
          stubPreview(
            Cart(lines: cart1.lines, promoCode: 'HIKA10'),
            ApiSuccess(preview2),
          );
        },
        build: buildBloc,
        act: (bloc) async {
          bloc.add(opened(cart1));
          await bloc.stream.firstWhere((s) => s.pricing == CartPricing.ready);
          bloc.add(opened(Cart(lines: cart1.lines, promoCode: 'HIKA10')));
        },
        skip: 2,
        expect: () => [
          pricingState(Cart(lines: cart1.lines, promoCode: 'HIKA10')),
          readyState(Cart(lines: cart1.lines, promoCode: 'HIKA10'), preview2),
        ],
        verify: (_) => verify(() => mockPreviewCart(any())).called(2),
      );

      blocTest<CartPageBloc, CartPageState>(
        'should price again when the same cart opens after the server failed',
        setUp: () {
          stubLastBill(localBill);
          final answers = [
            const ApiFailure<CartPreview>(ServerFailure()),
            ApiSuccess(preview1),
          ];
          when(() => mockPreviewCart(request(cart1)))
              .thenAnswer((_) async => answers.removeAt(0));
        },
        build: buildBloc,
        act: (bloc) async {
          bloc.add(opened(cart1));
          await bloc.stream.firstWhere((s) => s.pricing == CartPricing.failed);
          bloc.add(opened(cart1));
        },
        skip: 3,
        expect: () => [
          pricingState(cart1, statuses: localBill.unavailable),
          readyState(cart1, preview1),
        ],
        verify: (_) => verify(() => mockPreviewCart(request(cart1))).called(2),
      );

      blocTest<CartPageBloc, CartPageState>(
        'should price once when the same cart opens online after offline',
        setUp: () {
          stubLastBill(localBill);
          stubPreview(cart1, ApiSuccess(preview1));
        },
        build: buildBloc,
        act: (bloc) async {
          bloc.add(opened(cart1, online: false));
          await bloc.stream.firstWhere((s) => s.pricing == CartPricing.offline);
          bloc.add(opened(cart1));
        },
        skip: 2,
        expect: () => [
          pricingState(cart1, statuses: localBill.unavailable),
          readyState(cart1, preview1),
        ],
        verify: (_) => verify(() => mockPreviewCart(request(cart1))).called(1),
      );

      blocTest<CartPageBloc, CartPageState>(
        'should drop the bill when another account opens an equal cart',
        setUp: () {
          stubPreview(cart1, ApiSuccess(preview(180, bothStatuses)));
          when(() => mockPreviewCart(request(cart1, account: 'u2')))
              .thenAnswer((_) async => ApiSuccess(preview2));
        },
        build: buildBloc,
        act: (bloc) async {
          bloc.add(opened(cart1));
          await bloc.stream.firstWhere((s) => s.pricing == CartPricing.ready);
          bloc
            ..add(areaChanged(null, account: 'u2'))
            ..add(opened(cart1, account: 'u2'));
        },
        skip: 2,
        expect: () => [pricingState(cart1), readyState(cart1, preview2)],
      );

      blocTest<CartPageBloc, CartPageState>(
        'should drop a price change when the line already has the new price',
        setUp: () {
          stubPreview(cart1, ApiSuccess(preview(200, bothStatuses)));
          stubLastBill(localBill);
          stubSlowPreview(Cart(lines: [pizza(1, unitPrice: 120), feteer]));
        },
        build: buildBloc,
        act: (bloc) async {
          bloc.add(opened(cart1));
          await bloc.stream.firstWhere((s) => s.pricing == CartPricing.ready);
          bloc.add(opened(Cart(lines: [pizza(1, unitPrice: 120), feteer])));
        },
        skip: 3,
        expect: () => [
          pricingState(
            Cart(lines: [pizza(1, unitPrice: 120), feteer]),
            statuses: {feteer.key: soldOut},
          ),
        ],
      );

      blocTest<CartPageBloc, CartPageState>(
        'should be idle without a call when the cart is empty',
        build: buildBloc,
        act: (bloc) => bloc.add(opened(Cart.empty)),
        expect: () => [const CartPageState()],
        verify: (_) {
          verifyNever(() => mockPreviewCart(any()));
          verifyNever(() => mockLoadLastBill(any()));
        },
      );

      blocTest<CartPageBloc, CartPageState>(
        'should be idle without a call when there is no account',
        build: buildBloc,
        act: (bloc) => bloc.add(opened(cart1, account: null)),
        expect: () => [CartPageState(cart: cart1)],
        verify: (_) {
          verifyNever(() => mockPreviewCart(any()));
          verifyNever(() => mockLoadLastBill(any()));
        },
      );

      blocTest<CartPageBloc, CartPageState>(
        'should show the last bill without a call when it is known offline',
        setUp: () => stubLastBill(localBill),
        build: buildBloc,
        act: (bloc) => bloc.add(opened(cart1, online: false)),
        expect: () => [
          pricingState(cart1),
          localState(cart1, CartPricing.offline),
        ],
        verify: (_) {
          verify(() => mockLoadLastBill(request(cart1))).called(1);
          verifyNever(() => mockPreviewCart(any()));
        },
      );

      blocTest<CartPageBloc, CartPageState>(
        'should be offline with the last bill when the call has no network',
        setUp: () {
          stubLastBill(localBill);
          stubPreview(cart1, const ApiFailure(NetworkFailure()));
        },
        build: buildBloc,
        act: (bloc) => bloc.add(opened(cart1)),
        skip: 2,
        expect: () => [localState(cart1, CartPricing.offline)],
      );

      blocTest<CartPageBloc, CartPageState>(
        'should be failed with the last bill when the server fails',
        setUp: () {
          stubLastBill(localBill);
          stubPreview(cart1, const ApiFailure(ServerFailure()));
        },
        build: buildBloc,
        act: (bloc) => bloc.add(opened(cart1)),
        skip: 2,
        expect: () => [localState(cart1, CartPricing.failed)],
      );

      blocTest<CartPageBloc, CartPageState>(
        'should keep the bill it shows when the server fails and another '
        'cart was stored since',
        setUp: () {
          final stored = [fullBill1, localBill];
          when(() => mockLoadLastBill(any()))
              .thenAnswer((_) async => ApiSuccess(stored.removeAt(0)));
          stubPreview(cart1, const ApiFailure(ServerFailure()));
        },
        build: buildBloc,
        act: (bloc) => bloc.add(opened(cart1)),
        skip: 2,
        expect: () => [
          CartPageState(
            cart: cart1,
            pricing: CartPricing.failed,
            bill: fullBill1,
          ),
        ],
      );
    });

    group('CartPageOpened while the cart is being priced', () {
      test(
        'should keep the running call and show its answer when nothing is new',
        () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            final answer = stubSlowPreview(cart2);
            bloc.add(changed(cart2));
            await clock.elapse(debounce);

            // Act
            bloc.add(opened(cart2));
            await clock.settle();
            answer.complete(ApiSuccess(preview2));
            await clock.settle();

            // Assert
            expect(states, [pricingState(cart2), readyState(cart2, preview2)]);
            verify(() => mockPreviewCart(any())).called(1);
          });
        },
      );

      test('should wait for the debounce when the cart just changed', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubPreview(cart2, ApiSuccess(preview2));

          // Act
          bloc
            ..add(changed(cart2))
            ..add(opened(cart2));
          await clock.elapse(debounce - const Duration(milliseconds: 1));
          verifyNever(() => mockPreviewCart(any()));
          await clock.elapse(const Duration(milliseconds: 1));

          // Assert
          expect(states, [pricingState(cart2), readyState(cart2, preview2)]);
          verify(() => mockPreviewCart(any())).called(1);
        });
      });

      test(
        'should price the other cart when the cart is not the same',
        () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            stubSlowPreview(cart1);
            stubPreview(cart2, ApiSuccess(preview2));
            bloc.add(opened(cart1));
            await clock.settle();

            // Act
            bloc.add(opened(cart2));
            await clock.settle();

            // Assert
            expect(bloc.state, readyState(cart2, preview2));
          });
        },
      );

      test(
        'should be offline when the connection is known to be gone',
        () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            stubLastBill(localBill);
            stubSlowPreview(cart1);
            bloc.add(changed(cart1));
            await clock.elapse(debounce);

            // Act
            bloc.add(opened(cart1, online: false));
            await clock.settle();

            // Assert
            expect(bloc.state, localState(cart1, CartPricing.offline));
          });
        },
      );
    });

    group('CartPageAccountChanged', () {
      const toU2 = CartPageAccountChanged(uid: 'u2');

      void stubPreviewOfU2() {
        when(() => mockPreviewCart(request(cart1, account: 'u2')))
            .thenAnswer((_) async => ApiSuccess(preview2));
      }

      test(
        'should be empty and idle with no call when a bill is ready',
        () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            stubPreview(cart1, ApiSuccess(preview(200, bothStatuses)));
            bloc.add(opened(cart1));
            await clock.settle();
            states.clear();
            clearInteractions(mockPreviewCart);

            // Act
            bloc.add(toU2);
            await clock.elapse(debounce);

            // Assert
            expect(states, [const CartPageState()]);
            verifyNever(() => mockPreviewCart(any()));
          });
        },
      );

      test(
        'should not show the answer for the last account when it comes after',
        () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            final answer = stubSlowPreview(cart1);
            bloc.add(opened(cart1));
            await clock.settle();

            // Act
            bloc.add(toU2);
            await clock.settle();
            answer.complete(ApiSuccess(preview1));
            await clock.settle();

            // Assert
            expect(bloc.state, const CartPageState());
          });
        },
      );

      for (final accountFirst in [true, false]) {
        test('should price the new account once when the page opens '
            '${accountFirst ? 'after' : 'before'} it', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            stubPreview(cart1, ApiSuccess(preview(200, bothStatuses)));
            stubPreviewOfU2();
            bloc
              ..add(opened(cart1))
              ..add(areaChanged(null, account: 'u2'));
            await clock.settle();
            states.clear();
            clearInteractions(mockPreviewCart);

            // Act
            final open = opened(cart1, account: 'u2');
            (accountFirst ? [toU2, open] : [open, toU2]).forEach(bloc.add);
            await clock.settle();

            // Assert
            expect(states, [
              if (accountFirst) const CartPageState(),
              pricingState(cart1),
              readyState(cart1, preview2),
            ]);
            verify(() => mockPreviewCart(any())).called(1);
          });
        });
      }

      test(
        'should price nothing when the connection comes back after it',
        () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            bloc.add(opened(cart1, online: false));
            await clock.settle();
            bloc.add(toU2);
            await clock.settle();

            // Act
            bloc.add(const CartPageOnlineChanged(online: true));
            await clock.elapse(debounce);

            // Assert
            expect(bloc.state, const CartPageState());
            verifyNever(() => mockPreviewCart(any()));
          });
        },
      );

      test('should price the cart when the new account changes it', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubPreviewOfU2();
          bloc
            ..add(toU2)
            ..add(areaChanged(null, account: 'u2'));
          await clock.settle();

          // Act
          bloc.add(changed(cart1, account: 'u2'));
          await clock.elapse(debounce);

          // Assert
          expect(bloc.state, readyState(cart1, preview2));
        });
      });
    });

    group('CartPageCartChanged', () {
      group('with the prices of the bill', () {
        final newPrices = Cart(lines: [pizza(1, unitPrice: 120), feteer]);
        final pricedPreview = preview(200, bothStatuses);

        /// [cart1] is priced, with a new price for the pizza.
        Future<void> openPriced(_FakeClock clock, CartPageBloc bloc) async {
          stubPreview(cart1, ApiSuccess(pricedPreview));
          bloc.add(opened(cart1));
          await clock.settle();
          expect(bloc.state, readyState(cart1, pricedPreview));
        }

        test('should keep the bill without a call and drop the price alert '
            'when only the prices changed to the ones in it', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            await openPriced(clock, bloc);
            states.clear();

            // Act
            bloc.add(changed(newPrices));
            await clock.elapse(debounce);

            // Assert
            expect(states, [
              CartPageState(
                cart: newPrices,
                pricing: CartPricing.ready,
                bill: FullBill(preview: pricedPreview),
                statuses: {feteer.key: soldOut},
              ),
            ]);
            verify(() => mockPreviewCart(any())).called(1);
          });
        });

        test('should not price again when the cart with the accepted prices '
            'opens', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            await openPriced(clock, bloc);
            bloc.add(changed(newPrices));
            await clock.elapse(debounce);
            states.clear();

            // Act
            bloc.add(opened(newPrices));
            await clock.settle();

            // Assert
            expect(states, isEmpty);
            expect(bloc.state.statuses, {feteer.key: soldOut});
            verify(() => mockPreviewCart(any())).called(1);
          });
        });

        test('should open the checkout at once when it is tapped on the kept '
            'bill', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            await openPriced(clock, bloc);
            bloc.add(changed(newPrices));
            await clock.elapse(debounce);

            // Act
            bloc.add(const CartCheckoutTapped());
            await clock.settle();

            // Assert
            expect(bloc.state.outcome, (result: CheckoutResult.open, seq: 1));
            verify(() => mockPreviewCart(any())).called(1);
          });
        });

        test('should price once more when a price changed to one that is not '
            'in the bill', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            await openPriced(clock, bloc);
            final other = Cart(lines: [pizza(1, unitPrice: 130), feteer]);
            stubPreview(other, ApiSuccess(preview1));

            // Act
            bloc.add(changed(other));
            await clock.elapse(debounce);

            // Assert
            expect(bloc.state, readyState(other, preview1));
            verify(() => mockPreviewCart(request(other))).called(1);
          });
        });

        test('should price once more when the quantity changed with the '
            'price', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            await openPriced(clock, bloc);
            final other = Cart(lines: [pizza(2, unitPrice: 120), feteer]);
            stubPreview(other, ApiSuccess(preview2));

            // Act
            bloc.add(changed(other));
            await clock.elapse(debounce);

            // Assert
            expect(bloc.state, readyState(other, preview2));
            verify(() => mockPreviewCart(request(other))).called(1);
          });
        });

        test('should price once more when the code changed with the '
            'prices', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            await openPriced(clock, bloc);
            final other = Cart(lines: newPrices.lines, promoCode: 'HIKA10');
            stubPreview(other, ApiSuccess(preview1));

            // Act
            bloc.add(changed(other));
            await clock.settle();

            // Assert
            expect(bloc.state, readyState(other, preview1));
            verify(() => mockPreviewCart(request(other))).called(1);
          });
        });

        test('should price once more when another account has the same '
            'cart', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            await openPriced(clock, bloc);
            when(() => mockPreviewCart(request(newPrices, account: 'u2')))
                .thenAnswer((_) async => ApiSuccess(preview1));

            // Act
            bloc
              ..add(areaChanged(null, account: 'u2'))
              ..add(changed(newPrices, account: 'u2'));
            await clock.elapse(debounce);

            // Assert
            expect(bloc.state, readyState(newPrices, preview1));
            verify(() => mockPreviewCart(request(newPrices, account: 'u2')))
                .called(1);
          });
        });

        test('should price once more when the last pricing failed', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            stubLastBill(localBill);
            stubPreview(cart1, const ApiFailure(ServerFailure()));
            bloc.add(opened(cart1));
            await clock.settle();
            expect(bloc.state.pricing, CartPricing.failed);
            stubPreview(newPrices, ApiSuccess(preview1));

            // Act
            bloc.add(changed(newPrices));
            await clock.elapse(debounce);

            // Assert
            expect(bloc.state, readyState(newPrices, preview1));
            verify(() => mockPreviewCart(request(newPrices))).called(1);
          });
        });
      });

      test('should show the skeleton at once when the cart changes', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubPreview(cart1, ApiSuccess(preview1));
          bloc.add(opened(cart1));
          await clock.settle();

          // Act
          bloc.add(changed(cart2));
          await clock.settle();

          // Assert
          expect(states.last, pricingState(cart2));
        });
      });

      test('should call once after 400 ms when the cart changes', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubPreview(cart2, ApiSuccess(preview2));
          bloc.add(changed(cart2));

          // Act
          await clock.elapse(debounce - const Duration(milliseconds: 1));
          verifyNever(() => mockPreviewCart(any()));
          await clock.elapse(const Duration(milliseconds: 1));

          // Assert
          verify(() => mockPreviewCart(request(cart2))).called(1);
          expect(states.last, readyState(cart2, preview2));
        });
      });

      test(
        'should price only the last cart when it changes 3 times fast',
        () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            stubPreview(cart4, ApiSuccess(preview2));

            // Act
            for (final cart in [cart2, cart3, cart4]) {
              bloc.add(changed(cart));
              await clock.elapse(const Duration(milliseconds: 100));
            }
            await clock.elapse(debounce);

            // Assert
            verify(() => mockPreviewCart(request(cart4))).called(1);
            verifyNoMoreInteractions(mockPreviewCart);
            expect(states.last, readyState(cart4, preview2));
          });
        },
      );

      test(
        'should ignore an older answer when it comes during the debounce',
        () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            final older = stubSlowPreview(cart1);
            bloc.add(opened(cart1));
            await clock.settle();
            bloc.add(changed(cart2));
            await clock.settle();

            // Act
            older.complete(ApiSuccess(preview1));
            await clock.settle();

            // Assert
            expect(bloc.state, pricingState(cart2));
          });
        },
      );

      test(
        'should ignore an older answer when it comes after the new one',
        () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            final older = stubSlowPreview(cart1);
            stubPreview(cart2, ApiSuccess(preview2));
            bloc.add(opened(cart1));
            await clock.settle();
            bloc.add(changed(cart2));
            await clock.elapse(debounce);

            // Act
            older.complete(ApiSuccess(preview1));
            await clock.settle();

            // Assert
            expect(bloc.state, readyState(cart2, preview2));
          });
        },
      );

      test('should ignore an older failure when a new pricing runs', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          final older = stubSlowPreview(cart1);
          bloc.add(opened(cart1));
          await clock.settle();
          bloc.add(changed(cart2));
          await clock.settle();
          clearInteractions(mockLoadLastBill);

          // Act
          older.complete(const ApiFailure(ServerFailure()));
          await clock.settle();

          // Assert
          expect(bloc.state, pricingState(cart2));
          verifyNever(() => mockLoadLastBill(any()));
        });
      });

      test(
        'should keep the statuses when a changed cart is being priced',
        () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            stubPreview(cart1, ApiSuccess(preview(200, bothStatuses)));
            bloc.add(opened(cart1));
            await clock.settle();

            // Act
            bloc.add(changed(cart2));
            await clock.settle();

            // Assert
            expect(bloc.state, pricingState(cart2, statuses: bothStatuses));
          });
        },
      );

      test(
        'should drop the status of a line when the line is removed',
        () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            stubPreview(cart1, ApiSuccess(preview(200, bothStatuses)));
            bloc.add(opened(cart1));
            await clock.settle();

            // Act
            bloc.add(changed(Cart(lines: [pizza(1)])));
            await clock.settle();

            // Assert
            expect(bloc.state.statuses, {pizza(1).key: priceChanged});
          });
        },
      );

      test(
        'should show the last bill with no wait when it is offline',
        () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            stubLastBill(localBill);
            bloc.add(opened(cart1, online: false));
            await clock.settle();

            // Act
            bloc.add(changed(cart2));
            await clock.settle();

            // Assert
            expect(bloc.state, localState(cart2, CartPricing.offline));
          });
        },
      );

      test(
        'should be idle with no call when the last line is removed',
        () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            bloc.add(changed(cart1));
            await clock.settle();

            // Act
            bloc.add(changed(Cart.empty));
            await clock.elapse(debounce);

            // Assert
            expect(bloc.state, const CartPageState());
            verifyNever(() => mockPreviewCart(any()));
          });
        },
      );

      test('should be idle when the account is gone', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubPreview(cart1, ApiSuccess(preview1));
          bloc.add(opened(cart1));
          await clock.settle();

          // Act
          bloc.add(changed(Cart.empty, account: null));
          await clock.elapse(debounce);

          // Assert
          expect(bloc.state, const CartPageState());
        });
      });
    });

    group('CartPageAreaChanged', () {
      CartPageBloc withA1() => buildBlocWithoutArea()..add(areaChanged('a1'));

      void stubAreaPreview(
        Cart cart,
        String? areaId,
        CartPreview preview, {
        String account = uid,
      }) {
        when(
          () =>
              mockPreviewCart(request(cart, account: account, areaId: areaId)),
        ).thenAnswer((_) async => ApiSuccess(preview));
      }

      void verifyOneCall(Cart cart, String? areaId, {String account = uid}) {
        verify(
          () =>
              mockPreviewCart(request(cart, account: account, areaId: areaId)),
        ).called(1);
        verifyNoMoreInteractions(mockPreviewCart);
      }

      /// [cart1] is priced in the area a1.
      Future<void> openPriced(_FakeClock clock, CartPageBloc bloc) async {
        stubAreaPreview(cart1, 'a1', preview1);
        bloc.add(opened(cart1));
        await clock.settle();
        expect(bloc.state, readyState(cart1, preview1));
        clearInteractions(mockPreviewCart);
      }

      test('should price nothing when the cart was not opened yet', () async {
        await onFakeClock((clock, bloc, states) async {
          // Act
          bloc.add(areaChanged('a1'));
          await clock.elapse(debounce);

          // Assert
          expect(states, isEmpty);
          verifyNever(() => mockPreviewCart(any()));
        }, build: buildBlocWithoutArea);
      });

      test('should price nothing when the new account did not open its cart '
          'yet', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          bloc.add(const CartPageAccountChanged(uid: uid));
          await clock.settle();
          states.clear();

          // Act
          bloc.add(areaChanged('a1'));
          await clock.elapse(debounce);

          // Assert
          expect(states, isEmpty);
          verifyNever(() => mockPreviewCart(any()));
        }, build: buildBlocWithoutArea);
      });

      test('should price nothing when the cart is empty', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          bloc.add(opened(Cart.empty));
          await clock.settle();

          // Act
          bloc.add(areaChanged('a1'));
          await clock.elapse(debounce);

          // Assert
          expect(bloc.state, const CartPageState());
          verifyNever(() => mockPreviewCart(any()));
        }, build: buildBlocWithoutArea);
      });

      test('should be priced with when the cart opens after it', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubAreaPreview(cart1, 'a1', preview1);

          // Act
          bloc.add(opened(cart1));
          await clock.settle();

          // Assert
          expect(states, [pricingState(cart1), readyState(cart1, preview1)]);
          verifyOneCall(cart1, 'a1');
        }, build: withA1);
      });

      for (final (name, event) in [
        ('opened', opened(cart1)),
        ('changed', changed(cart1)),
      ]) {
        test('should be awaited with no call when the cart is '
            '$name', () async {
          await onFakeClock((clock, bloc, states) async {
            // Act
            bloc.add(event);
            await clock.elapse(debounce);

            // Assert
            expect(states, [pricingState(cart1)]);
            verifyNever(() => mockPreviewCart(any()));
            verifyNever(() => mockLoadLastBill(any()));
          }, build: buildBlocWithoutArea);
        });

        for (final areaId in ['a1', null]) {
          test('should price once at once when it is $areaId and the cart was '
              '$name before it', () async {
            await onFakeClock((clock, bloc, states) async {
              // Arrange
              stubAreaPreview(cart1, areaId, preview1);
              bloc.add(event);
              await clock.settle();

              // Act
              bloc.add(areaChanged(areaId));
              await clock.settle();

              // Assert
              expect(states, [
                pricingState(cart1),
                readyState(cart1, preview1),
              ]);
              verifyOneCall(cart1, areaId);
            }, build: buildBlocWithoutArea);
          });
        }
      }

      test('should price once when the waiting cart is opened again before '
          'it', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubAreaPreview(cart1, 'a1', preview1);
          bloc
            ..add(changed(cart1))
            ..add(opened(cart1));
          await clock.settle();

          // Act
          bloc.add(areaChanged('a1'));
          await clock.elapse(debounce);

          // Assert
          expect(states, [pricingState(cart1), readyState(cart1, preview1)]);
          verifyOneCall(cart1, 'a1');
        }, build: buildBlocWithoutArea);
      });

      test('should show the saved bill of the area while pricing when the '
          'cart waited for it', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          when(() => mockLoadLastBill(request(cart1, areaId: 'a1')))
              .thenAnswer((_) async => ApiSuccess(fullBill1));
          stubAreaPreview(cart1, 'a1', preview2);
          bloc.add(opened(cart1));
          await clock.settle();

          // Act
          bloc.add(areaChanged('a1'));
          await clock.settle();

          // Assert
          expect(states, [
            pricingState(cart1),
            pricingState(cart1, bill: fullBill1),
            readyState(cart1, preview2),
          ]);
        }, build: buildBlocWithoutArea);
      });

      for (final (name, areaId) in [
        ('another area is chosen', 'a2'),
        ('the same area has new data', 'a1'),
        ('there is no area any more', null),
      ]) {
        test('should show the skeleton then price once with no wait when '
            '$name', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            await openPriced(clock, bloc);
            // The saved bill has the old fee.
            stubLastBill(fullBill1);
            stubAreaPreview(cart1, areaId, preview2);
            states.clear();

            // Act
            bloc.add(areaChanged(areaId));
            await clock.settle();

            // Assert
            expect(states, [pricingState(cart1), readyState(cart1, preview2)]);
            verifyOneCall(cart1, areaId);
          }, build: withA1);
        });
      }

      test('should ignore the answer of the last area when it comes '
          'after', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          final older = Completer<ApiResult<CartPreview>>();
          when(() => mockPreviewCart(request(cart1, areaId: 'a1')))
              .thenAnswer((_) => older.future);
          stubAreaPreview(cart1, 'a2', preview2);
          bloc.add(opened(cart1));
          await clock.settle();
          bloc.add(areaChanged('a2'));
          await clock.settle();

          // Act
          older.complete(ApiSuccess(preview1));
          await clock.settle();

          // Assert
          expect(bloc.state, readyState(cart1, preview2));
        }, build: withA1);
      });

      test('should price once with both when a cart change still '
          'waits', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openPriced(clock, bloc);
          stubAreaPreview(cart2, 'a2', preview2);
          bloc.add(changed(cart2));
          await clock.settle();

          // Act
          bloc.add(areaChanged('a2'));
          await clock.elapse(debounce);

          // Assert
          expect(bloc.state, readyState(cart2, preview2));
          verifyOneCall(cart2, 'a2');
        }, build: withA1);
      });

      test('should be used for the next cart change when it was the last '
          'one', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openPriced(clock, bloc);
          stubAreaPreview(cart1, 'a2', preview1);
          stubAreaPreview(cart2, 'a2', preview2);
          bloc.add(areaChanged('a2'));
          await clock.settle();
          clearInteractions(mockPreviewCart);

          // Act
          bloc.add(changed(cart2));
          await clock.elapse(debounce);

          // Assert
          verifyOneCall(cart2, 'a2');
        }, build: withA1);
      });

      test('should keep the switch position when it changes', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          when(() => mockPreviewCart(any()))
              .thenAnswer((_) async => ApiSuccess(preview1));
          bloc
            ..add(opened(cart1))
            ..add(const CartBalanceToggled(true));
          await clock.settle();
          clearInteractions(mockPreviewCart);

          // Act
          bloc.add(areaChanged('a2'));
          await clock.settle();

          // Assert
          expect(bloc.state.useBalance, isTrue);
          verify(
            () => mockPreviewCart((
              uid: uid,
              cart: cart1,
              useBalance: true,
              areaId: 'a2',
            )),
          ).called(1);
        }, build: withA1);
      });

      group('of another account', () {
        test('should not be used when the cart waits for its own', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            bloc.add(opened(cart1));
            await clock.settle();

            // Act
            bloc.add(areaChanged('a2', account: 'u2'));
            await clock.elapse(debounce);

            // Assert
            expect(states, [pricingState(cart1)]);
            verifyNever(() => mockPreviewCart(any()));
          }, build: buildBlocWithoutArea);
        });

        test('should not be used when the cart of this one is priced '
            'again', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            bloc
              ..add(opened(cart1))
              ..add(areaChanged('a2', account: 'u2'));
            await clock.settle();

            // Act
            bloc.add(const CartPageRetried());
            await clock.settle();

            // Assert
            expect(states, [pricingState(cart1)]);
            verifyNever(() => mockPreviewCart(any()));
          }, build: buildBlocWithoutArea);
        });

        test('should not end the pricing that runs when it comes', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            final answer = Completer<ApiResult<CartPreview>>();
            when(() => mockPreviewCart(request(cart1, areaId: 'a1')))
                .thenAnswer((_) => answer.future);
            bloc.add(opened(cart1));
            await clock.settle();

            // Act
            bloc.add(areaChanged('a2', account: 'u2'));
            await clock.settle();
            answer.complete(ApiSuccess(preview1));
            await clock.settle();

            // Assert
            expect(states, [pricingState(cart1), readyState(cart1, preview1)]);
            verifyOneCall(cart1, 'a1');
          }, build: withA1);
        });

        for (final (name, events) in <(String, List<CartPageEvent>)>[
          ('opens the page', [opened(cart1, account: 'u2')]),
          (
            'comes then opens the page',
            [
              const CartPageAccountChanged(uid: 'u2'),
              opened(cart1, account: 'u2'),
            ],
          ),
        ]) {
          test('should be used when that account $name after it', () async {
            await onFakeClock((clock, bloc, states) async {
              // Arrange
              await openPriced(clock, bloc);
              stubAreaPreview(cart1, 'a2', preview2, account: 'u2');
              bloc.add(areaChanged('a2', account: 'u2'));
              await clock.settle();

              // Act
              events.forEach(bloc.add);
              await clock.settle();

              // Assert
              expect(bloc.state, readyState(cart1, preview2));
              verifyOneCall(cart1, 'a2', account: 'u2');
            }, build: withA1);
          });
        }
      });

      group('after an account change', () {
        test('should be awaited when the new account opens the '
            'page', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            await openPriced(clock, bloc);

            // Act
            bloc.add(opened(cart1, account: 'u2'));
            await clock.settle();

            // Assert
            expect(bloc.state, pricingState(cart1));
            verifyNever(() => mockPreviewCart(any()));
          }, build: withA1);
        });

        test('should end the wait when the new account opened the page '
            'first', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            await openPriced(clock, bloc);
            stubAreaPreview(cart1, 'a2', preview2, account: 'u2');
            bloc
              ..add(opened(cart1, account: 'u2'))
              ..add(const CartPageAccountChanged(uid: 'u2'));
            await clock.settle();

            // Act
            bloc.add(areaChanged('a2', account: 'u2'));
            await clock.settle();

            // Assert
            expect(bloc.state, readyState(cart1, preview2));
            verifyOneCall(cart1, 'a2', account: 'u2');
          }, build: withA1);
        });

        test('should be awaited again when the first account comes '
            'back', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            await openPriced(clock, bloc);
            bloc.add(const CartPageAccountChanged(uid: 'u2'));
            await clock.settle();

            // Act
            bloc.add(opened(cart1));
            await clock.settle();

            // Assert
            expect(bloc.state, pricingState(cart1));
            verifyNever(() => mockPreviewCart(any()));
          }, build: withA1);
        });
      });

      group('with no network', () {
        for (final (name, saved, shown) in [
          ('the last bill of the area', fullBill2, fullBill2),
          ('the items total', null, localBill),
        ]) {
          test('should show $name with no call when it is the last one '
              'known', () async {
            await onFakeClock((clock, bloc, states) async {
              // Arrange
              stubLastBill(localBill);
              if (saved != null) {
                when(() => mockLoadLastBill(request(cart1, areaId: 'a2')))
                    .thenAnswer((_) async => ApiSuccess(saved));
              }
              bloc.add(opened(cart1, online: false));
              await clock.settle();

              // Act
              bloc.add(areaChanged('a2'));
              await clock.settle();

              // Assert
              expect(bloc.state.pricing, CartPricing.offline);
              expect(bloc.state.bill, shown);
              verifyNever(() => mockPreviewCart(any()));
            }, build: withA1);
          });
        }

        for (final (name, event) in <(String, CartPageEvent)>[
          ('the connection goes', const CartPageOnlineChanged(online: false)),
          ('the pricing is retried', const CartPageRetried()),
        ]) {
          test('should still be awaited when $name before it', () async {
            await onFakeClock((clock, bloc, states) async {
              // Arrange
              bloc.add(opened(cart1));
              await clock.settle();

              // Act
              bloc.add(event);
              await clock.settle();

              // Assert
              expect(states, [pricingState(cart1)]);
              verifyNever(() => mockPreviewCart(any()));
            }, build: buildBlocWithoutArea);
          });
        }

        test('should be offline when the connection went during the '
            'wait', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            stubLastBill(localBill);
            bloc
              ..add(opened(cart1))
              ..add(const CartPageOnlineChanged(online: false));
            await clock.settle();

            // Act
            bloc.add(areaChanged('a1'));
            await clock.settle();

            // Assert
            expect(bloc.state, localState(cart1, CartPricing.offline));
            verifyNever(() => mockPreviewCart(any()));
          }, build: buildBlocWithoutArea);
        });
      });

      for (final (name, build) in [
        ('being priced', withA1),
        ('waiting for its area', buildBlocWithoutArea),
      ]) {
        test('should drop a pending checkout tap when the cart was '
            '$name', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            when(() => mockPreviewCart(request(cart1, areaId: 'a1')))
                .thenAnswer((_) => Completer<ApiResult<CartPreview>>().future);
            stubAreaPreview(cart1, 'a2', preview2);
            bloc.add(opened(cart1));
            await clock.settle();
            bloc.add(const CartCheckoutTapped());
            await clock.settle();
            expect(bloc.state.checkoutPending, isTrue);

            // Act
            bloc.add(areaChanged('a2'));
            await clock.settle();

            // Assert
            expect(bloc.state, readyState(cart1, preview2));
          }, build: build);
        });
      }
    });

    group('CartPageOnlineChanged', () {
      test('should price again when it is back online', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubPreview(cart1, ApiSuccess(preview1));
          bloc.add(opened(cart1, online: false));
          await clock.settle();

          // Act
          bloc.add(const CartPageOnlineChanged(online: true));
          await clock.settle();

          // Assert
          expect(bloc.state, readyState(cart1, preview1));
        });
      });

      test(
        'should price the cart when it was changed with no network',
        () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            stubPreview(cart2, const ApiFailure(NetworkFailure()));
            bloc.add(changed(cart2));
            await clock.elapse(debounce);
            stubPreview(cart2, ApiSuccess(preview2));

            // Act
            bloc.add(const CartPageOnlineChanged(online: true));
            await clock.settle();

            // Assert
            expect(bloc.state, readyState(cart2, preview2));
          });
        },
      );

      blocTest<CartPageBloc, CartPageState>(
        'should do nothing when the page was never opened',
        build: buildBloc,
        act: (bloc) => bloc.add(const CartPageOnlineChanged(online: true)),
        expect: () => <CartPageState>[],
        verify: (_) => verifyNever(() => mockPreviewCart(any())),
      );

      test('should keep the bill with no new call when it is ready', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubPreview(cart1, ApiSuccess(preview1));
          bloc.add(opened(cart1));
          await clock.settle();

          // Act
          bloc
            ..add(const CartPageOnlineChanged(online: false))
            ..add(const CartPageOnlineChanged(online: true));
          await clock.settle();

          // Assert
          expect(states.last, readyState(cart1, preview1));
          verify(() => mockPreviewCart(any())).called(1);
        });
      });

      test(
        'should show the last bill when the network goes while pricing',
        () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            stubLastBill(localBill);
            stubSlowPreview(cart1);
            bloc.add(opened(cart1));
            await clock.settle();

            // Act
            bloc.add(const CartPageOnlineChanged(online: false));
            await clock.settle();

            // Assert
            expect(bloc.state, localState(cart1, CartPricing.offline));
          });
        },
      );

      test(
        'should end ready when the network goes and comes while pricing',
        () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            stubSlowPreview(cart1);
            bloc.add(opened(cart1));
            await clock.settle();
            stubPreview(cart1, ApiSuccess(preview1));

            // Act
            bloc
              ..add(const CartPageOnlineChanged(online: false))
              ..add(const CartPageOnlineChanged(online: true));
            await clock.settle();

            // Assert
            expect(bloc.state, readyState(cart1, preview1));
          });
        },
      );

      test(
        'should price the new cart when it is back during the debounce',
        () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            stubPreview(cart2, ApiSuccess(preview2));
            bloc.add(changed(cart2));
            await clock.settle();

            // Act
            bloc.add(const CartPageOnlineChanged(online: true));
            await clock.elapse(debounce);

            // Assert
            expect(bloc.state, readyState(cart2, preview2));
            verify(() => mockPreviewCart(any())).called(1);
          });
        },
      );

      test('should change nothing when it is already offline', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubPreview(cart1, const ApiFailure(NetworkFailure()));
          bloc.add(opened(cart1));
          await clock.settle();
          states.clear();

          // Act
          bloc.add(const CartPageOnlineChanged(online: false));
          await clock.settle();

          // Assert
          expect(states, isEmpty);
        });
      });

      test('should be offline when the network goes after a failure', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubLastBill(localBill);
          stubPreview(cart1, const ApiFailure(ServerFailure()));
          bloc.add(opened(cart1));
          await clock.settle();

          // Act
          bloc.add(const CartPageOnlineChanged(online: false));
          await clock.settle();

          // Assert
          expect(bloc.state, localState(cart1, CartPricing.offline));
        });
      });
    });

    group('CartPageRetried', () {
      test(
        'should price again with a skeleton when the last bill is local',
        () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            stubLastBill(localBill);
            stubPreview(cart1, const ApiFailure(ServerFailure()));
            bloc.add(opened(cart1));
            await clock.settle();
            states.clear();
            stubPreview(cart1, ApiSuccess(preview1));

            // Act
            bloc.add(const CartPageRetried());
            await clock.settle();

            // Assert
            expect(states, [
              pricingState(cart1, statuses: localBill.unavailable),
              readyState(cart1, preview1),
            ]);
          });
        },
      );

      test(
        'should price again over the bill when the last bill is full',
        () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            stubLastBill(fullBill2);
            stubPreview(cart2, const ApiFailure(ServerFailure()));
            bloc.add(opened(cart2));
            await clock.settle();
            states.clear();

            // Act
            bloc.add(const CartPageRetried());
            await clock.settle();

            // Assert
            expect(states, [
              pricingState(cart2, bill: fullBill2),
              CartPageState(
                cart: cart2,
                pricing: CartPricing.failed,
                bill: fullBill2,
              ),
            ]);
          });
        },
      );

      test('should do nothing when the bill is ready', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubPreview(cart1, ApiSuccess(preview1));
          bloc.add(opened(cart1));
          await clock.settle();
          states.clear();

          // Act
          bloc.add(const CartPageRetried());
          await clock.settle();

          // Assert
          expect(states, isEmpty);
          verify(() => mockPreviewCart(any())).called(1);
        });
      });
    });

    group('CartBillOutdated', () {
      /// The cart opened on [cart1] and its bill is the server's.
      Future<void> openReady(_FakeClock clock, CartPageBloc bloc) async {
        stubPreview(cart1, ApiSuccess(preview1));
        bloc.add(opened(cart1));
        await clock.settle();
        clearInteractions(mockPreviewCart);
        stubPreview(cart1, ApiSuccess(preview2));
      }

      test('should make no call and emit nothing when it is added', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openReady(clock, bloc);
          states.clear();

          // Act
          bloc.add(const CartBillOutdated());
          await clock.elapse(debounce);

          // Assert
          expect(states, isEmpty);
          verifyNever(() => mockPreviewCart(any()));
        });
      });

      test('should price once over the bill when the cart opens on a ready '
          'bill', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openReady(clock, bloc);
          states.clear();

          // Act
          bloc
            ..add(const CartBillOutdated())
            ..add(opened(cart1));
          await clock.settle();

          // Assert
          expect(states, [
            pricingState(cart1, bill: fullBill1),
            readyState(cart1, preview2),
          ]);
          verify(() => mockPreviewCart(request(cart1))).called(1);
        });
      });

      test('should make no call when the cart opens again after that '
          'pricing', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openReady(clock, bloc);
          bloc
            ..add(const CartBillOutdated())
            ..add(opened(cart1));
          await clock.settle();
          clearInteractions(mockPreviewCart);
          states.clear();

          // Act
          bloc.add(opened(cart1));
          await clock.settle();

          // Assert
          expect(states, isEmpty);
          verifyNever(() => mockPreviewCart(any()));
        });
      });

      test('should price once when it is retried on a ready bill', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openReady(clock, bloc);
          bloc.add(const CartBillOutdated());

          // Act
          bloc.add(const CartPageRetried());
          await clock.settle();

          // Assert
          expect(bloc.state, readyState(cart1, preview2));
          verify(() => mockPreviewCart(request(cart1))).called(1);
        });
      });

      test('should price once in all when the cart changes before the '
          'visit', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openReady(clock, bloc);
          stubPreview(cart2, ApiSuccess(preview2));
          bloc
            ..add(const CartBillOutdated())
            ..add(changed(cart2));
          await clock.elapse(debounce);

          // Act
          bloc.add(opened(cart2));
          await clock.settle();

          // Assert
          expect(bloc.state, readyState(cart2, preview2));
          verify(() => mockPreviewCart(any())).called(1);
        });
      });

      test('should not end the pricing that runs when it is added, and price '
          'again on the next visit', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openReady(clock, bloc);
          final answer = stubSlowPreview(cart2);
          bloc.add(changed(cart2));
          await clock.elapse(debounce);
          bloc.add(const CartBillOutdated());
          await clock.settle();
          answer.complete(ApiSuccess(preview1));
          await clock.settle();
          stubPreview(cart2, ApiSuccess(preview2));

          // Act
          bloc.add(opened(cart2));
          await clock.settle();

          // Assert
          expect(bloc.state, readyState(cart2, preview2));
          verify(() => mockPreviewCart(request(cart2))).called(2);
        });
      });
    });

    group('CartCheckoutTapped', () {
      const open1 = (result: CheckoutResult.open, seq: 1);
      const offline1 = (result: CheckoutResult.offline, seq: 1);
      final allOut = {pizza(1).key: soldOut, feteer.key: const LineRemoved()};

      test('should open the checkout when the bill is ready', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubPreview(cart1, ApiSuccess(preview1));
          bloc.add(opened(cart1));
          await clock.settle();
          states.clear();

          // Act
          bloc.add(const CartCheckoutTapped());
          await clock.settle();

          // Assert
          expect(states, [
            readyState(cart1, preview1).copyWith(outcome: open1),
          ]);
          verify(() => mockPreviewCart(any())).called(1);
        });
      });

      test(
        'should wait for the answer when the bill is being priced',
        () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            stubSlowPreview(cart1);
            bloc.add(opened(cart1));
            await clock.settle();
            states.clear();

            // Act
            bloc.add(const CartCheckoutTapped());
            await clock.settle();

            // Assert
            expect(states, [
              pricingState(cart1).copyWith(checkoutPending: true),
            ]);
            verify(() => mockPreviewCart(any())).called(1);
          });
        },
      );

      test('should open the checkout when the awaited bill comes', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          final answer = stubSlowPreview(cart1);
          bloc.add(opened(cart1));
          await clock.settle();
          bloc.add(const CartCheckoutTapped());
          await clock.settle();

          // Act
          answer.complete(ApiSuccess(preview1));
          await clock.settle();

          // Assert
          expect(
            bloc.state,
            readyState(cart1, preview1).copyWith(outcome: open1),
          );
        });
      });

      test('should open the checkout when the awaited pricing fails', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubLastBill(localBill);
          final answer = stubSlowPreview(cart1);
          bloc.add(opened(cart1));
          await clock.settle();
          bloc.add(const CartCheckoutTapped());
          await clock.settle();

          // Act
          answer.complete(const ApiFailure(ServerFailure()));
          await clock.settle();

          // Assert
          expect(
            bloc.state,
            localState(cart1, CartPricing.failed).copyWith(outcome: open1),
          );
        });
      });

      test(
        'should be offline when the awaited pricing has no network',
        () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            stubLastBill(localBill);
            final answer = stubSlowPreview(cart1);
            bloc.add(opened(cart1));
            await clock.settle();
            bloc.add(const CartCheckoutTapped());
            await clock.settle();

            // Act
            answer.complete(const ApiFailure(NetworkFailure()));
            await clock.settle();

            // Assert
            expect(
              bloc.state,
              localState(
                cart1,
                CartPricing.offline,
              ).copyWith(outcome: offline1),
            );
          });
        },
      );

      test(
        'should stay pending when the saved bill shows before the answer',
        () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            final saved = Completer<ApiResult<CartBill>>();
            when(() => mockLoadLastBill(any())).thenAnswer((_) => saved.future);
            stubSlowPreview(cart1);
            bloc.add(opened(cart1));
            await clock.settle();
            bloc.add(const CartCheckoutTapped());
            await clock.settle();

            // Act
            saved.complete(ApiSuccess(localBill));
            await clock.settle();

            // Assert
            expect(
              bloc.state,
              pricingState(
                cart1,
                statuses: localBill.unavailable,
              ).copyWith(checkoutPending: true),
            );
          });
        },
      );

      test('should price once more then open when it was offline', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubLastBill(localBill);
          stubPreview(cart1, const ApiFailure(NetworkFailure()));
          bloc.add(opened(cart1));
          await clock.settle();
          states.clear();
          clearInteractions(mockPreviewCart);
          stubPreview(cart1, ApiSuccess(preview1));

          // Act
          bloc.add(const CartCheckoutTapped());
          await clock.settle();

          // Assert
          expect(states, [
            localState(
              cart1,
              CartPricing.offline,
            ).copyWith(checkoutPending: true),
            pricingState(
              cart1,
              statuses: localBill.unavailable,
            ).copyWith(checkoutPending: true),
            readyState(cart1, preview1).copyWith(outcome: open1),
          ]);
          verify(() => mockPreviewCart(request(cart1))).called(1);
        });
      });

      test('should be offline when the new pricing has no network', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubLastBill(localBill);
          stubPreview(cart1, const ApiFailure(NetworkFailure()));
          bloc.add(opened(cart1));
          await clock.settle();

          // Act
          bloc.add(const CartCheckoutTapped());
          await clock.settle();

          // Assert
          expect(
            bloc.state,
            localState(cart1, CartPricing.offline).copyWith(outcome: offline1),
          );
          verify(() => mockPreviewCart(request(cart1))).called(2);
        });
      });

      test(
        'should be offline without a call when it is known offline',
        () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            stubLastBill(localBill);
            bloc.add(opened(cart1, online: false));
            await clock.settle();

            // Act
            bloc.add(const CartCheckoutTapped());
            await clock.settle();

            // Assert
            expect(
              bloc.state,
              localState(
                cart1,
                CartPricing.offline,
              ).copyWith(outcome: offline1),
            );
            verifyNever(() => mockPreviewCart(any()));
          });
        },
      );

      test('should open the checkout when the pricing failed', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubLastBill(localBill);
          stubPreview(cart1, const ApiFailure(ServerFailure()));
          bloc.add(opened(cart1));
          await clock.settle();
          states.clear();

          // Act
          bloc.add(const CartCheckoutTapped());
          await clock.settle();

          // Assert
          expect(states, [
            localState(cart1, CartPricing.failed).copyWith(outcome: open1),
          ]);
        });
      });

      test('should do nothing when no line is billed', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubPreview(cart1, ApiSuccess(preview(0, allOut)));
          bloc.add(opened(cart1));
          await clock.settle();
          states.clear();

          // Act
          bloc.add(const CartCheckoutTapped());
          await clock.settle();

          // Assert
          expect(states, isEmpty);
        });
      });

      test(
        'should end the wait with no outcome when the answer bills no line',
        () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            final answer = stubSlowPreview(cart1);
            bloc.add(opened(cart1));
            await clock.settle();
            bloc.add(const CartCheckoutTapped());
            await clock.settle();

            // Act
            answer.complete(ApiSuccess(preview(0, allOut)));
            await clock.settle();

            // Assert
            expect(bloc.state, readyState(cart1, preview(0, allOut)));
          });
        },
      );

      blocTest<CartPageBloc, CartPageState>(
        'should do nothing when there is nothing priced',
        build: buildBloc,
        act: (bloc) => bloc.add(const CartCheckoutTapped()),
        expect: () => <CartPageState>[],
      );

      test(
        'should answer once when it is tapped again while pending',
        () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            stubLastBill(localBill);
            stubPreview(cart1, const ApiFailure(NetworkFailure()));
            bloc.add(opened(cart1));
            await clock.settle();
            clearInteractions(mockPreviewCart);
            final answer = stubSlowPreview(cart1);

            // Act
            bloc
              ..add(const CartCheckoutTapped())
              ..add(const CartCheckoutTapped());
            await clock.settle();
            bloc.add(const CartCheckoutTapped());
            await clock.settle();
            answer.complete(ApiSuccess(preview1));
            await clock.settle();

            // Assert
            expect(bloc.state.outcome, open1);
            verify(() => mockPreviewCart(any())).called(1);
          });
        },
      );

      test('should cancel the wait when the cart changes', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubSlowPreview(cart1);
          stubPreview(cart2, ApiSuccess(preview2));
          bloc.add(opened(cart1));
          await clock.settle();
          bloc.add(const CartCheckoutTapped());
          await clock.settle();
          states.clear();

          // Act
          bloc.add(changed(cart2));
          await clock.elapse(debounce);

          // Assert
          expect(states, [pricingState(cart2), readyState(cart2, preview2)]);
        });
      });

      test('should cancel the wait when the cart is emptied', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubSlowPreview(cart1);
          bloc.add(opened(cart1));
          await clock.settle();
          bloc.add(const CartCheckoutTapped());
          await clock.settle();

          // Act
          bloc.add(changed(Cart.empty));
          await clock.settle();

          // Assert
          expect(bloc.state, const CartPageState());
        });
      });

      test('should cancel the wait when the account changes', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubSlowPreview(cart1);
          when(() => mockPreviewCart(request(cart1, account: 'u2')))
              .thenAnswer((_) async => ApiSuccess(preview2));
          bloc
            ..add(opened(cart1))
            ..add(areaChanged(null, account: 'u2'));
          await clock.settle();
          bloc.add(const CartCheckoutTapped());
          await clock.settle();

          // Act
          bloc.add(opened(cart1, account: 'u2'));
          await clock.settle();

          // Assert
          expect(bloc.state, readyState(cart1, preview2));
        });
      });

      test('should be offline when the network goes during the wait', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubLastBill(localBill);
          stubSlowPreview(cart1);
          bloc.add(opened(cart1));
          await clock.settle();
          bloc.add(const CartCheckoutTapped());
          await clock.settle();

          // Act
          bloc.add(const CartPageOnlineChanged(online: false));
          await clock.settle();

          // Assert
          expect(bloc.state.outcome, offline1);
        });
      });

      test(
        'should still open when the pricing is started again during the wait',
        () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            stubLastBill(fullBill1);
            stubSlowPreview(cart1);
            bloc.add(opened(cart1));
            await clock.settle();
            bloc.add(const CartCheckoutTapped());
            await clock.settle();
            stubPreview(cart1, ApiSuccess(preview1));

            // Act
            bloc.add(const CartPageOnlineChanged(online: true));
            await clock.settle();

            // Assert
            expect(
              bloc.state,
              readyState(cart1, preview1).copyWith(outcome: open1),
            );
          });
        },
      );

      test('should give a new outcome when the result is the same', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubPreview(cart1, ApiSuccess(preview1));
          bloc.add(opened(cart1));
          await clock.settle();
          states.clear();

          // Act
          bloc.add(const CartCheckoutTapped());
          await clock.settle();
          bloc.add(const CartCheckoutTapped());
          await clock.settle();

          // Assert
          expect(states.map((s) => s.outcome), [
            open1,
            (result: CheckoutResult.open, seq: 2),
          ]);
        });
      });

      test('should keep the same outcome when other states follow', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubPreview(cart1, ApiSuccess(preview1));
          stubPreview(cart2, ApiSuccess(preview2));
          bloc.add(opened(cart1));
          await clock.settle();
          bloc.add(const CartCheckoutTapped());
          await clock.settle();
          states.clear();

          // Act
          bloc.add(changed(cart2));
          await clock.elapse(debounce);
          bloc.add(opened(cart2));
          await clock.settle();
          bloc.add(changed(Cart.empty));
          await clock.settle();

          // Assert
          expect(states, hasLength(3));
          expect(states.map((s) => s.outcome).toSet(), {open1});
        });
      });
    });

    group('strip', () {
      const left75 = FreeDeliveryLeft(left: 75, progress: 0.85);
      final preview75 = preview(
        425,
        const {},
        const FreeDelivery(minOrder: 500, left: 75),
      );
      final previewReached = preview(
        525,
        const {},
        const FreeDelivery(minOrder: 500, left: 0),
      );

      /// [cart1] is priced, with [left75] as its strip.
      Future<void> openPriced(_FakeClock clock, CartPageBloc bloc) async {
        stubPreview(cart1, ApiSuccess(preview75));
        bloc.add(opened(cart1));
        await clock.settle();
        expect(bloc.state.strip, left75);
      }

      test('should be none when the first answer has not come', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubSlowPreview(cart1);

          // Act
          bloc.add(opened(cart1));
          await clock.settle();

          // Assert
          expect(bloc.state.pricing, CartPricing.pricing);
          expect(bloc.state.strip, const NoStrip());
        });
      });

      test('should be of the saved bill when it shows while pricing', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubLastBill(FullBill(preview: preview75));
          stubSlowPreview(cart1);

          // Act
          bloc.add(opened(cart1));
          await clock.settle();

          // Assert
          expect(bloc.state.pricing, CartPricing.pricing);
          expect(bloc.state.strip, left75);
        });
      });

      test('should stay with no bill when a changed cart is being '
          'priced', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openPriced(clock, bloc);

          // Act
          bloc.add(changed(cart2));
          await clock.settle();

          // Assert
          expect(bloc.state.bill, isNull);
          expect(bloc.state.strip, left75);
        });
      });

      test('should stay when the saved bill of a changed cart is '
          'local', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openPriced(clock, bloc);
          stubLastBill(localBill);
          stubSlowPreview(cart2);

          // Act
          bloc.add(opened(cart2));
          await clock.settle();

          // Assert
          expect(bloc.state.statuses, localBill.unavailable);
          expect(bloc.state.strip, left75);
        });
      });

      test('should stay when a checkout tap waits for the pricing', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openPriced(clock, bloc);
          bloc.add(changed(cart2));
          await clock.settle();

          // Act
          bloc.add(const CartCheckoutTapped());
          await clock.settle();

          // Assert
          expect(bloc.state.checkoutPending, isTrue);
          expect(bloc.state.strip, left75);
        });
      });

      test('should be the new one when the answer comes', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openPriced(clock, bloc);
          stubPreview(cart2, ApiSuccess(previewReached));

          // Act
          bloc.add(changed(cart2));
          await clock.elapse(debounce);

          // Assert
          expect(bloc.state.strip, const FreeDeliveryReached());
        });
      });

      for (final (name, failure, pricing) in [
        ('there is no network', const NetworkFailure(), CartPricing.offline),
        ('the server fails', const ServerFailure(), CartPricing.failed),
      ]) {
        test('should go when $name and the last bill is local', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            await openPriced(clock, bloc);
            stubLastBill(localBill);
            stubPreview(cart2, ApiFailure(failure));

            // Act
            bloc.add(changed(cart2));
            await clock.elapse(debounce);

            // Assert
            expect(bloc.state.pricing, pricing);
            expect(bloc.state.strip, const NoStrip());
          });
        });
      }

      test('should go when the cart is emptied', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openPriced(clock, bloc);

          // Act
          bloc.add(changed(Cart.empty));
          await clock.settle();

          // Assert
          expect(bloc.state.strip, const NoStrip());
        });
      });

      for (final (name, event) in <(String, CartPageEvent)>[
        ('there is no account', changed(cart2, account: null)),
        ('another account changes the cart', changed(cart2, account: 'u2')),
        ('the account changes', const CartPageAccountChanged(uid: 'u2')),
      ]) {
        test('should go when $name', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            await openPriced(clock, bloc);

            // Act
            bloc.add(event);
            await clock.settle();

            // Assert
            expect(bloc.state.strip, const NoStrip());
          });
        });
      }
    });

    group('CartBalanceToggled', () {
      const on = CartBalanceToggled(true);
      const off = CartBalanceToggled(false);
      final balanceBill = FullBill(preview: preview(80));

      ({String uid, Cart cart, bool useBalance, String? areaId}) onRequest(
        Cart cart,
      ) => (uid: uid, cart: cart, useBalance: true, areaId: null);

      void stubOnPreview(Cart cart, ApiResult<CartPreview> result) {
        when(() => mockPreviewCart(onRequest(cart)))
            .thenAnswer((_) async => result);
      }

      /// The server answers with the balance on only when it is completed.
      Completer<ApiResult<CartPreview>> stubSlowOnPreview(Cart cart) {
        final answer = Completer<ApiResult<CartPreview>>();
        when(() => mockPreviewCart(onRequest(cart)))
            .thenAnswer((_) => answer.future);
        return answer;
      }

      /// [cart1] is priced with the balance off.
      Future<void> openPriced(
        _FakeClock clock,
        CartPageBloc bloc, {
        CartPreview? priced,
      }) async {
        stubPreview(cart1, ApiSuccess(priced ?? preview1));
        bloc.add(opened(cart1));
        await clock.settle();
        clearInteractions(mockPreviewCart);
      }

      test('should price once with the balance at once when it is '
          'on', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openPriced(clock, bloc);
          stubOnPreview(cart1, ApiSuccess(balanceBill.preview));

          // Act
          bloc.add(on);
          await clock.settle();

          // Assert
          expect(
            bloc.state,
            CartPageState(
              cart: cart1,
              pricing: CartPricing.ready,
              bill: balanceBill,
              useBalance: true,
            ),
          );
          verify(() => mockPreviewCart(onRequest(cart1))).called(1);
          verifyNoMoreInteractions(mockPreviewCart);
        });
      });

      test('should show no bill but keep the statuses and the strip when it '
          'is being priced', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          const strip = FreeDeliveryLeft(left: 75, progress: 0.85);
          const freeDelivery = FreeDelivery(minOrder: 500, left: 75);
          await openPriced(
            clock,
            bloc,
            priced: preview(425, bothStatuses, freeDelivery),
          );
          stubSlowOnPreview(cart1);

          // Act
          bloc.add(on);
          await clock.settle();

          // Assert
          expect(
            bloc.state,
            CartPageState(
              cart: cart1,
              pricing: CartPricing.pricing,
              statuses: bothStatuses,
              strip: strip,
              useBalance: true,
            ),
          );
        });
      });

      test('should end off when it goes on then off fast', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openPriced(clock, bloc);
          final onAnswer = stubSlowOnPreview(cart1);

          // Act
          bloc
            ..add(on)
            ..add(off);
          await clock.settle();
          onAnswer.complete(ApiSuccess(balanceBill.preview));
          await clock.settle();

          // Assert
          expect(bloc.state, readyState(cart1, preview1));
        });
      });

      test('should end on when it goes on, off then on fast', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openPriced(clock, bloc);
          stubOnPreview(cart1, ApiSuccess(balanceBill.preview));

          // Act
          bloc
            ..add(on)
            ..add(off)
            ..add(on);
          await clock.settle();

          // Assert
          expect(bloc.state.useBalance, isTrue);
          expect(bloc.state.bill, balanceBill);
        });
      });

      test('should price the new cart once when a cart change still '
          'waits', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openPriced(clock, bloc);
          stubOnPreview(cart2, ApiSuccess(balanceBill.preview));
          bloc.add(changed(cart2));
          await clock.settle();

          // Act
          bloc.add(on);
          await clock.elapse(debounce);

          // Assert
          verify(() => mockPreviewCart(onRequest(cart2))).called(1);
          verifyNoMoreInteractions(mockPreviewCart);
        });
      });

      test('should stay on when the cart changes', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openPriced(clock, bloc);
          stubOnPreview(cart1, ApiSuccess(balanceBill.preview));
          stubOnPreview(cart2, ApiSuccess(preview2));
          bloc.add(on);
          await clock.settle();

          // Act
          bloc.add(changed(cart2));
          await clock.elapse(debounce);

          // Assert
          expect(bloc.state.useBalance, isTrue);
          expect(bloc.state.bill, fullBill2);
        });
      });

      test('should show the last bill of the new position when the server '
          'fails', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openPriced(clock, bloc);
          when(() => mockLoadLastBill(onRequest(cart1)))
              .thenAnswer((_) async => ApiSuccess(localBill));
          stubOnPreview(cart1, const ApiFailure(ServerFailure()));

          // Act
          bloc.add(on);
          await clock.settle();

          // Assert
          expect(bloc.state.pricing, CartPricing.failed);
          expect(bloc.state.bill, localBill);
        });
      });

      test('should cancel a waiting checkout tap when it moves', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubSlowPreview(cart1);
          stubOnPreview(cart1, ApiSuccess(balanceBill.preview));
          bloc.add(opened(cart1));
          await clock.settle();
          bloc.add(const CartCheckoutTapped());
          await clock.settle();

          // Act
          bloc.add(on);
          await clock.settle();

          // Assert
          expect(bloc.state.checkoutPending, isFalse);
          expect(bloc.state.outcome, isNull);
        });
      });

      test('should move with no call when the cart is empty', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          bloc.add(opened(Cart.empty));
          await clock.settle();

          // Act
          bloc.add(on);
          await clock.settle();

          // Assert
          expect(bloc.state, const CartPageState(useBalance: true));
          verifyNever(() => mockPreviewCart(any()));
        });
      });

      test('should stay on when the cart is emptied', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openPriced(clock, bloc);
          stubSlowOnPreview(cart1);
          bloc.add(on);
          await clock.settle();

          // Act
          bloc.add(changed(Cart.empty));
          await clock.settle();

          // Assert
          expect(bloc.state, const CartPageState(useBalance: true));
        });
      });

      for (final (name, event) in <(String, CartPageEvent)>[
        ('the account changes', const CartPageAccountChanged(uid: 'u2')),
        ('another account opens the page', opened(cart1, account: 'u2')),
        ('another account changes the cart', changed(cart2, account: 'u2')),
        ('there is no account', changed(Cart.empty, account: null)),
      ]) {
        test('should go off when $name', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            await openPriced(clock, bloc);
            stubOnPreview(cart1, ApiSuccess(balanceBill.preview));
            when(() => mockPreviewCart(request(cart1, account: 'u2')))
                .thenAnswer((_) async => ApiSuccess(preview2));
            bloc.add(on);
            await clock.settle();

            // Act
            bloc.add(event);
            await clock.settle();

            // Assert
            expect(bloc.state.useBalance, isFalse);
          });
        });
      }
    });

    group('a change of the code', () {
      final withCode = cart1.withPromoCode('HIKA20');

      for (final (name, from, to) in [
        ('a code is set', cart1, withCode),
        ('the code is replaced', withCode, cart1.withPromoCode('OLD10')),
        ('the code is removed', withCode, cart1),
      ]) {
        test('should be priced at once when $name', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            stubPreview(from, ApiSuccess(preview1));
            stubPreview(to, ApiSuccess(preview2));
            bloc.add(opened(from));
            await clock.settle();

            // Act
            bloc.add(changed(to));
            await clock.settle();

            // Assert
            expect(bloc.state, readyState(to, preview2));
            verify(() => mockPreviewCart(request(to))).called(1);
          });
        });
      }

      test('should not be priced before 400 ms when only a quantity '
          'changes', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubPreview(withCode, ApiSuccess(preview1));
          bloc.add(opened(withCode));
          await clock.settle();
          clearInteractions(mockPreviewCart);

          // Act
          bloc.add(changed(cart2.withPromoCode('HIKA20')));
          await clock.elapse(debounce - const Duration(milliseconds: 1));

          // Assert
          verifyNever(() => mockPreviewCart(any()));
        });
      });
    });

    group('answer', () {
      const applied = CodeApplied(code: 'HIKA20', discount: 50);
      const balance = BalanceState(
        available: 17,
        minUse: 15,
        applied: 0,
        left: 17,
      );
      final codeCart1 = cart1.withPromoCode('HIKA20');
      final codeCart2 = cart2.withPromoCode('HIKA20');
      final answered = CartPreview(
        lines: const {},
        subtotal: 250,
        code: applied,
        codeRule: null,
        freeDelivery: null,
        balance: balance,
        points: null,
        earn: null,
        deliveryFee: null,
        delivery: null,
        savings: 50,
        total: 200,
      );
      final answer1 = (
        cart: codeCart1,
        useBalance: false,
        code: applied,
        balance: balance,
        delivery: null,
      );

      /// [codeCart1] is priced, with [answer1] as its answer.
      Future<void> openAnswered(_FakeClock clock, CartPageBloc bloc) async {
        stubPreview(codeCart1, ApiSuccess(answered));
        bloc.add(opened(codeCart1));
        await clock.settle();
        expect(bloc.state.answer, answer1);
      }

      test('should have the code and the balance when the server '
          'answers', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubPreview(codeCart1, ApiSuccess(answered));

          // Act
          bloc.add(opened(codeCart1));
          await clock.settle();

          // Assert
          expect(bloc.state.answer, answer1);
        });
      });

      test('should have the switch position it priced when the balance is '
          'on', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openAnswered(clock, bloc);
          when(
            () => mockPreviewCart((
              uid: uid,
              cart: codeCart1,
              useBalance: true,
              areaId: null,
            )),
          ).thenAnswer((_) async => ApiSuccess(answered));

          // Act
          bloc.add(const CartBalanceToggled(true));
          await clock.settle();

          // Assert
          expect(bloc.state.answer?.useBalance, isTrue);
        });
      });

      test('should be of the saved bill when it is a full one', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubLastBill(FullBill(preview: answered));
          stubSlowPreview(codeCart1);

          // Act
          bloc.add(opened(codeCart1));
          await clock.settle();

          // Assert
          expect(bloc.state.pricing, CartPricing.pricing);
          expect(bloc.state.answer, answer1);
        });
      });

      test('should be null when only a local bill is known', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubLastBill(localBill);

          // Act
          bloc.add(opened(codeCart1, online: false));
          await clock.settle();

          // Assert
          expect(bloc.state.bill, localBill);
          expect(bloc.state.answer, isNull);
        });
      });

      for (final (name, event) in <(String, CartPageEvent)>[
        ('a changed cart', changed(codeCart2)),
        ('the other switch position', const CartBalanceToggled(true)),
        ('another area', areaChanged('a2')),
      ]) {
        test('should stay when $name is being priced', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            await openAnswered(clock, bloc);
            when(() => mockPreviewCart(any()))
                .thenAnswer((_) => Completer<ApiResult<CartPreview>>().future);

            // Act
            bloc.add(event);
            await clock.settle();

            // Assert
            expect(bloc.state.pricing, CartPricing.pricing);
            expect(bloc.state.answer, answer1);
          });
        });
      }

      test('should stay when the saved bill of a changed cart is '
          'local', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openAnswered(clock, bloc);
          stubLastBill(localBill);
          stubSlowPreview(codeCart2);

          // Act
          bloc.add(opened(codeCart2));
          await clock.settle();

          // Assert
          expect(bloc.state.statuses, localBill.unavailable);
          expect(bloc.state.answer, answer1);
        });
      });

      for (final (name, failure, pricing) in [
        ('there is no network', const NetworkFailure(), CartPricing.offline),
        ('the server fails', const ServerFailure(), CartPricing.failed),
      ]) {
        test('should stay when $name for a changed cart', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            await openAnswered(clock, bloc);
            stubLastBill(localBill);
            stubPreview(codeCart2, ApiFailure(failure));

            // Act
            bloc.add(changed(codeCart2));
            await clock.elapse(debounce);

            // Assert
            expect(bloc.state.pricing, pricing);
            expect(bloc.state.answer, answer1);
          });
        });
      }

      test('should stay when the checkout is tapped', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openAnswered(clock, bloc);

          // Act
          bloc.add(const CartCheckoutTapped());
          await clock.settle();

          // Assert
          expect(bloc.state.outcome, isNotNull);
          expect(bloc.state.answer, answer1);
        });
      });

      for (final (name, event) in <(String, CartPageEvent)>[
        ('the cart is emptied', changed(Cart.empty)),
        ('the account changes', const CartPageAccountChanged(uid: 'u2')),
        (
          'another account opens an equal cart',
          opened(codeCart1, account: 'u2'),
        ),
        ('another account changes the cart', changed(codeCart2, account: 'u2')),
      ]) {
        test('should go when $name', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            await openAnswered(clock, bloc);
            when(() => mockPreviewCart(any()))
                .thenAnswer((_) => Completer<ApiResult<CartPreview>>().future);

            // Act
            bloc.add(event);
            await clock.settle();

            // Assert
            expect(bloc.state.answer, isNull);
          });
        });
      }

      test('should go when another account opens the cart that was being '
          'priced', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openAnswered(clock, bloc);
          when(() => mockPreviewCart(any()))
              .thenAnswer((_) => Completer<ApiResult<CartPreview>>().future);
          bloc.add(changed(codeCart2));
          await clock.settle();

          // Act
          bloc.add(opened(codeCart2, account: 'u2'));
          await clock.settle();

          // Assert
          expect(bloc.state, pricingState(codeCart2));
          expect(bloc.state.answer, isNull);
        });
      });

      group('codeOf', () {
        final state = CartPageState(answer: answer1);

        test('should be the code of the answer when another cart has the same '
            'code', () {
          // Act & Assert
          expect(state.codeOf(codeCart2), applied);
        });

        test('should be null when the cart has another code', () {
          // Act & Assert
          expect(state.codeOf(cart1.withPromoCode('OLD10')), isNull);
        });

        test('should be null when the cart has no code', () {
          // Act & Assert
          expect(state.codeOf(cart1), isNull);
        });

        test('should be null when there is no answer', () {
          // Act & Assert
          expect(const CartPageState().codeOf(codeCart1), isNull);
        });
      });
    });

    group('feeChange', () {
      const unseen = (from: 25, to: 35);

      DeliveryPriced paid(int fee, {String areaId = 'a1'}) =>
          DeliveryPriced(areaId: areaId, fee: fee, isFree: false);
      DeliveryPriced free(int fee) =>
          DeliveryPriced(areaId: 'a1', fee: fee, isFree: true);

      CartPreview delivered(CartDelivery? delivery) => CartPreview(
        lines: const {},
        subtotal: 80,
        code: null,
        codeRule: null,
        freeDelivery: null,
        balance: null,
        points: null,
        earn: null,
        deliveryFee: null,
        delivery: delivery,
        savings: 0,
        total: 80,
      );

      CartPageBloc withA1() => buildBlocWithoutArea()..add(areaChanged('a1'));

      /// Every cart, area and account gets [result] from now on.
      void stubAnswer(ApiResult<CartPreview> result) {
        when(() => mockPreviewCart(any())).thenAnswer((_) async => result);
      }

      /// The server is asked and does not answer.
      void stubNoAnswer() {
        when(() => mockPreviewCart(any()))
            .thenAnswer((_) => Completer<ApiResult<CartPreview>>().future);
      }

      /// The cart is opened, and [delivery] is in its first bill.
      Future<void> openWith(
        _FakeClock clock,
        CartPageBloc bloc,
        CartDelivery? delivery,
      ) async {
        stubAnswer(ApiSuccess(delivered(delivery)));
        bloc.add(opened(cart1));
        await clock.settle();
        expect(bloc.state.bill, FullBill(preview: delivered(delivery)));
      }

      /// The place is [areaId] or has new data, and its bill has [delivery].
      Future<void> reprice(
        _FakeClock clock,
        CartPageBloc bloc,
        CartDelivery? delivery, {
        String? areaId = 'a1',
      }) async {
        stubAnswer(ApiSuccess(delivered(delivery)));
        bloc.add(areaChanged(areaId));
        await clock.settle();
        expect(bloc.state.bill, FullBill(preview: delivered(delivery)));
      }

      /// The fee went from 25 to 35, and the customer was not told.
      Future<void> openChanged(_FakeClock clock, CartPageBloc bloc) async {
        await openWith(clock, bloc, paid(25));
        await reprice(clock, bloc, paid(35));
        expect(bloc.state.feeChange, unseen);
      }

      test('should be null when the bill is the first one', () async {
        await onFakeClock((clock, bloc, states) async {
          // Act
          await openWith(clock, bloc, paid(25));

          // Assert
          expect(bloc.state.feeChange, isNull);
        }, build: withA1);
      });

      for (final (name, areaId, from, to, expected)
          in <(String, String, CartDelivery?, CartDelivery, CartFeeChange?)>[
            (
              'set when the fee of the area changes',
              'a1',
              paid(25),
              paid(35),
              unseen,
            ),
            (
              'set when another area has another fee',
              'a2',
              paid(25),
              paid(35, areaId: 'a2'),
              unseen,
            ),
            (
              'set when the last delivery was free with another fee',
              'a1',
              free(25),
              paid(35),
              unseen,
            ),
            (
              'null when the last delivery was free with the same fee',
              'a1',
              free(25),
              paid(25),
              null,
            ),
            ('null when the fee is the same', 'a1', paid(25), paid(25), null),
            (
              'null when another area has the same fee',
              'a2',
              paid(25),
              paid(25, areaId: 'a2'),
              null,
            ),
            ('null when the area is the first one', 'a1', null, paid(35), null),
            (
              'null when the last fee was told by phone',
              'a1',
              const DeliveryByPhone(areaId: 'a1'),
              paid(35),
              null,
            ),
            (
              'null when the last area was closed',
              'a1',
              const DeliveryClosed(areaId: 'a1'),
              paid(35),
              null,
            ),
            (
              'null when the last area was missing',
              'a1',
              const DeliveryAreaMissing(areaId: 'a1'),
              paid(35),
              null,
            ),
          ]) {
        test('should be $name', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            await openWith(clock, bloc, from);

            // Act
            await reprice(clock, bloc, to, areaId: areaId);

            // Assert
            expect(bloc.state.feeChange, expected);
          }, build: withA1);
        });
      }

      for (final (name, areaId, delivery) in <(String, String?, CartDelivery?)>[
        ('is free', 'a1', free(35)),
        ('is told by phone', 'a1', const DeliveryByPhone(areaId: 'a1')),
        ('is closed', 'a1', const DeliveryClosed(areaId: 'a1')),
        ('has a missing area', 'a1', const DeliveryAreaMissing(areaId: 'a1')),
        ('has no area', null, null),
      ]) {
        test('should be null when the new delivery $name', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            await openWith(clock, bloc, paid(25));

            // Act
            await reprice(clock, bloc, delivery, areaId: areaId);

            // Assert
            expect(bloc.state.feeChange, isNull);
          }, build: withA1);
        });

        test('should go before it is seen when the new delivery '
            '$name', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            await openChanged(clock, bloc);

            // Act
            await reprice(clock, bloc, delivery, areaId: areaId);

            // Assert
            expect(bloc.state.feeChange, isNull);
          }, build: withA1);
        });
      }

      test('should start from the fee of the free bill when that bill came '
          'after a change not seen', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openChanged(clock, bloc);
          await reprice(clock, bloc, free(35));

          // Act
          await reprice(clock, bloc, paid(40));

          // Assert
          expect(bloc.state.feeChange, (from: 35, to: 40));
        }, build: withA1);
      });

      test('should stay null when the area was closed after a change not '
          'seen', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openChanged(clock, bloc);
          await reprice(clock, bloc, const DeliveryClosed(areaId: 'a1'));

          // Act
          await reprice(clock, bloc, paid(40));

          // Assert
          expect(bloc.state.feeChange, isNull);
        }, build: withA1);
      });

      test('should go when the fee changes back before it is seen', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openChanged(clock, bloc);

          // Act
          await reprice(clock, bloc, paid(25));

          // Assert
          expect(bloc.state.feeChange, isNull);
        }, build: withA1);
      });

      test('should keep the first fee when the fee changes again before it is '
          'seen', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openChanged(clock, bloc);

          // Act
          await reprice(clock, bloc, paid(40));

          // Assert
          expect(bloc.state.feeChange, (from: 25, to: 40));
        }, build: withA1);
      });

      test('should be set when the server has another fee than the saved '
          'bill', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubLastBill(FullBill(preview: delivered(paid(25))));
          stubAnswer(ApiSuccess(delivered(paid(35))));

          // Act
          bloc.add(opened(cart1));
          await clock.settle();

          // Assert
          expect(states.map((state) => state.feeChange), [null, null, unseen]);
        }, build: withA1);
      });

      for (final (name, event) in <(String, CartPageEvent)>[
        ('a changed cart', changed(cart2)),
        ('the other switch position', const CartBalanceToggled(true)),
        ('another area', areaChanged('a2')),
      ]) {
        test('should stay when $name is being priced', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            await openChanged(clock, bloc);
            stubNoAnswer();

            // Act
            bloc.add(event);
            await clock.settle();

            // Assert
            expect(bloc.state.pricing, CartPricing.pricing);
            expect(bloc.state.feeChange, unseen);
          }, build: withA1);
        });
      }

      test('should stay when the bill of a changed cart has the same '
          'fee', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openChanged(clock, bloc);

          // Act
          bloc.add(changed(cart2));
          await clock.elapse(debounce);

          // Assert
          expect(bloc.state.pricing, CartPricing.ready);
          expect(bloc.state.feeChange, unseen);
        }, build: withA1);
      });

      test('should stay when the saved bill of a changed cart is '
          'local', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openChanged(clock, bloc);
          stubLastBill(localBill);
          stubNoAnswer();

          // Act
          bloc.add(opened(cart2));
          await clock.settle();

          // Assert
          expect(bloc.state.statuses, localBill.unavailable);
          expect(bloc.state.feeChange, unseen);
        }, build: withA1);
      });

      test('should stay when the server fails', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openChanged(clock, bloc);
          stubAnswer(const ApiFailure(ServerFailure()));

          // Act
          bloc.add(areaChanged('a2'));
          await clock.settle();

          // Assert
          expect(bloc.state.pricing, CartPricing.failed);
          expect(bloc.state.feeChange, unseen);
        }, build: withA1);
      });

      test('should start from the last full bill when a pricing failed after '
          'it', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openWith(clock, bloc, paid(25));
          stubAnswer(const ApiFailure(ServerFailure()));
          bloc.add(areaChanged('a1'));
          await clock.settle();

          // Act
          await reprice(clock, bloc, paid(35));

          // Assert
          expect(bloc.state.feeChange, unseen);
        }, build: withA1);
      });

      test('should stay when the checkout is tapped', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openChanged(clock, bloc);

          // Act
          bloc.add(const CartCheckoutTapped());
          await clock.settle();

          // Assert
          expect(bloc.state.outcome, isNotNull);
          expect(bloc.state.feeChange, unseen);
        }, build: withA1);
      });

      for (final (name, event) in <(String, CartPageEvent)>[
        ('the cart is emptied', changed(Cart.empty)),
        ('the account changes', const CartPageAccountChanged(uid: 'u2')),
        ('another account opens an equal cart', opened(cart1, account: 'u2')),
        ('there is no account', changed(cart1, account: null)),
      ]) {
        test('should go when $name', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            await openChanged(clock, bloc);

            // Act
            bloc.add(event);
            await clock.settle();

            // Assert
            expect(bloc.state.feeChange, isNull);
          }, build: withA1);
        });
      }

      test('should be null when the first bill of another account has another '
          'fee', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          await openWith(clock, bloc, paid(25));
          stubAnswer(ApiSuccess(delivered(paid(35))));

          // Act
          bloc
            ..add(areaChanged('a1', account: 'u2'))
            ..add(opened(cart1, account: 'u2'));
          await clock.settle();

          // Assert
          expect(bloc.state, readyState(cart1, delivered(paid(35))));
        }, build: withA1);
      });

      test('should let the checkout open when a small cart has an '
          'area', () async {
        await onFakeClock((clock, bloc, states) async {
          // Arrange
          stubAnswer(ApiSuccess(delivered(paid(25))));
          bloc.add(opened(Cart(lines: [feteer])));
          await clock.settle();

          // Act
          bloc.add(const CartCheckoutTapped());
          await clock.settle();

          // Assert
          expect(bloc.state.outcome?.result, CheckoutResult.open);
        }, build: withA1);
      });

      group('CartFeeChangeSeen', () {
        /// The change of [openChanged] was told.
        Future<void> openSeen(_FakeClock clock, CartPageBloc bloc) async {
          await openChanged(clock, bloc);
          bloc.add(const CartFeeChangeSeen());
          await clock.settle();
        }

        test('should clear only the change when it is added', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            await openChanged(clock, bloc);
            states.clear();

            // Act
            bloc.add(const CartFeeChangeSeen());
            await clock.settle();

            // Assert
            expect(states, [readyState(cart1, delivered(paid(35)))]);
            expect(bloc.state.answer?.delivery, paid(35));
          }, build: withA1);
        });

        test('should leave no change when the cart opens again on the seen '
            'bill', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            await openSeen(clock, bloc);
            states.clear();

            // Act
            bloc.add(opened(cart1));
            await clock.settle();

            // Assert
            expect(states, isEmpty);
            expect(bloc.state.feeChange, isNull);
            expect(bloc.state.pricing, CartPricing.ready);
          }, build: withA1);
        });

        test('should start from the seen fee when the fee changes '
            'again', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            await openSeen(clock, bloc);

            // Act
            await reprice(clock, bloc, paid(40));

            // Assert
            expect(bloc.state.feeChange, (from: 35, to: 40));
          }, build: withA1);
        });

        test('should not end the pricing that runs when it is added', () async {
          await onFakeClock((clock, bloc, states) async {
            // Arrange
            await openChanged(clock, bloc);
            final answer = Completer<ApiResult<CartPreview>>();
            when(() => mockPreviewCart(any())).thenAnswer((_) => answer.future);
            bloc.add(changed(cart2));
            await clock.elapse(debounce);
            clearInteractions(mockPreviewCart);

            // Act
            bloc.add(const CartFeeChangeSeen());
            await clock.settle();
            answer.complete(ApiSuccess(delivered(paid(35))));
            await clock.settle();

            // Assert
            expect(bloc.state, readyState(cart2, delivered(paid(35))));
            verifyNever(() => mockPreviewCart(any()));
          }, build: withA1);
        });
      });
    });

    group('nothingToOrder', () {
      CartPageState stateWith(Cart cart, Map<String, LineStatus> statuses) =>
          CartPageState(cart: cart, statuses: statuses);

      test('should be true when every line is out or removed', () {
        // Arrange
        final state = stateWith(cart1, {
          pizza(1).key: const LineRemoved(),
          feteer.key: const LineMealPartOut(unitPrice: 80, outItemId: 'i3'),
        });

        // Act & Assert
        expect(state.nothingToOrder, isTrue);
      });

      test('should be false when one line is billed', () {
        // Arrange
        final state = stateWith(cart1, bothStatuses);

        // Act & Assert
        expect(state.nothingToOrder, isFalse);
      });

      test('should be false when a line has no status yet', () {
        // Arrange
        final state = stateWith(cart1, {feteer.key: soldOut});

        // Act & Assert
        expect(state.nothingToOrder, isFalse);
      });

      test('should be false when the cart is empty', () {
        // Arrange
        const state = CartPageState();

        // Act & Assert
        expect(state.nothingToOrder, isFalse);
      });
    });

    blocTest<CartPageBloc, CartPageState>(
      'should emit nothing when it is closed while pricing',
      build: buildBloc,
      act: (bloc) async {
        final answer = stubSlowPreview(cart1);
        bloc.add(opened(cart1));
        await bloc.stream.first;
        await bloc.close();
        answer.complete(ApiSuccess(preview1));
      },
      expect: () => [pricingState(cart1)],
    );
  });
}
