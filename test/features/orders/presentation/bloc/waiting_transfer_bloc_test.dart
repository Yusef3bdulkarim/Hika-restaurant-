import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/orders/domain/entities/kept_transfer.dart';
import 'package:hika_app/features/orders/domain/entities/order.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:hika_app/features/orders/domain/usecases/forget_kept_transfer.dart';
import 'package:hika_app/features/orders/domain/usecases/load_kept_transfer.dart';
import 'package:hika_app/features/orders/domain/usecases/save_kept_transfer.dart';
import 'package:hika_app/features/orders/domain/usecases/watch_order.dart';
import 'package:hika_app/features/orders/presentation/bloc/waiting_transfer_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockLoadKeptTransfer extends Mock implements LoadKeptTransfer {}

class _MockSaveKeptTransfer extends Mock implements SaveKeptTransfer {}

class _MockForgetKeptTransfer extends Mock implements ForgetKeptTransfer {}

class _MockWatchOrder extends Mock implements WatchOrder {}

const _uid = 'u1';
const _otherUid = 'u2';
const _orderId = 'o1';
const _secondId = 'o2';

final _holdUntil = DateTime.utc(2026, 12, 23, 20);

const _account = VodafoneCashAccount(number: '01012345678', name: 'هيكا');

TransferPayment _transfer({DateTime? holdUntil, bool isReceiptSent = false}) =>
    TransferPayment(
      method: PaymentMethod.vodafoneCash,
      account: _account,
      holdUntil: holdUntil ?? _holdUntil,
      reviewMinutes: 10,
      isHoldExtended: false,
      uploadFile: null,
      isReceiptSent: isReceiptSent,
    );

Order _order({
  String id = _orderId,
  OrderStatus status = OrderStatus.awaitingReceipt,
  OrderPayment? payment,
  CancelledBy? cancelledBy,
}) => Order(
  id: id,
  number: 1024,
  status: status,
  createdAt: DateTime.utc(2026, 12, 23, 19),
  place: const PickedUp(),
  time: null,
  lines: const [],
  promoCode: null,
  total: 170,
  deliveryFee: null,
  points: null,
  payment: payment ?? _transfer(),
  cancelledBy: cancelledBy,
);

final _waiting = _order();
final _sent = _order(
  status: OrderStatus.received,
  payment: _transfer(isReceiptSent: true),
);
final _cash = _order(
  status: OrderStatus.received,
  payment: const CashPayment(),
);
final _byCustomer = _order(
  status: OrderStatus.cancelled,
  cancelledBy: CancelledBy.customer,
);
final _byHold = _order(
  status: OrderStatus.cancelled,
  cancelledBy: CancelledBy.hold,
);

const _kept = KeptTransfer(
  orderId: _orderId,
  picture: null,
  file: null,
  sender: '',
);

const _signedIn = WaitingTransferState(uid: _uid);
const _following = WaitingTransferState(uid: _uid, orderId: _orderId);

WaitingTransferState _ready(Order order) => WaitingTransferState(
  uid: _uid,
  orderId: _orderId,
  order: order,
  load: TransferLoad.ready,
);

WaitingTransferState _ended(Order order, TransferEnd end) =>
    WaitingTransferState(
      uid: _uid,
      orderId: _orderId,
      order: order,
      load: TransferLoad.ready,
      end: end,
    );

WaitingTransferState _holdOver(HoldOverItems items) =>
    _ended(_byHold, TransferHoldOver(_byHold, items));

