import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/orders/domain/repositories/kept_transfer_repository.dart';
import 'package:hika_app/features/orders/domain/usecases/forget_kept_transfer.dart';
import 'package:mocktail/mocktail.dart';

class _MockKeptTransferRepository extends Mock
    implements KeptTransferRepository {}

void main() {
  late _MockKeptTransferRepository mockRepository;
  late ForgetKeptTransfer useCase;

  setUp(() {
    mockRepository = _MockKeptTransferRepository();
    useCase = ForgetKeptTransfer(mockRepository);
  });

  group('ForgetKeptTransfer', () {
    test('should remove the kept transfer of the uid when called', () async {
      // Arrange
      when(() => mockRepository.remove('uid-1'))
          .thenAnswer((_) async => const ApiSuccess(null));

      // Act
      final result = await useCase('uid-1');

      // Assert
      expect(result, const ApiSuccess<void>(null));
      verify(() => mockRepository.remove('uid-1')).called(1);
    });

    test('should pass the failure through when the remove fails', () async {
      // Arrange
      when(() => mockRepository.remove('uid-1'))
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      // Act
      final result = await useCase('uid-1');

      // Assert
      expect(result, const ApiFailure<void>(CacheFailure()));
    });
  });
}
