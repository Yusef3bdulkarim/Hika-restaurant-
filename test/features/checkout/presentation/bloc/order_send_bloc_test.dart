import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:fake_async/fake_async.dart';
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
import 'package:hika_app/features/checkout/domain/usecases/check_sent_order.dart';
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

class _MockCheckSentOrder extends Mock implements CheckSentOrder {}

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
const _unsure = OrderUnsure();

final _there = ApiSuccess<SentOrderCheck>(
  SentOrderArrived(id: 'o1', cart: _cart),
);
const _notThere = ApiSuccess<SentOrderCheck>(SentOrderNotThere(id: 'o1'));
const _nothingKept = ApiSuccess<SentOrderCheck>(NothingSent());
const _noConnection = ApiFailure<SentOrderCheck>(NetworkFailure());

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

/// The order [id] placed, a cash one unless [isTransfer] says.
OrderSendArrived _arrived(
  String id, {
  bool isWatched = true,
  bool? isTransfer = false,
}) => OrderSendArrived(
  sent: SentOrder(id: id, cart: _cart),
  number: 1024,
  isWatched: isWatched,
  isTransfer: isTransfer,
);

/// The order found by a check: its number is not known, nor its payment
/// unless it was sent in this run ([isTransfer]).
OrderSendArrived _found(String id, {bool isWatched = true, bool? isTransfer}) =>
    OrderSendArrived(
      sent: SentOrder(id: id, cart: _cart),
      number: null,
      isWatched: isWatched,
      isTransfer: isTransfer,
    );

final _transferDraft = _draft.copyWith(payment: PaymentMethod.vodafoneCash);
final _transferOptions = CheckoutOptions(
  place: PlaceState.ok,
  asap: const AsapOk(minutes: 45, transfer: true),
  days: const [],
  transfers: const [PaymentMethod.vodafoneCash],
);

/// A tap on «متابعة إلى التحويل», or on «تأكيد الطلب» with [draft].
OrderSendRequested _transferRequested({CheckoutDraft? draft}) =>
    OrderSendRequested(
      uid: _uid,
      cart: _cart,
      preview: _preview,
      draft: draft ?? _transferDraft,
      options: _transferOptions,
    );

/// [value] after [delay], in fake time.
Future<ApiResult<PlaceOrderResult>> _answerAfter(
  Duration delay,
  ApiResult<PlaceOrderResult> value,
) => Future.delayed(delay, () => value);

