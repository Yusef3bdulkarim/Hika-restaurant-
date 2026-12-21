import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/orders/domain/repositories/transfer_repository.dart';
import 'package:hika_app/features/orders/domain/usecases/cancel_waiting_order.dart';
import 'package:mocktail/mocktail.dart';

class _MockTransferRepository extends Mock implements TransferRepository {}

void main() {
  late _MockTransferRepository mockRepository;
  late CancelWaitingOrder useCase;

  setUp(() {
    mockRepository = _MockTransferRepository();
    useCase = CancelWaitingOrder(mockRepository);
  });

  group('CancelWaitingOrder', () {
    test(
      'should return the repository success when the cancel works',
      () async {
        // Arrange
        when(() => mockRepository.cancelWaiting('o1'))
            .thenAnswer((_) async => const ApiSuccess(null));

        // Act
        final result = await useCase('o1');

        // Assert
        expect(result, isA<ApiSuccess<void>>());
        verify(() => mockRepository.cancelWaiting('o1')).called(1);
      },
    );

    test('should pass the failure through when the cancel fails', () async {
      // Arrange
      const failure = ValidationFailure({'order': 'holdOver'});
      when(() => mockRepository.cancelWaiting('o1'))
          .thenAnswer((_) async => const ApiFailure(failure));

      // Act
      final result = await useCase('o1');

      // Assert
      expect(result, const ApiFailure<void>(failure));
    });
  });
}
