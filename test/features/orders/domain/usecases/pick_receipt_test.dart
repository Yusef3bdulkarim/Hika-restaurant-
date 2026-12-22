import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/orders/domain/entities/receipt.dart';
import 'package:hika_app/features/orders/domain/repositories/receipt_repository.dart';
import 'package:hika_app/features/orders/domain/usecases/pick_receipt.dart';
import 'package:mocktail/mocktail.dart';

class _MockReceiptRepository extends Mock implements ReceiptRepository {}

const _picture = ReceiptPicture(path: '/cache/r.png', type: ReceiptType.png);

void main() {
  late _MockReceiptRepository mockRepository;
  late PickReceipt useCase;

  setUp(() {
    mockRepository = _MockReceiptRepository();
    useCase = PickReceipt(mockRepository);
  });

  group('PickReceipt', () {
    test(
      'should return the picture when one is chosen from the given source',
      () async {
        // Arrange
        when(() => mockRepository.pick(ReceiptSource.camera))
            .thenAnswer((_) async => const ApiSuccess(_picture));

        // Act
        final result = await useCase(ReceiptSource.camera);

        // Assert
        expect(result, const ApiSuccess<ReceiptPicture?>(_picture));
        verify(() => mockRepository.pick(ReceiptSource.camera)).called(1);
      },
    );

    test('should return null when nothing was chosen', () async {
      // Arrange
      when(() => mockRepository.pick(ReceiptSource.gallery))
          .thenAnswer((_) async => const ApiSuccess(null));

      // Act
      final result = await useCase(ReceiptSource.gallery);

      // Assert
      expect(result, const ApiSuccess<ReceiptPicture?>(null));
    });

    test('should pass the failure through when the pick fails', () async {
      // Arrange
      const failure = ValidationFailure({'picture': 'bad'});
      when(() => mockRepository.pick(ReceiptSource.gallery))
          .thenAnswer((_) async => const ApiFailure(failure));

      // Act
      final result = await useCase(ReceiptSource.gallery);

      // Assert
      expect(result, const ApiFailure<ReceiptPicture?>(failure));
    });
  });
}
