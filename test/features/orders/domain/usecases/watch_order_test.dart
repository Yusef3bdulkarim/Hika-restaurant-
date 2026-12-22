import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/orders/domain/entities/order.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:hika_app/features/orders/domain/repositories/orders_repository.dart';
import 'package:hika_app/features/orders/domain/usecases/watch_order.dart';
import 'package:mocktail/mocktail.dart';

class _MockOrdersRepository extends Mock implements OrdersRepository {}

Order _order(OrderStatus status) => Order(
  id: 'o1',
  number: 9001,
  status: status,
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

void main() {
  late _MockOrdersRepository mockRepository;
  late WatchOrder useCase;

  setUp(() {
    mockRepository = _MockOrdersRepository();
    useCase = WatchOrder(mockRepository);
  });

  group('WatchOrder', () {
    test('should forward the emitted items in order when called', () async {
      // Arrange
      final results = <ApiResult<Order>>[
        ApiSuccess(_order(OrderStatus.received)),
        ApiSuccess(_order(OrderStatus.preparing)),
        const ApiFailure(NetworkFailure()),
      ];
      when(() => mockRepository.watchOrder('o1'))
          .thenAnswer((_) => Stream.fromIterable(results));

      // Act
      final values = await useCase('o1').toList();

      // Assert
      expect(values, results);
    });

    test('should ask the repository for the given id when called', () async {
      // Arrange
      when(() => mockRepository.watchOrder(any()))
          .thenAnswer((_) => const Stream.empty());

      // Act
      await useCase('o1').toList();

      // Assert
      verify(() => mockRepository.watchOrder('o1')).called(1);
    });
  });
}