/// Lets the queued use case answers run.
Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late _MockOrderIdFor orderIdFor;
  late _MockPlaceOrder placeOrder;
  late _MockForgetSentOrder forgetSentOrder;
  late _MockCheckSentOrder checkSentOrder;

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
    checkSentOrder = _MockCheckSentOrder();
    when(() => orderIdFor(any()))
        .thenAnswer((_) async => const ApiSuccess('o1'));
    when(() => placeOrder(any()))
        .thenAnswer((_) async => const ApiSuccess(_placed));
    when(() => forgetSentOrder(any()))
        .thenAnswer((_) async => const ApiSuccess(null));
    when(() => checkSentOrder(any())).thenAnswer((_) async => _nothingKept);
  });

  OrderSendBloc build() =>
      OrderSendBloc(orderIdFor, placeOrder, forgetSentOrder, checkSentOrder);

  /// The ids of the requests sent, in order.
  List<String> sentIds() => [
    for (final params in verify(() => placeOrder(captureAny())).captured)
      (params as _PlaceParams).request.id,
  ];

  /// [CheckSentOrder] gives the next of [answers] at each call, then the
  /// last one again.
  void stubChecks(List<ApiResult<SentOrderCheck>> answers) {
    final queue = [...answers];
    when(() => checkSentOrder(any())).thenAnswer(
      (_) async => queue.length > 1 ? queue.removeAt(0) : queue.single,
    );
  }

  /// Runs [act] on a new bloc in fake time and gives the states it emitted.
  List<OrderSendState> statesIn(
    void Function(OrderSendBloc bloc, FakeAsync time) act,
  ) {
    final states = <OrderSendState>[];
    fakeAsync((time) {
      final bloc = build()..stream.listen(states.add);
      act(bloc, time);
      time.flushMicrotasks();
      unawaited(bloc.close());
      time.flushMicrotasks();
    });
    return states;
  }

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
      'should emit checking then unknown when the answer is unsure and the '
      'check has no connection',
      setUp: () {
        when(() => placeOrder(any()))
            .thenAnswer((_) async => const ApiSuccess(_unsure));
        stubChecks([_noConnection]);
      },
      build: build,
      act: (bloc) => bloc.add(_requested()),
      expect: () => [
        const OrderSending(),
        const OrderSendChecking(),
        const OrderSendUnknown(),
      ],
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

  group('OrderSendRequested with no answer after 10 seconds', () {
    test('should check once and emit arrived when the order is found', () {
      // Arrange
      when(() => placeOrder(any())).thenAnswer(
        (_) => _answerAfter(
          const Duration(seconds: 60),
          const ApiSuccess(_unsure),
        ),
      );
      stubChecks([_there]);

      // Act
      final states = statesIn((bloc, time) {
        bloc.add(_requested());
        time.elapse(const Duration(seconds: 11));
      });

      // Assert
      expect(states, [
        const OrderSending(),
        const OrderSendChecking(),
        _found('o1', isTransfer: false),
      ]);
      verify(() => checkSentOrder(_uid)).called(1);
    });

    test('should not check when the answer comes at 9.9 seconds', () {
      // Arrange
      when(() => placeOrder(any())).thenAnswer(
        (_) => _answerAfter(
          const Duration(milliseconds: 9900),
          const ApiSuccess(_placed),
        ),
      );

      // Act
      final states = statesIn((bloc, time) {
        bloc.add(_requested());
        time.elapse(const Duration(seconds: 20));
      });

      // Assert
      expect(states, [const OrderSending(), _arrived('o1')]);
      verifyNever(() => checkSentOrder(any()));
    });

    test('should emit one arrived when placed comes after the check found '
        'the order', () {
      // Arrange
      when(() => placeOrder(any())).thenAnswer(
        (_) => _answerAfter(
          const Duration(seconds: 15),
          const ApiSuccess(_placed),
        ),
      );
      stubChecks([_there]);

      // Act
      final states = statesIn((bloc, time) {
        bloc.add(_requested());
        time.elapse(const Duration(seconds: 20));
      });

      // Assert
      expect(states, [
        const OrderSending(),
        const OrderSendChecking(),
        _found('o1', isTransfer: false),
      ]);
    });

    test('should emit changed when the change comes at 20 seconds after '
        'the check found nothing', () {
      // Arrange
      when(() => placeOrder(any())).thenAnswer(
        (_) => _answerAfter(const Duration(seconds: 20), ApiSuccess(_changed)),
      );
      stubChecks([_notThere]);

      // Act
      final states = statesIn((bloc, time) {
        bloc.add(_requested());
        time.elapse(const Duration(seconds: 21));
      });

      // Assert
      expect(states, [
        const OrderSending(),
        const OrderSendChecking(),
        OrderSendChanged(request: _requestWith('o1'), answer: _changed, seq: 1),
      ]);
    });

    test('should wait for the call when the check has no connection', () {
      // Arrange
      when(() => placeOrder(any())).thenAnswer(
        (_) => _answerAfter(
          const Duration(seconds: 30),
          const ApiSuccess(_placed),
        ),
      );
      stubChecks([_noConnection]);

      // Act
      final states = statesIn((bloc, time) {
        bloc.add(_requested());
        time.elapse(const Duration(seconds: 31));
      });

      // Assert
      expect(states, [
        const OrderSending(),
        const OrderSendChecking(),
        _arrived('o1'),
      ]);
    });

    test('should never emit missing while the call runs when the check says '
        'not there', () {
      // Arrange
      when(() => placeOrder(any())).thenAnswer(
        (_) => _answerAfter(
          const Duration(seconds: 60),
          const ApiSuccess(_unsure),
        ),
      );
      stubChecks([_notThere]);

      // Act
      final states = statesIn((bloc, time) {
        bloc.add(_requested());
        time.elapse(const Duration(seconds: 59));
      });

      // Assert
      expect(states, [const OrderSending(), const OrderSendChecking()]);
      verify(() => checkSentOrder(_uid)).called(1);
    });

    test('should check at the time it was given', () {
      // Arrange
      when(() => placeOrder(any())).thenAnswer(
        (_) => _answerAfter(
          const Duration(seconds: 60),
          const ApiSuccess(_unsure),
        ),
      );
      stubChecks([_there]);
      final states = <OrderSendState>[];

      // Act
      fakeAsync((time) {
        final bloc = OrderSendBloc(
          orderIdFor,
          placeOrder,
          forgetSentOrder,
          checkSentOrder,
          checkAfter: const Duration(seconds: 3),
        )..stream.listen(states.add);
        bloc.add(_requested());
        time.elapse(const Duration(seconds: 4));
        unawaited(bloc.close());
        time.flushMicrotasks();
      });

      // Assert
      expect(states, [
        const OrderSending(),
        const OrderSendChecking(),
        _found('o1', isTransfer: false),
      ]);
    });

    test('should emit arrived not watched when the page left while '
        'checking', () {
      // Arrange
      when(() => placeOrder(any())).thenAnswer(
        (_) => _answerAfter(
          const Duration(seconds: 20),
          const ApiSuccess(_placed),
        ),
      );
      stubChecks([_notThere]);

      // Act
      final states = statesIn((bloc, time) {
        bloc.add(_requested());
        time.elapse(const Duration(seconds: 11));
        bloc.add(const OrderSendLeft());
        time.elapse(const Duration(seconds: 10));
      });

      // Assert
      expect(states, [
        const OrderSending(),
        const OrderSendChecking(),
        _arrived('o1', isWatched: false),
      ]);
    });
  });

  group('OrderSendRequested and an unsure answer', () {
    setUp(() {
      when(() => placeOrder(any()))
          .thenAnswer((_) async => const ApiSuccess(_unsure));
    });

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit arrived when the check finds the order',
      setUp: () => stubChecks([_there]),
      build: build,
      act: (bloc) => bloc.add(_requested()),
      expect: () => [
        const OrderSending(),
        const OrderSendChecking(),
        _found('o1', isTransfer: false),
      ],
      verify: (_) => verify(() => checkSentOrder(_uid)).called(1),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit missing when the check says not there',
      setUp: () => stubChecks([_notThere]),
      build: build,
      act: (bloc) => bloc.add(_requested()),
      expect: () => [
        const OrderSending(),
        const OrderSendChecking(),
        const OrderSendMissing(isWatched: true),
      ],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit unknown when nothing is kept on the phone',
      setUp: () => stubChecks([_nothingKept]),
      build: build,
      act: (bloc) => bloc.add(_requested()),
      expect: () => [
        const OrderSending(),
        const OrderSendChecking(),
        const OrderSendUnknown(),
      ],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit missing not watched when the page left while checking',
      build: build,
      act: (bloc) async {
        final found = Completer<ApiResult<SentOrderCheck>>();
        when(() => checkSentOrder(any())).thenAnswer((_) => found.future);
        bloc.add(_requested());
        await _settle();
        bloc.add(const OrderSendLeft());
        await _settle();
        found.complete(_notThere);
      },
      expect: () => [
        const OrderSending(),
        const OrderSendChecking(),
        const OrderSendMissing(isWatched: false),
      ],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should send the same id without asking when the order is surely '
      'missing',
      setUp: () => stubChecks([_notThere]),
      build: build,
      act: (bloc) async {
        bloc.add(_requested());
        await _settle();
        when(() => placeOrder(any()))
            .thenAnswer((_) async => const ApiSuccess(_placed));
        bloc.add(_requested());
      },
      skip: 3,
      expect: () => [const OrderSending(), _arrived('o1')],
      verify: (_) {
        expect(sentIds(), ['o1', 'o1']);
        verify(() => checkSentOrder(_uid)).called(1);
      },
    );
  });

  group('OrderSendUnknown', () {
    setUp(() {
      when(() => placeOrder(any()))
          .thenAnswer((_) async => const ApiSuccess(_unsure));
    });

    /// Sends an order that ends unknown.
    Future<void> sendUnknown(OrderSendBloc bloc) async {
      bloc.add(_requested());
      await _settle();
    }

    /// The connection goes, then comes back.
    Future<void> reconnect(OrderSendBloc bloc) async {
      bloc
        ..add(const OrderSendOnlineChanged(false))
        ..add(const OrderSendOnlineChanged(true));
      await _settle();
    }

    blocTest<OrderSendBloc, OrderSendState>(
      'should check by itself and emit arrived when the connection is back',
      setUp: () => stubChecks([_noConnection, _there]),
      build: build,
      act: (bloc) async {
        await sendUnknown(bloc);
        await reconnect(bloc);
      },
      skip: 3,
      expect: () => [
        const OrderSendChecking(),
        _found('o1', isTransfer: false),
      ],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit missing when the connection is back and the order is not '
      'there',
      setUp: () => stubChecks([_noConnection, _notThere]),
      build: build,
      act: (bloc) async {
        await sendUnknown(bloc);
        await reconnect(bloc);
      },
      skip: 3,
      expect: () => [
        const OrderSendChecking(),
        const OrderSendMissing(isWatched: true),
      ],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should check once each time the connection is lost and back',
      setUp: () => stubChecks([_noConnection]),
      build: build,
      act: (bloc) async {
        await sendUnknown(bloc);
        await reconnect(bloc);
        await reconnect(bloc);
      },
      skip: 3,
      expect: () => [
        const OrderSendChecking(),
        const OrderSendUnknown(),
        const OrderSendChecking(),
        const OrderSendUnknown(),
      ],
      verify: (_) => verify(() => checkSentOrder(_uid)).called(3),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should not check when the connection was never lost',
      setUp: () => stubChecks([_noConnection]),
      build: build,
      act: (bloc) async {
        await sendUnknown(bloc);
        bloc.add(const OrderSendOnlineChanged(true));
      },
      skip: 3,
      expect: () => <OrderSendState>[],
      verify: (_) => verify(() => checkSentOrder(_uid)).called(1),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit arrived not watched when the page left before the '
      'connection is back',
      setUp: () => stubChecks([_noConnection, _there]),
      build: build,
      act: (bloc) async {
        await sendUnknown(bloc);
        bloc.add(const OrderSendLeft());
        await reconnect(bloc);
      },
      skip: 4,
      expect: () => [_found('o1', isWatched: false, isTransfer: false)],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit arrived and send nothing when a tap finds the order',
      setUp: () => stubChecks([_noConnection, _there]),
      build: build,
      act: (bloc) async {
        await sendUnknown(bloc);
        bloc.add(_requested());
      },
      skip: 3,
      expect: () => [
        const OrderSendChecking(),
        _found('o1', isTransfer: false),
      ],
      verify: (_) => verify(() => placeOrder(any())).called(1),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit unknown again and send nothing when a tap still has no '
      'connection',
      setUp: () => stubChecks([_noConnection]),
      build: build,
      act: (bloc) async {
        await sendUnknown(bloc);
        bloc.add(_requested());
      },
      skip: 3,
      expect: () => [const OrderSendChecking(), const OrderSendUnknown()],
      verify: (_) => verify(() => placeOrder(any())).called(1),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should send the same id when a tap finds the order not there',
      setUp: () => stubChecks([_noConnection, _notThere]),
      build: build,
      act: (bloc) async {
        await sendUnknown(bloc);
        when(() => placeOrder(any()))
            .thenAnswer((_) async => const ApiSuccess(_placed));
        bloc.add(_requested());
      },
      skip: 3,
      expect: () => [
        const OrderSendChecking(),
        const OrderSending(),
        _arrived('o1'),
      ],
      verify: (_) => expect(sentIds(), ['o1', 'o1']),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit rejected offline then unknown again and check nothing '
      'when a tap is known offline',
      setUp: () => stubChecks([_noConnection]),
      build: build,
      act: (bloc) async {
        await sendUnknown(bloc);
        bloc
          ..add(const OrderSendOnlineChanged(false))
          ..add(_requested());
      },
      skip: 3,
      expect: () => [
        const OrderSendRejected(reason: OrderRejection.offline, seq: 1),
        const OrderSendUnknown(),
      ],
      verify: (_) {
        verify(() => checkSentOrder(_uid)).called(1);
        verify(() => placeOrder(any())).called(1);
      },
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should check by itself when the connection is back after a tap that '
      'was known offline',
      setUp: () => stubChecks([_noConnection, _there]),
      build: build,
      act: (bloc) async {
        await sendUnknown(bloc);
        bloc
          ..add(const OrderSendOnlineChanged(false))
          ..add(_requested());
        await _settle();
        bloc.add(const OrderSendOnlineChanged(true));
      },
      skip: 5,
      expect: () => [
        const OrderSendChecking(),
        _found('o1', isTransfer: false),
      ],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should stay unknown when a choice changed',
      setUp: () => stubChecks([_noConnection]),
      build: build,
      act: (bloc) async {
        await sendUnknown(bloc);
        bloc.add(const OrderSendDismissed());
      },
      skip: 3,
      expect: () => <OrderSendState>[],
    );
  });

  group('OrderSendAccountChanged and the kept order', () {
    blocTest<OrderSendBloc, OrderSendState>(
      'should emit arrived not watched when the kept order is there',
      setUp: () => stubChecks([_there]),
      build: build,
      act: (bloc) => bloc.add(const OrderSendAccountChanged(_uid)),
      expect: () => [_found('o1', isWatched: false)],
      verify: (_) => verify(() => checkSentOrder(_uid)).called(1),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit nothing when the kept order is not there',
      setUp: () => stubChecks([_notThere]),
      build: build,
      act: (bloc) => bloc.add(const OrderSendAccountChanged(_uid)),
      expect: () => <OrderSendState>[],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit nothing when the check has no connection',
      setUp: () => stubChecks([_noConnection]),
      build: build,
      act: (bloc) => bloc.add(const OrderSendAccountChanged(_uid)),
      expect: () => <OrderSendState>[],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should check nothing when no account is loaded',
      build: build,
      act: (bloc) async {
        bloc.add(const OrderSendAccountChanged(_uid));
        await _settle();
        bloc.add(const OrderSendAccountChanged(null));
      },
      verify: (_) => verify(() => checkSentOrder(any())).called(1),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should ask nothing more when nothing is kept',
      setUp: () => stubChecks([_nothingKept]),
      build: build,
      act: (bloc) async {
        bloc.add(const OrderSendAccountChanged(_uid));
        await _settle();
        bloc
          ..add(const OrderSendOnlineChanged(false))
          ..add(const OrderSendOnlineChanged(true));
        await _settle();
        bloc.add(_requested());
      },
      expect: () => [const OrderSending(), _arrived('o1')],
      verify: (_) => verify(() => checkSentOrder(_uid)).called(1),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should not ask again when the kept order is surely not there',
      setUp: () => stubChecks([_notThere]),
      build: build,
      act: (bloc) async {
        bloc.add(const OrderSendAccountChanged(_uid));
        await _settle();
        bloc
          ..add(const OrderSendOnlineChanged(false))
          ..add(const OrderSendOnlineChanged(true));
        await _settle();
        bloc.add(_requested());
      },
      expect: () => [const OrderSending(), _arrived('o1')],
      verify: (_) => verify(() => checkSentOrder(_uid)).called(1),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should check without a word when the connection is back after the '
      'check had none',
      setUp: () => stubChecks([_noConnection, _there]),
      build: build,
      act: (bloc) async {
        bloc.add(const OrderSendAccountChanged(_uid));
        await _settle();
        bloc
          ..add(const OrderSendOnlineChanged(false))
          ..add(const OrderSendOnlineChanged(true));
      },
      expect: () => [_found('o1', isWatched: false)],
      verify: (_) => verify(() => checkSentOrder(_uid)).called(2),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit nothing when the connection is back and the kept order is '
      'not there',
      setUp: () => stubChecks([_noConnection, _notThere]),
      build: build,
      act: (bloc) async {
        bloc.add(const OrderSendAccountChanged(_uid));
        await _settle();
        bloc
          ..add(const OrderSendOnlineChanged(false))
          ..add(const OrderSendOnlineChanged(true));
      },
      expect: () => <OrderSendState>[],
      verify: (_) => verify(() => checkSentOrder(_uid)).called(2),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should check first and send when the next tap finds the kept order not '
      'there',
      setUp: () => stubChecks([_noConnection, _notThere]),
      build: build,
      act: (bloc) async {
        bloc.add(const OrderSendAccountChanged(_uid));
        await _settle();
        bloc.add(_requested());
      },
      expect: () => [
        const OrderSendChecking(),
        const OrderSending(),
        _arrived('o1'),
      ],
      verify: (_) => verify(() => checkSentOrder(_uid)).called(2),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit arrived watched and send nothing when the next tap finds '
      'the kept order',
      setUp: () => stubChecks([_noConnection, _there]),
      build: build,
      act: (bloc) async {
        bloc.add(const OrderSendAccountChanged(_uid));
        await _settle();
        bloc.add(_requested());
      },
      expect: () => [const OrderSendChecking(), _found('o1')],
      verify: (_) => verifyNever(() => placeOrder(any())),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit rejected offline only when a tap is known offline after '
      'the check had none',
      setUp: () => stubChecks([_noConnection]),
      build: build,
      act: (bloc) async {
        bloc.add(const OrderSendAccountChanged(_uid));
        await _settle();
        bloc
          ..add(const OrderSendOnlineChanged(false))
          ..add(_requested());
      },
      expect: () => [
        const OrderSendRejected(reason: OrderRejection.offline, seq: 1),
      ],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit one arrived and send nothing when a tap comes during the '
      'check',
      build: build,
      act: (bloc) async {
        final found = Completer<ApiResult<SentOrderCheck>>();
        when(() => checkSentOrder(any())).thenAnswer((_) => found.future);
        bloc.add(const OrderSendAccountChanged(_uid));
        await _settle();
        bloc.add(_requested());
        await _settle();
        found.complete(_there);
      },
      expect: () => [const OrderSending(), _found('o1')],
      verify: (_) {
        verify(() => checkSentOrder(_uid)).called(1);
        verifyNever(() => placeOrder(any()));
      },
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should check once when the connection is back during the check of a '
      'tap',
      build: build,
      act: (bloc) async {
        stubChecks([_noConnection]);
        bloc.add(const OrderSendAccountChanged(_uid));
        await _settle();
        final found = Completer<ApiResult<SentOrderCheck>>();
        when(() => checkSentOrder(any())).thenAnswer((_) => found.future);
        bloc.add(_requested());
        await _settle();
        bloc
          ..add(const OrderSendOnlineChanged(false))
          ..add(const OrderSendOnlineChanged(true));
        await _settle();
        found.complete(_notThere);
      },
      verify: (_) {
        verify(() => checkSentOrder(_uid)).called(2);
        expect(sentIds(), ['o1']);
      },
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should ignore the check of an account that changed during it',
      build: build,
      act: (bloc) async {
        final found = Completer<ApiResult<SentOrderCheck>>();
        when(() => checkSentOrder(_uid)).thenAnswer((_) => found.future);
        bloc.add(const OrderSendAccountChanged(_uid));
        await _settle();
        bloc.add(const OrderSendAccountChanged(_otherUid));
        await _settle();
        found.complete(_there);
      },
      expect: () => <OrderSendState>[],
    );
  });

  group('a connection back during a run', () {
    /// [CheckSentOrder] waits for [first] at its first call, then gives
    /// [then].
    void stubFirstCheck(
      Completer<ApiResult<SentOrderCheck>> first,
      ApiResult<SentOrderCheck> then,
    ) {
      var calls = 0;
      when(() => checkSentOrder(any()))
          .thenAnswer((_) => calls++ == 0 ? first.future : Future.value(then));
    }

    /// The connection goes, then comes back.
    void reconnect(OrderSendBloc bloc) => bloc
      ..add(const OrderSendOnlineChanged(false))
      ..add(const OrderSendOnlineChanged(true));

    blocTest<OrderSendBloc, OrderSendState>(
      'should check once more when the connection came back during the '
      'check of an unsure answer',
      setUp: () =>
          when(() => placeOrder(any()))
              .thenAnswer((_) async => const ApiSuccess(_unsure)),
      build: build,
      act: (bloc) async {
        final first = Completer<ApiResult<SentOrderCheck>>();
        stubFirstCheck(first, _there);
        bloc.add(_requested());
        await _settle();
        reconnect(bloc);
        await _settle();
        first.complete(_noConnection);
        await _settle();
      },
      expect: () => [
        const OrderSending(),
        const OrderSendChecking(),
        const OrderSendUnknown(),
        const OrderSendChecking(),
        _found('o1', isTransfer: false),
      ],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should check only once more when the check after the connection '
      'came back fails too',
      setUp: () =>
          when(() => placeOrder(any()))
              .thenAnswer((_) async => const ApiSuccess(_unsure)),
      build: build,
      act: (bloc) async {
        final first = Completer<ApiResult<SentOrderCheck>>();
        stubFirstCheck(first, _noConnection);
        bloc.add(_requested());
        await _settle();
        reconnect(bloc);
        await _settle();
        first.complete(_noConnection);
        await _settle();
      },
      expect: () => [
        const OrderSending(),
        const OrderSendChecking(),
        const OrderSendUnknown(),
        const OrderSendChecking(),
        const OrderSendUnknown(),
      ],
      verify: (_) => verify(() => checkSentOrder(_uid)).called(2),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should check nothing more when the connection came back during a tap '
      'that ended with an answer',
      build: build,
      act: (bloc) async {
        final answer = Completer<ApiResult<PlaceOrderResult>>();
        when(() => placeOrder(any())).thenAnswer((_) => answer.future);
        bloc.add(_requested());
        await _settle();
        reconnect(bloc);
        await _settle();
        answer.complete(const ApiSuccess(_placed));
        await _settle();
      },
      expect: () => [const OrderSending(), _arrived('o1')],
      verify: (_) => verifyNever(() => checkSentOrder(any())),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should check the kept order once more when the connection came back '
      'during its first check',
      build: build,
      act: (bloc) async {
        final first = Completer<ApiResult<SentOrderCheck>>();
        stubFirstCheck(first, _there);
        bloc.add(const OrderSendAccountChanged(_uid));
        await _settle();
        reconnect(bloc);
        await _settle();
        first.complete(_noConnection);
        await _settle();
      },
      expect: () => [_found('o1', isWatched: false)],
      verify: (_) => verify(() => checkSentOrder(_uid)).called(2),
    );
  });

  group('OrderSendOpened', () {
    /// An order arrives for the page, the page is left, and the cart is
    /// never handled: no [OrderSendSettled] comes.
    Future<void> arriveUnsettled(OrderSendBloc bloc) async {
      bloc.add(_requested());
      await _settle();
      bloc.add(const OrderSendLeft());
      await _settle();
    }

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit idle when the order arrived for a page that is gone and '
      'its cart was not handled',
      build: build,
      act: (bloc) async {
        await arriveUnsettled(bloc);
        bloc.add(const OrderSendOpened());
      },
      expect: () => [
        const OrderSending(),
        _arrived('o1'),
        const OrderSendIdle(),
      ],
      verify: (_) => verifyNever(() => forgetSentOrder(any())),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit nothing when the page that sent the arrived order is '
      'still open',
      build: build,
      act: (bloc) async {
        bloc.add(_requested());
        await _settle();
        bloc.add(const OrderSendOpened());
      },
      expect: () => [const OrderSending(), _arrived('o1')],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit nothing when nothing arrived',
      build: build,
      seed: () => const OrderSendMissing(isWatched: false),
      act: (bloc) => bloc.add(const OrderSendOpened()),
      expect: () => <OrderSendState>[],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should ask about the kept order first and send nothing when the next '
      'tap finds it',
      build: build,
      act: (bloc) async {
        await arriveUnsettled(bloc);
        bloc.add(const OrderSendOpened());
        await _settle();
        stubChecks([_there]);
        bloc.add(_requested());
      },
      skip: 3,
      expect: () => [const OrderSendChecking(), _found('o1')],
      verify: (_) => verify(() => placeOrder(any())).called(1),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should send a new id when the kept order is gone from the phone at '
      'the next tap',
      setUp: () => stubIds(['o1', 'o2']),
      build: build,
      act: (bloc) async {
        await arriveUnsettled(bloc);
        bloc.add(const OrderSendOpened());
        await _settle();
        stubChecks([_nothingKept]);
        bloc.add(_requested());
      },
      verify: (_) => expect(sentIds(), ['o1', 'o2']),
    );
  });

  group('OrderSendArrivalTold', () {
    blocTest<OrderSendBloc, OrderSendState>(
      'should keep the arrival untold when no page watched it and the shell '
      'did not say it',
      setUp: () => stubChecks([_there]),
      build: build,
      act: (bloc) async {
        bloc.add(const OrderSendAccountChanged(_uid));
        await _settle();
        bloc.add(const OrderSendSettled('o1'));
      },
      expect: () => [
        _found('o1', isWatched: false),
        OrderSendIdle(untold: _found('o1', isWatched: false)),
      ],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit idle when the shell says the untold arrival',
      setUp: () => stubChecks([_there]),
      build: build,
      act: (bloc) async {
        bloc.add(const OrderSendAccountChanged(_uid));
        await _settle();
        bloc.add(const OrderSendSettled('o1'));
        await _settle();
        bloc.add(const OrderSendArrivalTold('o1'));
      },
      skip: 2,
      expect: () => [const OrderSendIdle()],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit plain idle when the shell said the arrival before its '
      'cart was handled',
      setUp: () => stubChecks([_there]),
      build: build,
      act: (bloc) async {
        bloc.add(const OrderSendAccountChanged(_uid));
        await _settle();
        bloc.add(const OrderSendArrivalTold('o1'));
        await _settle();
        bloc.add(const OrderSendSettled('o1'));
      },
      expect: () => [_found('o1', isWatched: false), const OrderSendIdle()],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should keep the untold arrival when the shell says another order',
      build: build,
      seed: () => OrderSendIdle(untold: _found('o1', isWatched: false)),
      act: (bloc) => bloc.add(const OrderSendArrivalTold('o2')),
      expect: () => <OrderSendState>[],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should drop the untold arrival when the account changes',
      setUp: () => stubChecks([_there]),
      build: build,
      act: (bloc) async {
        bloc.add(const OrderSendAccountChanged(_uid));
        await _settle();
        bloc.add(const OrderSendSettled('o1'));
        await _settle();
        bloc.add(const OrderSendAccountChanged(null));
      },
      skip: 2,
      expect: () => [const OrderSendIdle()],
    );
  });

  group('OrderSendArrived.isTransfer', () {
    blocTest<OrderSendBloc, OrderSendState>(
      'should emit arrived as a transfer when a transfer order is placed',
      setUp: () => when(() => placeOrder(any())).thenAnswer(
        (_) async => const ApiSuccess(
          OrderPlaced(number: 1024, status: OrderStatus.awaitingReceipt),
        ),
      ),
      build: build,
      act: (bloc) => bloc.add(_transferRequested()),
      expect: () => [const OrderSending(), _arrived('o1', isTransfer: true)],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit arrived as a transfer when the check finds a transfer '
      'sent in this run',
      setUp: () {
        when(() => placeOrder(any()))
            .thenAnswer((_) async => const ApiSuccess(_unsure));
        stubChecks([_there]);
      },
      build: build,
      act: (bloc) => bloc.add(_transferRequested()),
      expect: () => [
        const OrderSending(),
        const OrderSendChecking(),
        _found('o1', isTransfer: true),
      ],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit arrived as a transfer when a tap finds the transfer that '
      'was unknown',
      setUp: () {
        when(() => placeOrder(any()))
            .thenAnswer((_) async => const ApiSuccess(_unsure));
        stubChecks([_noConnection, _there]);
      },
      build: build,
      act: (bloc) async {
        bloc.add(_transferRequested());
        await _settle();
        bloc.add(_transferRequested(draft: _draft));
      },
      skip: 3,
      expect: () => [const OrderSendChecking(), _found('o1', isTransfer: true)],
      verify: (_) => verify(() => placeOrder(any())).called(1),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit arrived as cash when the transfer was lost and the same '
      'order goes in cash',
      setUp: () {
        final answers = [
          ApiSuccess<PlaceOrderResult>(
            OrderChanged(
              preview: _preview,
              time: null,
              transferOff: TransferLostReason.methodOff,
            ),
          ),
          const ApiSuccess<PlaceOrderResult>(_placed),
        ];
        when(() => placeOrder(any()))
            .thenAnswer((_) async => answers.removeAt(0));
      },
      build: build,
      act: (bloc) async {
        bloc.add(_transferRequested());
        await _settle();
        bloc.add(_transferRequested(draft: _draft));
      },
      skip: 3,
      expect: () => [_arrived('o1')],
      verify: (_) => expect(sentIds(), ['o1', 'o1']),
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should emit refused with the waiting order when an earlier transfer '
      'waits',
      setUp: () => when(() => placeOrder(any())).thenAnswer(
        (_) async =>
            const ApiSuccess(OrderRefused(TransferWaiting(orderId: 'o0'))),
      ),
      build: build,
      act: (bloc) => bloc.add(_transferRequested()),
      expect: () => [
        const OrderSending(),
        const OrderSendRefused(refusal: TransferWaiting(orderId: 'o0'), seq: 1),
      ],
    );

    blocTest<OrderSendBloc, OrderSendState>(
      'should send one transfer order when the button is tapped twice',
      setUp: () => when(() => placeOrder(any())).thenAnswer(
        (_) => _answerAfter(
          const Duration(milliseconds: 10),
          const ApiSuccess(
            OrderPlaced(number: 1024, status: OrderStatus.awaitingReceipt),
          ),
        ),
      ),
      build: build,
      act: (bloc) => bloc
        ..add(_transferRequested())
        ..add(_transferRequested()),
      wait: const Duration(milliseconds: 20),
      expect: () => [const OrderSending(), _arrived('o1', isTransfer: true)],
      verify: (_) => verify(() => placeOrder(any())).called(1),
    );
  });
}
