import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/orders/domain/repositories/transfer_repository.dart';
import 'package:hika_app/features/orders/domain/usecases/submit_receipt.dart';
import 'package:mocktail/mocktail.dart';

class _MockTransferRepository extends Mock implements TransferRepository {}

void main() {
  late _MockTransferRepository mockRepository;
  late SubmitReceipt useCase;

  setUp(() {
    mockRepository = _MockTransferRepository();
    useCase = SubmitReceipt(mockRepository);
  });

  group('SubmitReceipt', () {
    test('should send the order, file and sender when all are given', () async {
      // Arrange
      when(
        () => mockRepository.submitReceipt(
          orderId: 'o1',
          file: 'receipts/o1/1.jpg',
          sender: '01012345678',
        ),
      ).thenAnswer((_) async => const ApiSuccess(null));

      // Act
      final result = await useCase((
        orderId: 'o1',
        file: 'receipts/o1/1.jpg',
        sender: '01012345678',
      ));

      // Assert
      expect(result, isA<ApiSuccess<void>>());
      verify(
        () => mockRepository.submitReceipt(
          orderId: 'o1',
          file: 'receipts/o1/1.jpg',
          sender: '01012345678',
        ),
      ).called(1);
    });

    test('should send a null sender when none is given', () async {
      // Arrange
      when(
        () => mockRepository.submitReceipt(
          orderId: any(named: 'orderId'),
          file: any(named: 'file'),
          sender: any(named: 'sender'),
        ),
      ).thenAnswer((_) async => const ApiSuccess(null));

      // Act
      await useCase((orderId: 'o1', file: 'receipts/o1/1.jpg', sender: null));

      // Assert
      final sender = verify(
        () => mockRepository.submitReceipt(
          orderId: 'o1',
          file: 'receipts/o1/1.jpg',
          sender: captureAny(named: 'sender'),
        ),
      ).captured.single;
      expect(sender, isNull);
    });

    test('should pass the failure through when the submit fails', () async {
      // Arrange
      const failure = ValidationFailure({'picture': 'missing'});
      when(
        () => mockRepository.submitReceipt(
          orderId: any(named: 'orderId'),
          file: any(named: 'file'),
          sender: any(named: 'sender'),
        ),
      ).thenAnswer((_) async => const ApiFailure(failure));

      // Act
      final result = await useCase((
        orderId: 'o1',
        file: 'receipts/o1/1.jpg',
        sender: null,
      ));

      // Assert
      expect(result, const ApiFailure<void>(failure));
    });
  });
}
