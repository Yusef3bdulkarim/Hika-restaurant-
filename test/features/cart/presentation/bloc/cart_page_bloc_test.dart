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
    freeDelivery: freeDelivery,
    balance: null,
    points: null,
    deliveryFee: null,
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

  ({String uid, Cart cart, bool useBalance}) request(
    Cart cart, {
    String account = uid,
  }) => (uid: account, cart: cart, useBalance: false);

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

  CartPageBloc buildBloc() => CartPageBloc(mockPreviewCart, mockLoadLastBill);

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
    body,
  ) async {
    final clock = _FakeClock();
    final bloc = clock.run(buildBloc);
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
        'should keep its bill on the screen when the same cart opens again',
        setUp: () => stubPreview(cart1, ApiSuccess(preview1)),
        build: buildBloc,
        act: (bloc) async {
          bloc.add(opened(cart1));
          await bloc.stream.firstWhere((s) => s.pricing == CartPricing.ready);
          bloc.add(opened(cart1));
        },
        skip: 2,
        expect: () => [
          pricingState(cart1, bill: fullBill1),
          readyState(cart1, preview1),
        ],
        verify: (_) => verify(() => mockPreviewCart(request(cart1))).called(2),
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
          bloc.add(opened(cart1, account: 'u2'));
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
            bloc.add(opened(cart1));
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
          bloc.add(toU2);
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
          bloc.add(opened(cart1));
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
          expect(states, hasLength(5));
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
