import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/orders/domain/entities/kept_transfer.dart';
import 'package:hika_app/features/orders/domain/repositories/kept_transfer_repository.dart';
import 'package:hika_app/features/orders/domain/usecases/save_kept_transfer.dart';
import 'package:mocktail/mocktail.dart';

class _MockKeptTransferRepository extends Mock
    implements KeptTransferRepository {}

const _kept = KeptTransfer(
  orderId: 'o1',
  picture: null,
  file: null,
  sender: '',
);

void main() {
  late _MockKeptTransferRepository mockRepository;
  late SaveKeptTransfer useCase;

  setUp(() {
    mockRepository = _MockKeptTransferRepository();
    useCase = SaveKeptTransfer(mockRepository);
  });

  group('SaveKeptTransfer', () {
    test('should keep the transfer for the uid when called', () async {
      // Arrange
      when(() => mockRepository.save('uid-1', _kept))
          .thenAnswer((_) async => const ApiSuccess(null));

      // Act
      final result = await useCase((uid: 'uid-1', kept: _kept));

      // Assert
      expect(result, const ApiSuccess<void>(null));
      verify(() => mockRepository.save('uid-1', _kept)).called(1);
    });

    test('should pass the failure through when the save fails', () async {
      // Arrange
      when(() => mockRepository.save('uid-1', _kept))
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      // Act
      final result = await useCase((uid: 'uid-1', kept: _kept));

      // Assert
      expect(result, const ApiFailure<void>(CacheFailure()));
    });
  });
}
