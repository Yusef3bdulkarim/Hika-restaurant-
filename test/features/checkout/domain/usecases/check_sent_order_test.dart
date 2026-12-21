import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/checkout/domain/entities/sent_order.dart';
import 'package:hika_app/features/checkout/domain/repositories/sent_order_repository.dart';
import 'package:hika_app/features/checkout/domain/usecases/check_sent_order.dart';
import 'package:hika_app/features/orders/domain/repositories/orders_repository.dart';
import 'package:mocktail/mocktail.dart';

class _MockSentOrderRepository extends Mock implements SentOrderRepository {}

class _MockOrdersRepository extends Mock implements OrdersRepository {}

void main() {
  late _MockSentOrderRepository mockSentOrder;
  late _MockOrdersRepository mockOrders;
  late CheckSentOrder useCase;

  final cart = Cart(
    lines: [
      ItemLine(
        itemId: 'pizza-sausage',
        name: 'بيتزا السجق',
        qty: 1,
        unitPrice: 170,
      ),
    ],
  );
  final sent = SentOrder(id: 'order-1', cart: cart);

  setUp(() {
    mockSentOrder = _MockSentOrderRepository();
    mockOrders = _MockOrdersRepository();
    useCase = CheckSentOrder(mockSentOrder, mockOrders);
  });

  group('CheckSentOrder', () {
    test('should return NothingSent when nothing is kept', () async {
      // Arrange
      when(() => mockSentOrder.load('uid-1'))
          .thenAnswer((_) async => const ApiSuccess(null));

      // Act
      final result = await useCase('uid-1');

      // Assert
      expect(result, const ApiSuccess<SentOrderCheck>(NothingSent()));
      verifyNever(() => mockOrders.exists(any()));
    });

    test(
      'should return SentOrderArrived when the order is on the server',
      () async {
        // Arrange
        when(() => mockSentOrder.load('uid-1'))
            .thenAnswer((_) async => ApiSuccess(sent));
        when(() => mockOrders.exists('order-1'))
            .thenAnswer((_) async => const ApiSuccess(true));

        // Act
        final result = await useCase('uid-1');

        // Assert
        expect(
          result,
          ApiSuccess<SentOrderCheck>(
            SentOrderArrived(id: 'order-1', cart: cart),
          ),
        );
      },
    );

    test(
      'should return SentOrderNotThere when the server has no such order',
      () async {
        // Arrange
        when(() => mockSentOrder.load('uid-1'))
            .thenAnswer((_) async => ApiSuccess(sent));
        when(() => mockOrders.exists('order-1'))
            .thenAnswer((_) async => const ApiSuccess(false));

        // Act
        final result = await useCase('uid-1');

        // Assert
        expect(
          result,
          const ApiSuccess<SentOrderCheck>(SentOrderNotThere(id: 'order-1')),
        );
      },
    );

    test(
      'should pass the failure through and keep the id when offline',
      () async {
        // Arrange
        when(() => mockSentOrder.load('uid-1'))
            .thenAnswer((_) async => ApiSuccess(sent));
        when(() => mockOrders.exists('order-1'))
            .thenAnswer((_) async => const ApiFailure(NetworkFailure()));

        // Act
        final result = await useCase('uid-1');

        // Assert
        expect(result, const ApiFailure<SentOrderCheck>(NetworkFailure()));
        verifyNever(() => mockSentOrder.remove(any()));
      },
    );

    test('should pass the failure through when the load fails', () async {
      // Arrange
      when(() => mockSentOrder.load('uid-1'))
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      // Act
      final result = await useCase('uid-1');

      // Assert
      expect(result, const ApiFailure<SentOrderCheck>(CacheFailure()));
      verifyNever(() => mockOrders.exists(any()));
    });
  });
}
