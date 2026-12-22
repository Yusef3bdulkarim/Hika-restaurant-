import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/orders/domain/entities/order.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:hika_app/features/orders/domain/usecases/watch_order.dart';
import 'package:hika_app/features/orders/presentation/bloc/order_placed_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockWatchOrder extends Mock implements WatchOrder {}

const _orderId = 'o1';

final _order = Order(
  id: _orderId,
  number: 1024,
  status: OrderStatus.received,
  createdAt: DateTime.utc(2026, 12, 20, 19),
  place: const PickedUp(),
  time: null,
  lines: const [],
  promoCode: null,
  total: 170,
  deliveryFee: null,
  points: null,
  payment: const CashPayment(),
  cancelledBy: null,
);

const _offline = OrderPlacedState(load: OrderPlacedLoad.offline);
const _failed = OrderPlacedState(load: OrderPlacedLoad.failed);
const _loading = OrderPlacedState();
final _ready = OrderPlacedState(load: OrderPlacedLoad.ready, order: _order);

void main() {
  late _MockWatchOrder mockWatchOrder;
  // Each call of the use case gets a new controller, in call order.
  late List<StreamController<ApiResult<Order>>> controllers;

  setUp(() {
    mockWatchOrder = _MockWatchOrder();
    controllers = [];
    when(() => mockWatchOrder(any())).thenAnswer((_) {
      final controller = StreamController<ApiResult<Order>>();
      controllers.add(controller);
      return controller.stream;
    });
  });

  OrderPlacedBloc buildBloc() => OrderPlacedBloc(mockWatchOrder);

  group('OrderPlacedBloc', () {
    test('should start loading with no order when created', () {
      // Arrange
      final bloc = buildBloc();

      // Assert
      expect(bloc.state, _loading);
      addTearDown(bloc.close);
    });

    group('OrderPlacedStarted', () {
      blocTest<OrderPlacedBloc, OrderPlacedState>(
        'should watch the given order when started',
        build: buildBloc,
        act: (bloc) => bloc.add(const OrderPlacedStarted(_orderId)),
        verify: (_) => verify(() => mockWatchOrder(_orderId)).called(1),
      );

      blocTest<OrderPlacedBloc, OrderPlacedState>(
        'should emit ready with the order when the order is read',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const OrderPlacedStarted(_orderId));
          await pumpEventQueue();
          controllers[0].add(ApiSuccess(_order));
        },
        expect: () => [_ready],
      );

      test('should close the listener when the order is read', () async {
        // Arrange
        final bloc = buildBloc();
        addTearDown(bloc.close);
        bloc.add(const OrderPlacedStarted(_orderId));
        await pumpEventQueue();

        // Act
        controllers[0].add(ApiSuccess(_order));
        await pumpEventQueue();

        // Assert
        expect(controllers[0].hasListener, isFalse);
      });

      blocTest<OrderPlacedBloc, OrderPlacedState>(
        'should ignore a later change when the order was read',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const OrderPlacedStarted(_orderId));
          await pumpEventQueue();
          controllers[0].add(ApiSuccess(_order));
          await pumpEventQueue();
          controllers[0].add(const ApiFailure(ServerFailure()));
        },
        expect: () => [_ready],
      );

      blocTest<OrderPlacedBloc, OrderPlacedState>(
        'should emit offline when the first answer is a network failure',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const OrderPlacedStarted(_orderId));
          await pumpEventQueue();
          controllers[0].add(const ApiFailure(NetworkFailure()));
        },
        expect: () => [_offline],
      );

      test(
        'should keep listening when the answer is a network failure',
        () async {
          // Arrange
          final bloc = buildBloc();
          addTearDown(bloc.close);
          bloc.add(const OrderPlacedStarted(_orderId));
          await pumpEventQueue();

          // Act
          controllers[0].add(const ApiFailure(NetworkFailure()));
          await pumpEventQueue();

          // Assert
          expect(controllers[0].hasListener, isTrue);
        },
      );

      blocTest<OrderPlacedBloc, OrderPlacedState>(
        'should emit ready by itself when the order comes after offline',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const OrderPlacedStarted(_orderId));
          await pumpEventQueue();
          controllers[0].add(const ApiFailure(NetworkFailure()));
          await pumpEventQueue();
          controllers[0].add(ApiSuccess(_order));
        },
        expect: () => [_offline, _ready],
        verify: (_) => verify(() => mockWatchOrder(_orderId)).called(1),
      );

      for (final failure in const <Failure>[
        NotFoundFailure(),
        ServerFailure(),
        PermissionFailure(),
      ]) {
        blocTest<OrderPlacedBloc, OrderPlacedState>(
          'should emit failed when the answer is ${failure.runtimeType}',
          build: buildBloc,
          act: (bloc) async {
            bloc.add(const OrderPlacedStarted(_orderId));
            await pumpEventQueue();
            controllers[0].add(ApiFailure(failure));
          },
          expect: () => [_failed],
        );
      }

      test('should close the listener when the answer is a failure', () async {
        // Arrange
        final bloc = buildBloc();
        addTearDown(bloc.close);
        bloc.add(const OrderPlacedStarted(_orderId));
        await pumpEventQueue();

        // Act
        controllers[0].add(const ApiFailure(NotFoundFailure()));
        await pumpEventQueue();

        // Assert
        expect(controllers[0].hasListener, isFalse);
      });

      blocTest<OrderPlacedBloc, OrderPlacedState>(
        'should close the listener with no error when closed while loading',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const OrderPlacedStarted(_orderId));
          await pumpEventQueue();
        },
        expect: () => <OrderPlacedState>[],
        errors: () => isEmpty,
        verify: (_) => expect(controllers[0].hasListener, isFalse),
      );
    });

    group('OrderPlacedRetried', () {
      blocTest<OrderPlacedBloc, OrderPlacedState>(
        'should emit loading then ready when retried after a failure',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const OrderPlacedStarted(_orderId));
          await pumpEventQueue();
          controllers[0].add(const ApiFailure(ServerFailure()));
          await pumpEventQueue();
          bloc.add(const OrderPlacedRetried());
          await pumpEventQueue();
          controllers[1].add(ApiSuccess(_order));
        },
        expect: () => [_failed, _loading, _ready],
        verify: (_) => verify(() => mockWatchOrder(_orderId)).called(2),
      );

      test('should close the old listener before the new one when retried '
          'while offline', () async {
        // Arrange
        final bloc = buildBloc();
        addTearDown(bloc.close);
        bloc.add(const OrderPlacedStarted(_orderId));
        await pumpEventQueue();
        controllers[0].add(const ApiFailure(NetworkFailure()));
        await pumpEventQueue();

        // Act
        bloc.add(const OrderPlacedRetried());
        await pumpEventQueue();

        // Assert
        expect(
          (controllers[0].hasListener, controllers[1].hasListener),
          (false, true),
        );
      });

      blocTest<OrderPlacedBloc, OrderPlacedState>(
        'should ignore the old listener when retried while offline',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const OrderPlacedStarted(_orderId));
          await pumpEventQueue();
          controllers[0].add(const ApiFailure(NetworkFailure()));
          await pumpEventQueue();
          bloc.add(const OrderPlacedRetried());
          await pumpEventQueue();
          controllers[0].add(ApiSuccess(_order));
          await pumpEventQueue();
          controllers[1].add(const ApiFailure(NetworkFailure()));
        },
        expect: () => [_offline, _loading, _offline],
      );

      blocTest<OrderPlacedBloc, OrderPlacedState>(
        'should do nothing when retried before the start',
        build: buildBloc,
        act: (bloc) => bloc.add(const OrderPlacedRetried()),
        expect: () => <OrderPlacedState>[],
        verify: (_) => verifyNever(() => mockWatchOrder(any())),
      );

      blocTest<OrderPlacedBloc, OrderPlacedState>(
        'should do nothing when retried after the order was read',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const OrderPlacedStarted(_orderId));
          await pumpEventQueue();
          controllers[0].add(ApiSuccess(_order));
          await pumpEventQueue();
          bloc.add(const OrderPlacedRetried());
        },
        expect: () => [_ready],
        verify: (_) => verify(() => mockWatchOrder(_orderId)).called(1),
      );
    });
  });
}
