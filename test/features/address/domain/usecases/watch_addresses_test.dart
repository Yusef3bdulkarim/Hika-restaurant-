import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:hika_app/features/address/domain/repositories/addresses_repository.dart';
import 'package:hika_app/features/address/domain/usecases/watch_addresses.dart';
import 'package:mocktail/mocktail.dart';

class _MockAddressesRepository extends Mock implements AddressesRepository {}

void main() {
  late _MockAddressesRepository mockRepository;
  late WatchAddresses useCase;

  setUp(() {
    mockRepository = _MockAddressesRepository();
    useCase = WatchAddresses(mockRepository);
  });

  group('WatchAddresses', () {
    test('should forward the repository stream when called', () async {
      // Arrange
      final results = <ApiResult<AddressList>>[
        ApiSuccess(
          AddressList(
            addresses: [
              Address(
                id: 'a1',
                label: const HomeLabel(),
                areaId: 'city-a',
                description: 'شارع المحطة جنب الصيدلية',
                location: null,
                createdAt: DateTime.utc(2026, 12, 20),
              ),
            ],
            isFromServer: true,
          ),
        ),
        const ApiFailure(NetworkFailure()),
      ];
      when(() => mockRepository.watchAddresses('uid-1'))
          .thenAnswer((_) => Stream.fromIterable(results));

      // Act
      final values = await useCase('uid-1').toList();

      // Assert
      expect(values, results);
      verify(() => mockRepository.watchAddresses('uid-1')).called(1);
    });
  });
}
