import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/usecase/usecase.dart';
import 'package:hika_app/features/orders/domain/entities/receipt.dart';
import 'package:hika_app/features/orders/domain/repositories/receipt_repository.dart';
import 'package:hika_app/features/orders/domain/usecases/recover_receipt.dart';
import 'package:mocktail/mocktail.dart';

class _MockReceiptRepository extends Mock implements ReceiptRepository {}

const _picture = ReceiptPicture(path: '/cache/r.jpg', type: ReceiptType.jpeg);

void main() {
  late _MockReceiptRepository mockRepository;
  late RecoverReceipt useCase;

  setUp(() {
    mockRepository = _MockReceiptRepository();
    useCase = RecoverReceipt(mockRepository);
  });

  group('RecoverReceipt', () {
    test('should return the lost picture when there is one', () async {
      // Arrange
      when(() => mockRepository.recoverLost())
          .thenAnswer((_) async => const ApiSuccess(_picture));

      // Act
      final result = await useCase(const NoParams());

      // Assert
      expect(result, const ApiSuccess<ReceiptPicture?>(_picture));
    });

    test('should return null when there is no lost picture', () async {
      // Arrange
      when(() => mockRepository.recoverLost())
          .thenAnswer((_) async => const ApiSuccess(null));

      // Act
      final result = await useCase(const NoParams());

      // Assert
      expect(result, const ApiSuccess<ReceiptPicture?>(null));
    });

    test('should pass the failure through when the recovery fails', () async {
      // Arrange
      when(() => mockRepository.recoverLost())
          .thenAnswer((_) async => const ApiFailure(LaunchFailure()));

      // Act
      final result = await useCase(const NoParams());

      // Assert
      expect(result, const ApiFailure<ReceiptPicture?>(LaunchFailure()));
    });
  });
}
