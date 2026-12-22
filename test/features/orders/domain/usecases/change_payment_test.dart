import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:hika_app/features/orders/domain/repositories/transfer_repository.dart';
import 'package:hika_app/features/orders/domain/usecases/change_payment.dart';
import 'package:mocktail/mocktail.dart';

class _MockTransferRepository extends Mock implements TransferRepository {}

void main() {
  late _MockTransferRepository mockRepository;
  late ChangePayment useCase;

  setUp(() {
    mockRepository = _MockTransferRepository();
    useCase = ChangePayment(mockRepository);
  });

  group('ChangePayment', () {
    test('should send the order and the method when called', () async {
      // Arrange
      when(
        () => mockRepository.changePayment(
          orderId: 'o1',
          method: PaymentMethod.cash,
        ),
      ).thenAnswer((_) async => const ApiSuccess(null));

      // Act
      final result = await useCase((orderId: 'o1', method: PaymentMethod.cash));

      // Assert
      expect(result, isA<ApiSuccess<void>>());
      verify(
        () => mockRepository.changePayment(
          orderId: 'o1',
          method: PaymentMethod.cash,
        ),
      ).called(1);
    });

    test('should pass the failure through when the change fails', () async {
      // Arrange
      const failure = ValidationFailure({'method': 'off'});
      when(
        () => mockRepository.changePayment(
          orderId: 'o1',
          method: PaymentMethod.instapay,
        ),
      ).thenAnswer((_) async => const ApiFailure(failure));

      // Act
      final result = await useCase((
        orderId: 'o1',
        method: PaymentMethod.instapay,
      ));

      // Assert
      expect(result, const ApiFailure<void>(failure));
    });
  });
}
