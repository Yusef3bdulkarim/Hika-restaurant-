import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_options.dart';
import 'package:hika_app/features/checkout/domain/entities/order_request.dart';
import 'package:hika_app/features/checkout/domain/entities/place_order_result.dart';
import 'package:hika_app/features/checkout/domain/entities/sent_order.dart';
import 'package:hika_app/features/checkout/domain/usecases/forget_sent_order.dart';
import 'package:hika_app/features/checkout/domain/usecases/order_id_for.dart';
import 'package:hika_app/features/checkout/domain/usecases/place_order.dart';
import 'package:hika_app/features/checkout/domain/utils/build_order_request.dart';
import 'package:hika_app/features/checkout/presentation/bloc/order_send_bloc.dart';
import 'package:hika_app/features/orders/domain/entities/order.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:mocktail/mocktail.dart';

class _MockOrderIdFor extends Mock implements OrderIdFor {}

class _MockPlaceOrder extends Mock implements PlaceOrder {}

class _MockForgetSentOrder extends Mock implements ForgetSentOrder {}

typedef _PlaceParams = ({String uid, OrderRequest request, Cart cart});

const _uid = 'u1';
const _otherUid = 'u2';

final _pizza = ItemLine(itemId: 'pizza', name: 'بيتزا', qty: 2, unitPrice: 170);
final _cart = Cart(lines: [_pizza]);
final _preview = CartPreview(
  lines: {_pizza.key: const LineOk(unitPrice: 170)},
  subtotal: 340,
  code: null,
  freeDelivery: null,
  balance: null,
  points: null,
  deliveryFee: 25,
  delivery: null,
  savings: 0,
  total: 365,
);
const _draft = CheckoutDraft(
  method: CheckoutMethod.delivery,
  place: AddressPlace(addressId: 'home', areaId: 'city-a'),
  time: AsapChoice(),
  phone: '01012345678',
  payment: PaymentMethod.cash,
);
final _options = CheckoutOptions(
  place: PlaceState.ok,
  asap: const AsapOk(minutes: 45, transfer: true),
  days: const [],
  transfers: const [],
);

const _placed = OrderPlaced(number: 1024, status: OrderStatus.received);
final _changed = OrderChanged(preview: _preview, time: null, transferOff: null);
const _refused = OrderRefused(UnderMaintenance());

OrderRequest _requestWith(String id) => buildOrderRequest(
  id: id,
  cart: _cart,
  preview: _preview,
  draft: _draft,
  options: _options,
);

OrderSendRequested _requested({
  String uid = _uid,
  CheckoutDraft draft = _draft,
}) => OrderSendRequested(
  uid: uid,
  cart: _cart,
  preview: _preview,
  draft: draft,
  options: _options,
);

OrderSendArrived _arrived(String id, {bool isWatched = true}) =>
    OrderSendArrived(
      sent: SentOrder(id: id, cart: _cart),
      number: 1024,
      isWatched: isWatched,
    );