void main() {
  late _MockLoadKeptTransfer loadKeptTransfer;
  late _MockSaveKeptTransfer saveKeptTransfer;
  late _MockForgetKeptTransfer forgetKeptTransfer;
  late _MockWatchOrder watchOrder;
  // Each call of WatchOrder gets a new controller, in call order.
  late List<StreamController<ApiResult<Order>>> controllers;

  setUpAll(() {
    registerFallbackValue((uid: _uid, kept: _kept));
  });

  setUp(() {
    loadKeptTransfer = _MockLoadKeptTransfer();
    saveKeptTransfer = _MockSaveKeptTransfer();
    forgetKeptTransfer = _MockForgetKeptTransfer();
    watchOrder = _MockWatchOrder();
    controllers = [];
    when(() => loadKeptTransfer(any()))
        .thenAnswer((_) async => const ApiSuccess(null));
    when(() => saveKeptTransfer(any()))
        .thenAnswer((_) async => const ApiSuccess(null));
    when(() => forgetKeptTransfer(any()))
        .thenAnswer((_) async => const ApiSuccess(null));
    when(() => watchOrder(any())).thenAnswer((_) {
      final controller = StreamController<ApiResult<Order>>();
      controllers.add(controller);
      return controller.stream;
    });
  });

  WaitingTransferBloc build() => WaitingTransferBloc(
    loadKeptTransfer,
    saveKeptTransfer,
    forgetKeptTransfer,
    watchOrder,
  );

  /// Signs in [_uid] with nothing kept and follows [_orderId].
  Future<void> follow(WaitingTransferBloc bloc) async {
    bloc.add(const TransferAccountChanged(_uid));
    await pumpEventQueue();
    bloc.add(const TransferFollowed(_orderId));
    await pumpEventQueue();
  }

  /// Follows [_orderId] and gives [order] from its listener.
  Future<void> followWith(WaitingTransferBloc bloc, Order order) async {
    await follow(bloc);
    controllers[0].add(ApiSuccess(order));
    await pumpEventQueue();
  }

  /// Runs [act] on a new bloc in fake time and gives the bloc.
  void inFakeTime(void Function(WaitingTransferBloc bloc, FakeAsync time) act) {
    fakeAsync((time) {
      final bloc = build();
      bloc.add(const TransferAccountChanged(_uid));
      time.flushMicrotasks();
      bloc.add(const TransferFollowed(_orderId));
      time.flushMicrotasks();
      controllers[0].add(ApiSuccess(_waiting));
      time.flushMicrotasks();
      act(bloc, time);
      unawaited(bloc.close());
      time.flushMicrotasks();
    });
  }

  group('WaitingTransferBloc', () {
    test('should start with no account and no order when created', () {
      // Arrange
      final bloc = build();
      addTearDown(bloc.close);

      // Assert
      expect(bloc.state, const WaitingTransferState());
    });
  });

  group('TransferAccountChanged', () {
    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should follow the kept order when the account has one',
      setUp: () =>
          when(() => loadKeptTransfer(_uid))
              .thenAnswer((_) async => const ApiSuccess(_kept)),
      build: build,
      act: (bloc) => bloc.add(const TransferAccountChanged(_uid)),
      expect: () => [_signedIn, _following],
      verify: (_) {
        verify(() => watchOrder(_orderId)).called(1);
        verifyNever(() => saveKeptTransfer(any()));
      },
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should read no order when nothing is kept',
      build: build,
      act: (bloc) => bloc.add(const TransferAccountChanged(_uid)),
      expect: () => [_signedIn],
      verify: (_) => verifyNever(() => watchOrder(any())),
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should follow nothing when the kept transfer cannot be read',
      setUp: () =>
          when(() => loadKeptTransfer(_uid))
              .thenAnswer((_) async => const ApiFailure(CacheFailure())),
      build: build,
      act: (bloc) => bloc.add(const TransferAccountChanged(_uid)),
      expect: () => [_signedIn],
      verify: (_) => verifyNever(() => watchOrder(any())),
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should read the kept transfer once when the same account is told again',
      build: build,
      act: (bloc) async {
        bloc.add(const TransferAccountChanged(_uid));
        await pumpEventQueue();
        bloc.add(const TransferAccountChanged(_uid));
      },
      verify: (_) => verify(() => loadKeptTransfer(_uid)).called(1),
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should drop the order from memory when another account signs in',
      build: build,
      act: (bloc) async {
        await followWith(bloc, _waiting);
        bloc.add(const TransferAccountChanged(_otherUid));
      },
      skip: 3,
      expect: () => [const WaitingTransferState(uid: _otherUid)],
    );

    test('should close the listener when another account signs in', () async {
      // Arrange
      final bloc = build();
      addTearDown(bloc.close);
      await followWith(bloc, _waiting);

      // Act
      bloc.add(const TransferAccountChanged(_otherUid));
      await pumpEventQueue();

      // Assert
      expect(controllers[0].hasListener, isFalse);
    });

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should keep the kept data when the account signs out',
      build: build,
      act: (bloc) async {
        await followWith(bloc, _waiting);
        bloc.add(const TransferAccountChanged(null));
      },
      skip: 3,
      expect: () => [const WaitingTransferState()],
      verify: (_) => verifyNever(() => forgetKeptTransfer(any())),
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should keep the page shown when the account changes',
      build: build,
      act: (bloc) async {
        bloc.add(const TransferPageShown(true));
        await pumpEventQueue();
        bloc.add(const TransferAccountChanged(_uid));
      },
      skip: 1,
      expect: () => [const WaitingTransferState(uid: _uid, isPageShown: true)],
    );

    test('should ignore the kept order of the old account when it comes after '
        'the account changed', () async {
      // Arrange
      final late = Completer<ApiResult<KeptTransfer?>>();
      when(() => loadKeptTransfer(_uid)).thenAnswer((_) => late.future);
      final bloc = build();
      addTearDown(bloc.close);
      bloc.add(const TransferAccountChanged(_uid));
      await pumpEventQueue();
      bloc.add(const TransferAccountChanged(_otherUid));
      await pumpEventQueue();

      // Act
      late.complete(const ApiSuccess(_kept));
      await pumpEventQueue();

      // Assert
      expect(bloc.state, const WaitingTransferState(uid: _otherUid));
      verifyNever(() => watchOrder(any()));
    });

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should ignore an order of the old account when it comes after the '
      'account changed',
      // A sync stream queues the order right behind the account change.
      setUp: () => when(() => watchOrder(any())).thenAnswer((_) {
        final controller = StreamController<ApiResult<Order>>(sync: true);
        controllers.add(controller);
        return controller.stream;
      }),
      build: build,
      act: (bloc) async {
        await follow(bloc);
        bloc.add(const TransferAccountChanged(_otherUid));
        controllers[0].add(ApiSuccess(_waiting));
        await pumpEventQueue();
      },
      skip: 2,
      expect: () => [const WaitingTransferState(uid: _otherUid)],
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should ignore the items of the old account when they are handled after '
      'the account changed',
      build: build,
      act: (bloc) async {
        await followWith(bloc, _byHold);
        bloc.add(const TransferAccountChanged(_otherUid));
        await pumpEventQueue();
        bloc.add(const TransferItemsHandled(_orderId, HoldOverItems.returned));
      },
      skip: 3,
      expect: () => [const WaitingTransferState(uid: _otherUid)],
      verify: (_) => verifyNever(() => forgetKeptTransfer(any())),
    );
  });

  group('TransferFollowed', () {
    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should keep the order on the phone and then watch it when it is '
      'followed',
      build: build,
      act: follow,
      expect: () => [_signedIn, _following],
      verify: (_) => verifyInOrder([
        () => saveKeptTransfer((uid: _uid, kept: _kept)),
        () => watchOrder(_orderId),
      ]),
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should watch the order when the save fails',
      setUp: () =>
          when(() => saveKeptTransfer(any()))
              .thenAnswer((_) async => const ApiFailure(CacheFailure())),
      build: build,
      act: follow,
      expect: () => [_signedIn, _following],
      verify: (_) => verify(() => watchOrder(_orderId)).called(1),
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should do nothing when there is no account',
      build: build,
      act: (bloc) => bloc.add(const TransferFollowed(_orderId)),
      expect: () => <WaitingTransferState>[],
      verify: (_) {
        verifyNever(() => saveKeptTransfer(any()));
        verifyNever(() => watchOrder(any()));
      },
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should keep the same listener when the same order is followed again',
      build: build,
      act: (bloc) async {
        await followWith(bloc, _waiting);
        bloc.add(const TransferFollowed(_orderId));
      },
      skip: 3,
      expect: () => <WaitingTransferState>[],
      verify: (_) {
        verify(() => saveKeptTransfer(any())).called(1);
        verify(() => watchOrder(_orderId)).called(1);
      },
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should keep the same listener when the kept order is followed again',
      setUp: () =>
          when(() => loadKeptTransfer(_uid))
              .thenAnswer((_) async => const ApiSuccess(_kept)),
      build: build,
      act: (bloc) async {
        bloc.add(const TransferAccountChanged(_uid));
        await pumpEventQueue();
        bloc.add(const TransferFollowed(_orderId));
      },
      verify: (_) {
        verifyNever(() => saveKeptTransfer(any()));
        verify(() => watchOrder(_orderId)).called(1);
      },
    );

    test(
      'should keep the kept data when the kept order is followed while it is '
      'read',
      () async {
        // Arrange
        final read = Completer<ApiResult<KeptTransfer?>>();
        when(() => loadKeptTransfer(_uid)).thenAnswer((_) => read.future);
        final bloc = build();
        addTearDown(bloc.close);
        bloc.add(const TransferAccountChanged(_uid));
        await pumpEventQueue();
        bloc.add(const TransferFollowed(_orderId));
        await pumpEventQueue();

        // Act
        read.complete(const ApiSuccess(_kept));
        await pumpEventQueue();

        // Assert
        verifyNever(() => saveKeptTransfer(any()));
        verify(() => watchOrder(_orderId)).called(1);
      },
    );

    test(
      'should close the first listener when a second order is followed',
      () async {
        // Arrange
        final bloc = build();
        addTearDown(bloc.close);
        await followWith(bloc, _waiting);

        // Act
        bloc.add(const TransferFollowed(_secondId));
        await pumpEventQueue();

        // Assert
        expect(controllers[0].hasListener, isFalse);
      },
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should follow the second order in place of the first when it is '
      'followed',
      build: build,
      act: (bloc) async {
        await followWith(bloc, _waiting);
        bloc.add(const TransferFollowed(_secondId));
        await pumpEventQueue();
        controllers[1].add(ApiSuccess(_order(id: _secondId)));
      },
      skip: 3,
      expect: () => [
        const WaitingTransferState(uid: _uid, orderId: _secondId),
        WaitingTransferState(
          uid: _uid,
          orderId: _secondId,
          order: _order(id: _secondId),
          load: TransferLoad.ready,
        ),
      ],
      verify: (_) => verify(
        () => saveKeptTransfer((
          uid: _uid,
          kept: const KeptTransfer(
            orderId: _secondId,
            picture: null,
            file: null,
            sender: '',
          ),
        )),
      ).called(1),
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should read the order again when it is followed after its read failed',
      build: build,
      act: (bloc) async {
        await follow(bloc);
        controllers[0].add(const ApiFailure(ServerFailure()));
        await pumpEventQueue();
        bloc.add(const TransferFollowed(_orderId));
        await pumpEventQueue();
        controllers[1].add(ApiSuccess(_waiting));
      },
      skip: 2,
      expect: () => [
        const WaitingTransferState(
          uid: _uid,
          orderId: _orderId,
          load: TransferLoad.failed,
        ),
        _following,
        _ready(_waiting),
      ],
    );
  });

  group('the followed order', () {
    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should emit ready with the order when it waits',
      build: build,
      act: (bloc) => followWith(bloc, _waiting),
      skip: 2,
      expect: () => [_ready(_waiting)],
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should emit the new time when the hold moves by 10 minutes',
      build: build,
      act: (bloc) async {
        await followWith(bloc, _waiting);
        controllers[0].add(
          ApiSuccess(
            _order(
              payment: _transfer(
                holdUntil: _holdUntil.add(const Duration(minutes: 10)),
              ),
            ),
          ),
        );
      },
      skip: 3,
      expect: () => [
        _ready(
          _order(
            payment: _transfer(
              holdUntil: _holdUntil.add(const Duration(minutes: 10)),
            ),
          ),
        ),
      ],
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should emit offline then the order when the phone answers first with '
      'no connection',
      build: build,
      act: (bloc) async {
        await follow(bloc);
        controllers[0].add(const ApiFailure(NetworkFailure()));
        await pumpEventQueue();
        controllers[0].add(ApiSuccess(_waiting));
      },
      skip: 2,
      expect: () => [
        const WaitingTransferState(
          uid: _uid,
          orderId: _orderId,
          load: TransferLoad.offline,
        ),
        _ready(_waiting),
      ],
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should keep the order when no connection comes after it',
      build: build,
      act: (bloc) async {
        await followWith(bloc, _waiting);
        controllers[0].add(const ApiFailure(NetworkFailure()));
      },
      skip: 3,
      expect: () => <WaitingTransferState>[],
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should emit failed when the order cannot be read',
      build: build,
      act: (bloc) async {
        await follow(bloc);
        controllers[0].add(const ApiFailure(ServerFailure()));
      },
      skip: 2,
      expect: () => [
        const WaitingTransferState(
          uid: _uid,
          orderId: _orderId,
          load: TransferLoad.failed,
        ),
      ],
    );

    test('should close the listener when the order cannot be read', () async {
      // Arrange
      final bloc = build();
      addTearDown(bloc.close);
      await follow(bloc);

      // Act
      controllers[0].add(const ApiFailure(ServerFailure()));
      await pumpEventQueue();

      // Assert
      expect(controllers[0].hasListener, isFalse);
    });

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should forget the order when it is not on the server',
      build: build,
      act: (bloc) async {
        await follow(bloc);
        controllers[0].add(const ApiFailure(NotFoundFailure()));
      },
      skip: 2,
      expect: () => [
        const WaitingTransferState(
          uid: _uid,
          orderId: _orderId,
          load: TransferLoad.failed,
        ),
      ],
      verify: (_) => verify(() => forgetKeptTransfer(_uid)).called(1),
    );
  });

  group('the end of the order', () {
    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should end settled and forget the order when the receipt was sent',
      build: build,
      act: (bloc) async {
        await followWith(bloc, _waiting);
        controllers[0].add(ApiSuccess(_sent));
      },
      skip: 3,
      expect: () => [_ended(_sent, const TransferSettled(_orderId))],
      verify: (_) => verify(() => forgetKeptTransfer(_uid)).called(1),
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should end settled when the payment changed to cash',
      build: build,
      act: (bloc) => followWith(bloc, _cash),
      skip: 2,
      expect: () => [_ended(_cash, const TransferSettled(_orderId))],
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should end dropped and forget the order when the customer cancelled it',
      build: build,
      act: (bloc) => followWith(bloc, _byCustomer),
      skip: 2,
      expect: () => [_ended(_byCustomer, const TransferDropped(_orderId))],
      verify: (_) => verify(() => forgetKeptTransfer(_uid)).called(1),
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should end hold over with pending items and keep the order when the '
      'hold cancelled it',
      build: build,
      act: (bloc) => followWith(bloc, _byHold),
      skip: 2,
      expect: () => [_holdOver(HoldOverItems.pending)],
      verify: (_) => verifyNever(() => forgetKeptTransfer(any())),
    );

    test(
      'should close the listener when the order does not wait any more',
      () async {
        // Arrange
        final bloc = build();
        addTearDown(bloc.close);
        await followWith(bloc, _waiting);

        // Act
        controllers[0].add(ApiSuccess(_sent));
        await pumpEventQueue();

        // Assert
        expect(controllers[0].hasListener, isFalse);
      },
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should end hold over once at the start when the hold ended while the '
      'app was closed',
      setUp: () =>
          when(() => loadKeptTransfer(_uid))
              .thenAnswer((_) async => const ApiSuccess(_kept)),
      build: build,
      act: (bloc) async {
        bloc.add(const TransferAccountChanged(_uid));
        await pumpEventQueue();
        controllers[0]
          ..add(ApiSuccess(_byHold))
          ..add(ApiSuccess(_byHold));
      },
      expect: () => [_signedIn, _following, _holdOver(HoldOverItems.pending)],
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should keep the end when the same order is followed again',
      build: build,
      act: (bloc) async {
        await followWith(bloc, _sent);
        bloc.add(const TransferFollowed(_orderId));
      },
      skip: 3,
      expect: () => <WaitingTransferState>[],
      verify: (_) => verify(() => watchOrder(_orderId)).called(1),
    );
  });

  group('TransferItemsHandled', () {
    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should forget the order when its items are back in the cart',
      build: build,
      act: (bloc) async {
        await followWith(bloc, _byHold);
        bloc.add(const TransferItemsHandled(_orderId, HoldOverItems.returned));
      },
      skip: 3,
      expect: () => [_holdOver(HoldOverItems.returned)],
      verify: (_) => verify(() => forgetKeptTransfer(_uid)).called(1),
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should forget the order when the cart has other items',
      build: build,
      act: (bloc) async {
        await followWith(bloc, _byHold);
        bloc.add(const TransferItemsHandled(_orderId, HoldOverItems.cartBusy));
      },
      skip: 3,
      expect: () => [_holdOver(HoldOverItems.cartBusy)],
      verify: (_) => verify(() => forgetKeptTransfer(_uid)).called(1),
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should keep the order when the items could not be put back',
      build: build,
      act: (bloc) async {
        await followWith(bloc, _byHold);
        bloc.add(const TransferItemsHandled(_orderId, HoldOverItems.failed));
      },
      skip: 3,
      expect: () => [_holdOver(HoldOverItems.failed)],
      verify: (_) => verifyNever(() => forgetKeptTransfer(any())),
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should forget the order when failed items are handled again',
      build: build,
      act: (bloc) async {
        await followWith(bloc, _byHold);
        bloc.add(const TransferItemsHandled(_orderId, HoldOverItems.failed));
        await pumpEventQueue();
        bloc.add(const TransferItemsHandled(_orderId, HoldOverItems.returned));
      },
      skip: 4,
      expect: () => [_holdOver(HoldOverItems.returned)],
      verify: (_) => verify(() => forgetKeptTransfer(_uid)).called(1),
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should ignore a second answer when the items were already back',
      build: build,
      act: (bloc) async {
        await followWith(bloc, _byHold);
        bloc.add(const TransferItemsHandled(_orderId, HoldOverItems.returned));
        await pumpEventQueue();
        bloc.add(const TransferItemsHandled(_orderId, HoldOverItems.failed));
      },
      skip: 4,
      expect: () => <WaitingTransferState>[],
      verify: (_) => verify(() => forgetKeptTransfer(_uid)).called(1),
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should ignore pending when it is told as an answer',
      build: build,
      act: (bloc) async {
        await followWith(bloc, _byHold);
        bloc.add(const TransferItemsHandled(_orderId, HoldOverItems.failed));
        await pumpEventQueue();
        bloc.add(const TransferItemsHandled(_orderId, HoldOverItems.pending));
      },
      skip: 4,
      expect: () => <WaitingTransferState>[],
    );

    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should ignore the items of another order',
      build: build,
      act: (bloc) async {
        await followWith(bloc, _byHold);
        bloc.add(const TransferItemsHandled(_secondId, HoldOverItems.returned));
      },
      skip: 3,
      expect: () => <WaitingTransferState>[],
      verify: (_) => verifyNever(() => forgetKeptTransfer(any())),
    );
  });

  group('TransferAnswered', () {
    test('should start one new listener when the order has not changed in 5 '
        'seconds', () {
      inFakeTime((bloc, time) {
        // Act
        bloc.add(const TransferAnswered());
        time.elapse(const Duration(seconds: 5));

        // Assert
        verify(() => watchOrder(_orderId)).called(2);
        expect(controllers[0].hasListener, isFalse);
      });
    });

    test('should keep the listener when 5 seconds have not passed', () {
      inFakeTime((bloc, time) {
        // Act
        bloc.add(const TransferAnswered());
        time.elapse(const Duration(seconds: 4));

        // Assert
        verify(() => watchOrder(_orderId)).called(1);
      });
    });

    test(
      'should keep the listener when the order changed within 5 seconds',
      () {
        inFakeTime((bloc, time) {
          // Act
          bloc.add(const TransferAnswered());
          time.flushMicrotasks();
          controllers[0].add(
            ApiSuccess(
              _order(
                payment: _transfer(
                  holdUntil: _holdUntil.add(const Duration(minutes: 10)),
                ),
              ),
            ),
          );
          time.elapse(const Duration(seconds: 5));

          // Assert
          verify(() => watchOrder(_orderId)).called(1);
        });
      },
    );

    test(
      'should start a new listener only once when the order stays the same',
      () {
        inFakeTime((bloc, time) {
          // Act
          bloc.add(const TransferAnswered());
          time.elapse(const Duration(seconds: 15));

          // Assert
          verify(() => watchOrder(_orderId)).called(2);
        });
      },
    );

    test('should start no listener when the order ended meanwhile', () {
      inFakeTime((bloc, time) {
        // Act
        bloc.add(const TransferAnswered());
        time.flushMicrotasks();
        controllers[0].add(ApiSuccess(_sent));
        time.elapse(const Duration(seconds: 5));

        // Assert
        verify(() => watchOrder(_orderId)).called(1);
      });
    });

    test('should take the order of the new listener when it changed', () {
      inFakeTime((bloc, time) {
        // Arrange
        bloc.add(const TransferAnswered());
        time.elapse(const Duration(seconds: 5));

        // Act
        controllers[1].add(ApiSuccess(_sent));
        time.flushMicrotasks();

        // Assert
        expect(bloc.state, _ended(_sent, const TransferSettled(_orderId)));
      });
    });
  });

  group('TransferPageShown', () {
    blocTest<WaitingTransferBloc, WaitingTransferState>(
      'should emit the page shown when it comes on the screen',
      build: build,
      act: (bloc) => bloc.add(const TransferPageShown(true)),
      expect: () => [const WaitingTransferState(isPageShown: true)],
    );
  });
}
