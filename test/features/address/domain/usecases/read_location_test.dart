import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/domain/entities/location_reading.dart';
import 'package:hika_app/features/address/domain/repositories/location_repository.dart';
import 'package:hika_app/features/address/domain/usecases/read_location.dart';
import 'package:mocktail/mocktail.dart';

class _MockLocationRepository extends Mock implements LocationRepository {}

void main() {
  late _MockLocationRepository mockRepository;
  late ReadLocation useCase;

  setUp(() {
    mockRepository = _MockLocationRepository();
    useCase = ReadLocation(mockRepository);
  });

  group('ReadLocation', () {
    const found = LocationFound(GeoLocation(lat: 27.1, lng: 29.2));

    test('should return the reading when the alert can show', () async {
      // Arrange
      when(() => mockRepository.locate(ask: true))
          .thenAnswer((_) async => const ApiSuccess(found));

      // Act
      final result = await useCase((ask: true));

      // Assert
      expect(result, const ApiSuccess<LocationReading>(found));
      verify(() => mockRepository.locate(ask: true)).called(1);
    });

    test('should return the reading when the alert cannot show', () async {
      // Arrange
      when(() => mockRepository.locate(ask: false))
          .thenAnswer((_) async => const ApiSuccess(LocationDenied()));

      // Act
      final result = await useCase((ask: false));

      // Assert
      expect(result, const ApiSuccess<LocationReading>(LocationDenied()));
      verify(() => mockRepository.locate(ask: false)).called(1);
    });

    test('should pass the failure through when the repository fails', () async {
      // Arrange
      when(() => mockRepository.locate(ask: true))
          .thenAnswer((_) async => const ApiFailure(ServerFailure()));

      // Act
      final result = await useCase((ask: true));

      // Assert
      expect(result, const ApiFailure<LocationReading>(ServerFailure()));
    });
  });
}
