import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';
import 'package:hika_app/features/address/domain/repositories/delivery_place_repository.dart';
import 'package:hika_app/features/address/domain/usecases/load_delivery_place.dart';
import 'package:mocktail/mocktail.dart';

class _MockDeliveryPlaceRepository extends Mock
    implements DeliveryPlaceRepository {}

void main() {
  late _MockDeliveryPlaceRepository mockRepository;
  late LoadDeliveryPlace useCase;

  setUp(() {
    mockRepository = _MockDeliveryPlaceRepository();
    useCase = LoadDeliveryPlace(mockRepository);
  });

  group('LoadDeliveryPlace', () {
    test(
      'should return the saved place when the repository loads it',
      () async {
        // Arrange
        const place = AddressPlace(addressId: 'a1', areaId: 'city-a');
        when(() => mockRepository.load('uid-1'))
            .thenAnswer((_) async => const ApiSuccess(place));

        // Act
        final result = await useCase('uid-1');

        // Assert
        expect(result, const ApiSuccess<DeliveryPlace>(place));
        verify(() => mockRepository.load('uid-1')).called(1);
      },
    );

    test('should pass the failure through when the repository fails', () async {
      // Arrange
      when(() => mockRepository.load('uid-1'))
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      // Act
      final result = await useCase('uid-1');

      // Assert
      expect(result, const ApiFailure<DeliveryPlace>(CacheFailure()));
    });
  });
}
