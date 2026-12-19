import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';
import 'package:hika_app/features/address/domain/repositories/delivery_place_repository.dart';
import 'package:hika_app/features/address/domain/usecases/save_delivery_place.dart';
import 'package:mocktail/mocktail.dart';

class _MockDeliveryPlaceRepository extends Mock
    implements DeliveryPlaceRepository {}

void main() {
  late _MockDeliveryPlaceRepository mockRepository;
  late SaveDeliveryPlace useCase;

  setUp(() {
    mockRepository = _MockDeliveryPlaceRepository();
    useCase = SaveDeliveryPlace(mockRepository);
  });

  group('SaveDeliveryPlace', () {
    const place = AreaPlace('city-a');

    test('should return the repository success when called', () async {
      // Arrange
      when(() => mockRepository.save('uid-1', place))
          .thenAnswer((_) async => const ApiSuccess(null));

      // Act
      final result = await useCase((uid: 'uid-1', place: place));

      // Assert
      expect(result, isA<ApiSuccess<void>>());
      verify(() => mockRepository.save('uid-1', place)).called(1);
    });

    test('should pass the failure through when the save fails', () async {
      // Arrange
      when(() => mockRepository.save('uid-1', place))
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      // Act
      final result = await useCase((uid: 'uid-1', place: place));

      // Assert
      expect(result, const ApiFailure<void>(CacheFailure()));
    });
  });
}