/// Lets the queued use case answers run.
Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late _MockOrderIdFor orderIdFor;
  late _MockPlaceOrder placeOrder;
  late _MockForgetSentOrder forgetSentOrder;

  setUpAll(() {
    registerFallbackValue((
      uid: _uid,
      request: _requestWith('fallback'),
      cart: _cart,
    ));
  });

  setUp(() {
    orderIdFor = _MockOrderIdFor();
    placeOrder = _MockPlaceOrder();
    forgetSentOrder = _MockForgetSentOrder();
    when(() => orderIdFor(any()))
        .thenAnswer((_) async => const ApiSuccess('o1'));
    when(() => placeOrder(any()))
        .thenAnswer((_) async => const ApiSuccess(_placed));
    when(() => forgetSentOrder(any()))
        .thenAnswer((_) async => const ApiSuccess(null));
  });

  OrderSendBloc build() =>
      OrderSendBloc(orderIdFor, placeOrder, forgetSentOrder);

  /// The ids of the requests sent, in order.
  List<String> sentIds() => [
    for (final params in verify(() => placeOrder(captureAny())).captured)
      (params as _PlaceParams).request.id,
  ];

  /// [OrderIdFor] gives the next of [ids] at each call.
  void stubIds(List<String> ids) {
    final queue = [...ids];
    when(() => orderIdFor(any()))
        .thenAnswer((_) async => ApiSuccess(queue.removeAt(0)));
  }

  group('OrderSendBloc', () {
    test('should start idle', () {
      // Arrange
      final bloc = build();

      // Act
      final state = bloc.state;

      // Assert
      expect(state, const OrderSendIdle());
      unawaited(bloc.close());
    });
  });

  group('OrderSendRequested', () {
    blocTest<OrderSendBloc, OrderSendState>(
      'should emit arrived with the number when the order is placed',
      build: build,
      act: (bloc) => bloc.add(_requested()),
      expect: () => [const OrderSending(), _arrived('o1')],
      verify: (_) {
        verify(
          () =>
              placeOrder((uid: _uid, request: _requestWith('o1'), cart: _cart)),
        ).called(1);
      },
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit changed with the request and the answer when something '
      'changed',
      setUp: () =>
          when(() => placeOrder(any()))
              .thenAnswer((_) async => ApiSuccess(_changed)),
      build: build,
      act: (bloc) => bloc.add(_requested()),
      expect: () => [
        const OrderSending(),
        OrderSendChanged(request: _requestWith('o1'), answer: _changed, seq: 1),
      ],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit refused with the refusal when the server refuses',
      setUp: () =>
          when(() => placeOrder(any()))
              .thenAnswer((_) async => const ApiSuccess(_refused)),
      build: build,
      act: (bloc) => bloc.add(_requested()),
      expect: () => [
        const OrderSending(),
        const OrderSendRefused(refusal: UnderMaintenance(), seq: 1),
      ],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit unknown when the answer is unsure',
      setUp: () =>
          when(() => placeOrder(any()))
              .thenAnswer((_) async => const ApiSuccess(OrderUnsure())),
      build: build,
      act: (bloc) => bloc.add(_requested()),
      expect: () => [const OrderSending(), const OrderSendUnknown()],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit rejected failed when the order was surely not made',
      setUp: () =>
          when(() => placeOrder(any()))
              .thenAnswer((_) async => const ApiFailure(PermissionFailure())),
      build: build,
      act: (bloc) => bloc.add(_requested()),
      expect: () => [
        const OrderSending(),
        const OrderSendRejected(reason: OrderRejection.failed, seq: 1),
      ],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit rejected offline and touch nothing when known offline',
      build: build,
      act: (bloc) => bloc
        ..add(const OrderSendOnlineChanged(false))
        ..add(_requested()),
      expect: () => [
        const OrderSendRejected(reason: OrderRejection.offline, seq: 1),
      ],
      verify: (_) {
        verifyNever(() => orderIdFor(any()));
        verifyNever(() => placeOrder(any()));
        verifyNever(() => forgetSentOrder(any()));
      },
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should send when the connection is back',
      build: build,
      act: (bloc) async {
        bloc
          ..add(const OrderSendOnlineChanged(false))
          ..add(const OrderSendOnlineChanged(true));
        await _settle();
        bloc.add(_requested());
      },
      expect: () => [const OrderSending(), _arrived('o1')],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit two states when the same rejection comes twice',
      build: build,
      act: (bloc) async {
        bloc.add(const OrderSendOnlineChanged(false));
        await _settle();
        bloc.add(_requested());
        await _settle();
        bloc.add(_requested());
      },
      expect: () => [
        const OrderSendRejected(reason: OrderRejection.offline, seq: 1),
        const OrderSendRejected(reason: OrderRejection.offline, seq: 2),
      ],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit two states when the same change comes twice',
      setUp: () =>
          when(() => placeOrder(any()))
              .thenAnswer((_) async => ApiSuccess(_changed)),
      build: build,
      act: (bloc) async {
        bloc.add(_requested());
        await _settle();
        bloc.add(_requested());
      },
      expect: () => [
        const OrderSending(),
        OrderSendChanged(request: _requestWith('o1'), answer: _changed, seq: 1),
        const OrderSending(),
        OrderSendChanged(request: _requestWith('o1'), answer: _changed, seq: 2),
      ],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should send once when the button is tapped twice',
      setUp: () {
        final answer = Completer<ApiResult<PlaceOrderResult>>();
        when(() => placeOrder(any())).thenAnswer((_) => answer.future);
        addTearDown(() {
          if (!answer.isCompleted) answer.complete(const ApiSuccess(_placed));
        });
      },
      build: build,
      act: (bloc) async {
        bloc.add(_requested());
        await _settle();
        bloc.add(_requested());
        await _settle();
      },
      expect: () => [const OrderSending()],
      verify: (_) => verify(() => placeOrder(any())).called(1),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit rejected failed and send nothing when no id can be made',
      setUp: () =>
          when(() => orderIdFor(any()))
              .thenAnswer((_) async => const ApiFailure(CacheFailure())),
      build: build,
      act: (bloc) => bloc.add(_requested()),
      expect: () => [
        const OrderSending(),
        const OrderSendRejected(reason: OrderRejection.failed, seq: 1),
      ],
      verify: (_) => verifyNever(() => placeOrder(any())),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should report the error and send nothing when the draft cannot be '
      'confirmed',
      build: build,
      act: (bloc) => bloc.add(_requested(draft: _draft.copyWith(phone: null))),
      expect: () => [
        const OrderSending(),
        const OrderSendRejected(reason: OrderRejection.failed, seq: 1),
      ],
      errors: () => [isA<ArgumentError>()],
      verify: (_) => verifyNever(() => placeOrder(any())),
    );
  });

  group('OrderSendRequested and the account', () {
    late Completer<ApiResult<PlaceOrderResult>> answer;

    setUp(() {
      answer = Completer<ApiResult<PlaceOrderResult>>();
      when(() => placeOrder(any())).thenAnswer((_) => answer.future);
    });

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit idle and ignore the late answer when the account changed '
      'during the call',
      build: build,
      act: (bloc) async {
        bloc
          ..add(const OrderSendAccountChanged(_uid))
          ..add(_requested());
        await _settle();
        bloc.add(const OrderSendAccountChanged(_otherUid));
        await _settle();
        answer.complete(const ApiSuccess(_placed));
        await _settle();
        bloc.add(const OrderSendSettled('o1'));
      },
      expect: () => [const OrderSending(), const OrderSendIdle()],
      verify: (_) => verifyNever(() => forgetSentOrder(any())),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit idle and ignore the late answer when the account signed '
      'out during the call',
      build: build,
      act: (bloc) async {
        bloc
          ..add(const OrderSendAccountChanged(_uid))
          ..add(_requested());
        await _settle();
        bloc.add(const OrderSendAccountChanged(null));
        await _settle();
        answer.complete(const ApiSuccess(_placed));
      },
      expect: () => [const OrderSending(), const OrderSendIdle()],
      verify: (_) => verifyNever(() => forgetSentOrder(any())),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should ignore the late answer when the account changed and came back '
      'during the call',
      build: build,
      act: (bloc) async {
        bloc
          ..add(const OrderSendAccountChanged(_uid))
          ..add(_requested());
        await _settle();
        bloc
          ..add(const OrderSendAccountChanged(null))
          ..add(const OrderSendAccountChanged(_uid));
        await _settle();
        answer.complete(const ApiSuccess(_placed));
      },
      expect: () => [const OrderSending(), const OrderSendIdle()],
    );
  });

  group('OrderSendRequested and the order id', () {
    blocTest<OrderSendBloc, OrderSendState>(
      'should send the same id again when something changed',
      setUp: () {
        stubIds(['o1', 'o2']);
        when(() => placeOrder(any()))
            .thenAnswer((_) async => ApiSuccess(_changed));
      },
      build: build,
      act: (bloc) async {
        bloc.add(_requested());
        await _settle();
        bloc.add(_requested());
      },
      verify: (_) {
        expect(sentIds(), ['o1', 'o1']);
        verify(() => orderIdFor(_uid)).called(1);
      },
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should send the same id again when the server refused',
      setUp: () {
        stubIds(['o1', 'o2']);
        when(() => placeOrder(any()))
            .thenAnswer((_) async => const ApiSuccess(_refused));
      },
      build: build,
      act: (bloc) async {
        bloc.add(_requested());
        await _settle();
        bloc.add(_requested());
      },
      verify: (_) => expect(sentIds(), ['o1', 'o1']),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should send the same id again when the order was surely not made',
      setUp: () {
        stubIds(['o1', 'o2']);
        when(() => placeOrder(any()))
            .thenAnswer((_) async => const ApiFailure(ServerFailure()));
      },
      build: build,
      act: (bloc) async {
        bloc.add(_requested());
        await _settle();
        bloc.add(_requested());
      },
      verify: (_) => expect(sentIds(), ['o1', 'o1']),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should send a new id when the arrived order was settled',
      setUp: () => stubIds(['o1', 'o2']),
      build: build,
      act: (bloc) async {
        bloc.add(_requested());
        await _settle();
        bloc.add(const OrderSendSettled('o1'));
        await _settle();
        bloc.add(_requested());
      },
      expect: () => [
        const OrderSending(),
        _arrived('o1'),
        const OrderSendIdle(),
        const OrderSending(),
        _arrived('o2'),
      ],
      verify: (_) => expect(sentIds(), ['o1', 'o2']),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should ask a new id when another account sends',
      setUp: () {
        stubIds(['o1', 'o2']);
        when(() => placeOrder(any()))
            .thenAnswer((_) async => ApiSuccess(_changed));
      },
      build: build,
      act: (bloc) async {
        bloc.add(_requested());
        await _settle();
        bloc.add(_requested(uid: _otherUid));
      },
      verify: (_) {
        expect(sentIds(), ['o1', 'o2']);
        verify(() => orderIdFor(_otherUid)).called(1);
      },
    );
  });

  group('OrderSendSettled', () {
    blocTest<OrderSendBloc, OrderSendState>(
      'should forget the order and emit idle when its cart was handled',
      build: build,
      act: (bloc) async {
        bloc.add(_requested());
        await _settle();
        bloc.add(const OrderSendSettled('o1'));
      },
      expect: () => [
        const OrderSending(),
        _arrived('o1'),
        const OrderSendIdle(),
      ],
      verify: (_) => verify(() => forgetSentOrder(_uid)).called(1),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should forget nothing when the id is of another order',
      build: build,
      act: (bloc) async {
        bloc.add(_requested());
        await _settle();
        bloc.add(const OrderSendSettled('other'));
      },
      expect: () => [const OrderSending(), _arrived('o1')],
      verify: (_) => verifyNever(() => forgetSentOrder(any())),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should forget nothing when no order arrived',
      setUp: () =>
          when(() => placeOrder(any()))
              .thenAnswer((_) async => ApiSuccess(_changed)),
      build: build,
      act: (bloc) async {
        bloc.add(_requested());
        await _settle();
        bloc.add(const OrderSendSettled('o1'));
      },
      verify: (_) => verifyNever(() => forgetSentOrder(any())),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should forget nothing when the account changed after the order arrived',
      build: build,
      act: (bloc) async {
        bloc.add(_requested());
        await _settle();
        bloc.add(const OrderSendAccountChanged(_otherUid));
        await _settle();
        bloc.add(const OrderSendSettled('o1'));
      },
      expect: () => [
        const OrderSending(),
        _arrived('o1'),
        const OrderSendIdle(),
      ],
      verify: (_) => verifyNever(() => forgetSentOrder(any())),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should show no error when the order cannot be forgotten',
      setUp: () =>
          when(() => forgetSentOrder(any()))
              .thenAnswer((_) async => const ApiFailure(CacheFailure())),
      build: build,
      act: (bloc) async {
        bloc.add(_requested());
        await _settle();
        bloc.add(const OrderSendSettled('o1'));
      },
      expect: () => [
        const OrderSending(),
        _arrived('o1'),
        const OrderSendIdle(),
      ],
      errors: () => <Object>[],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should forget the order first at the next tap when it could not be '
      'forgotten',
      setUp: () {
        stubIds(['o1', 'o2']);
        var calls = 0;
        when(() => forgetSentOrder(any())).thenAnswer(
          (_) async => calls++ == 0
              ? const ApiFailure(CacheFailure())
              : const ApiSuccess(null),
        );
      },
      build: build,
      act: (bloc) async {
        bloc.add(_requested());
        await _settle();
        bloc.add(const OrderSendSettled('o1'));
        await _settle();
        bloc.add(_requested());
      },
      verify: (_) {
        verify(() => forgetSentOrder(_uid)).called(2);
        expect(sentIds(), ['o1', 'o2']);
      },
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit rejected failed and send nothing when the arrived order '
      'still cannot be forgotten',
      setUp: () =>
          when(() => forgetSentOrder(any()))
              .thenAnswer((_) async => const ApiFailure(CacheFailure())),
      build: build,
      act: (bloc) async {
        bloc.add(_requested());
        await _settle();
        bloc.add(const OrderSendSettled('o1'));
        await _settle();
        bloc.add(_requested());
      },
      skip: 3,
      expect: () => [
        const OrderSending(),
        const OrderSendRejected(reason: OrderRejection.failed, seq: 1),
      ],
      verify: (_) => verify(() => placeOrder(any())).called(1),
    );
  });

  group('OrderSendAccountChanged', () {
    blocTest<OrderSendBloc, OrderSendState>(
      'should emit nothing when the same account is loaded again',
      build: build,
      act: (bloc) async {
        bloc.add(_requested());
        await _settle();
        bloc.add(const OrderSendAccountChanged(_uid));
      },
      expect: () => [const OrderSending(), _arrived('o1')],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit nothing when the first account is loaded',
      build: build,
      act: (bloc) => bloc.add(const OrderSendAccountChanged(_uid)),
      expect: () => <OrderSendState>[],
    );
  });

  group('OrderSendLeft', () {
    blocTest<OrderSendBloc, OrderSendState>(
      'should emit arrived not watched when the page left before the answer',
      build: build,
      act: (bloc) async {
        final answer = Completer<ApiResult<PlaceOrderResult>>();
        when(() => placeOrder(any())).thenAnswer((_) => answer.future);
        bloc.add(_requested());
        await _settle();
        bloc.add(const OrderSendLeft());
        await _settle();
        answer.complete(const ApiSuccess(_placed));
      },
      expect: () => [const OrderSending(), _arrived('o1', isWatched: false)],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should watch the next order when the page left before an earlier one',
      setUp: () =>
          when(() => placeOrder(any()))
              .thenAnswer((_) async => ApiSuccess(_changed)),
      build: build,
      act: (bloc) async {
        bloc
          ..add(const OrderSendLeft())
          ..add(_requested());
        await _settle();
        when(() => placeOrder(any()))
            .thenAnswer((_) async => const ApiSuccess(_placed));
        bloc.add(_requested());
      },
      skip: 2,
      expect: () => [const OrderSending(), _arrived('o1')],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should keep an arrived order watched when the page leaves after it',
      build: build,
      act: (bloc) async {
        bloc.add(_requested());
        await _settle();
        bloc.add(const OrderSendLeft());
      },
      expect: () => [const OrderSending(), _arrived('o1')],
    );
  });

  group('OrderSendDismissed', () {
    blocTest<OrderSendBloc, OrderSendState>(
      'should emit idle when a rejection is shown',
      build: build,
      seed: () =>
          const OrderSendRejected(reason: OrderRejection.failed, seq: 1),
      act: (bloc) => bloc.add(const OrderSendDismissed()),
      expect: () => [const OrderSendIdle()],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit idle when a change is shown',
      build: build,
      seed: () => OrderSendChanged(
        request: _requestWith('o1'),
        answer: _changed,
        seq: 1,
      ),
      act: (bloc) => bloc.add(const OrderSendDismissed()),
      expect: () => [const OrderSendIdle()],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit idle when a refusal is shown',
      build: build,
      seed: () => const OrderSendRefused(refusal: AddressGone(), seq: 1),
      act: (bloc) => bloc.add(const OrderSendDismissed()),
      expect: () => [const OrderSendIdle()],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit idle when a missing order is shown',
      build: build,
      seed: () => const OrderSendMissing(isWatched: true),
      act: (bloc) => bloc.add(const OrderSendDismissed()),
      expect: () => [const OrderSendIdle()],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit nothing when the order is on its way',
      build: build,
      seed: () => const OrderSending(),
      act: (bloc) => bloc.add(const OrderSendDismissed()),
      expect: () => <OrderSendState>[],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit nothing when the order arrived',
      build: build,
      seed: () => _arrived('o1'),
      act: (bloc) => bloc.add(const OrderSendDismissed()),
      expect: () => <OrderSendState>[],
    );
  });
}
