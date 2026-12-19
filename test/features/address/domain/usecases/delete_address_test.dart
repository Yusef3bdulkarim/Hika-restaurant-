import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/address/domain/repositories/addresses_repository.dart';
import 'package:hika_app/features/address/domain/usecases/delete_address.dart';
import 'package:mocktail/mocktail.dart';

class _MockAddressesRepository extends Mock implements AddressesRepository {}

void main() {
  late _MockAddressesRepository mockRepository;
  late DeleteAddress useCase;

  setUp(() {
    mockRepository = _MockAddressesRepository();
    useCase = DeleteAddress(mockRepository);
  });

  group('DeleteAddress', () {
    test('should return the repository success when called', () async {
      // Arrange
      when(() => mockRepository.delete('a1'))
          .thenAnswer((_) async => const ApiSuccess(null));

      // Act
      final result = await useCase('a1');

      // Assert
      expect(result, isA<ApiSuccess<void>>());
      verify(() => mockRepository.delete('a1')).called(1);
    });

    test('should pass the failure through when the delete fails', () async {
      // Arrange
      when(() => mockRepository.delete('a1'))
          .thenAnswer((_) async => const ApiFailure(NetworkFailure()));

      // Act
      final result = await useCase('a1');

      // Assert
      expect(result, const ApiFailure<void>(NetworkFailure()));
    });
  });
}
