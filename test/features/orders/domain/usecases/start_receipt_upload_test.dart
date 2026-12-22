import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/orders/domain/repositories/transfer_repository.dart';
import 'package:hika_app/features/orders/domain/usecases/start_receipt_upload.dart';
import 'package:mocktail/mocktail.dart';

class _MockTransferRepository extends Mock implements TransferRepository {}

void main() {
  late _MockTransferRepository mockRepository;
  late StartReceiptUpload useCase;

  setUp(() {
    mockRepository = _MockTransferRepository();
    useCase = StartReceiptUpload(mockRepository);
  });

  group('StartReceiptUpload', () {
    test('should return the file name when the upload starts', () async {
      // Arrange
      when(() => mockRepository.startUpload('o1'))
          .thenAnswer((_) async => const ApiSuccess('receipts/o1/1.jpg'));

      // Act
      final result = await useCase('o1');

      // Assert
      expect(result, const ApiSuccess<String>('receipts/o1/1.jpg'));
      verify(() => mockRepository.startUpload('o1')).called(1);
    });

    test('should pass the failure through when the start fails', () async {
      // Arrange
      const failure = ValidationFailure({'order': 'notWaiting'});
      when(() => mockRepository.startUpload('o1'))
          .thenAnswer((_) async => const ApiFailure(failure));

      // Act
      final result = await useCase('o1');

      // Assert
      expect(result, const ApiFailure<String>(failure));
    });
  });
}
