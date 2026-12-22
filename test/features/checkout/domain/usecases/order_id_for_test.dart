import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/checkout/domain/entities/sent_order.dart';
import 'package:hika_app/features/checkout/domain/repositories/checkout_repository.dart';
import 'package:hika_app/features/checkout/domain/repositories/sent_order_repository.dart';
import 'package:hika_app/features/checkout/domain/usecases/order_id_for.dart';
import 'package:mocktail/mocktail.dart';

class _MockCheckoutRepository extends Mock implements CheckoutRepository {}

class _MockSentOrderRepository extends Mock implements SentOrderRepository {}

void main() {
  late _MockCheckoutRepository mockCheckout;
  late _MockSentOrderRepository mockSentOrder;
  late OrderIdFor useCase;

  setUp(() {
    mockCheckout = _MockCheckoutRepository();
    mockSentOrder = _MockSentOrderRepository();
    useCase = OrderIdFor(mockCheckout, mockSentOrder);
  });

  group('OrderIdFor', () {
    test('should return the kept id when an order is still kept', () async {
      // Arrange
      when(() => mockSentOrder.load('uid-1')).thenAnswer(
        (_) async =>
            const ApiSuccess(SentOrder(id: 'kept-1', cart: Cart.empty)),
      );

      // Act
      final result = await useCase('uid-1');

      // Assert
      expect(result, const ApiSuccess<String>('kept-1'));
      verifyNever(() => mockCheckout.newOrderId());
    });

    test('should return a new id when nothing is kept', () async {
      // Arrange
      when(() => mockSentOrder.load('uid-1'))
          .thenAnswer((_) async => const ApiSuccess(null));
      when(() => mockCheckout.newOrderId()).thenReturn('new-1');

      // Act
      final result = await useCase('uid-1');

      // Assert
      expect(result, const ApiSuccess<String>('new-1'));
      verify(() => mockCheckout.newOrderId()).called(1);
    });

    test('should return a new id when the load fails', () async {
      // Arrange
      when(() => mockSentOrder.load('uid-1'))
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));
      when(() => mockCheckout.newOrderId()).thenReturn('new-1');

      // Act
      final result = await useCase('uid-1');

      // Assert
      expect(result, const ApiSuccess<String>('new-1'));
      verify(() => mockCheckout.newOrderId()).called(1);
    });
  });
}
