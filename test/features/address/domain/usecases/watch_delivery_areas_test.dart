import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/domain/repositories/delivery_areas_repository.dart';
import 'package:hika_app/features/address/domain/usecases/watch_delivery_areas.dart';
import 'package:mocktail/mocktail.dart';

class _MockDeliveryAreasRepository extends Mock
    implements DeliveryAreasRepository {}

void main() {
  late _MockDeliveryAreasRepository mockRepository;
  late WatchDeliveryAreas useCase;

  setUp(() {
    mockRepository = _MockDeliveryAreasRepository();
    useCase = WatchDeliveryAreas(mockRepository);
  });

  group('WatchDeliveryAreas', () {
    test('should forward the repository stream when called', () async {
      // Arrange
      const results = <ApiResult<List<DeliveryArea>>>[
        ApiSuccess([
          DeliveryArea(
            id: 'city-a',
            name: 'وسط البلد',
            group: AreaGroup.city,
            fee: FixedFee(amount: 20, minutes: 30),
            minOrder: 0,
            isOpen: true,
            center: GeoLocation(lat: 27.1, lng: 29.2),
            limitKm: 1,
          ),
        ]),
        ApiFailure(NetworkFailure()),
      ];
      when(() => mockRepository.watchAreas())
          .thenAnswer((_) => Stream.fromIterable(results));

      // Act
      final values = await useCase().toList();

      // Assert
      expect(values, results);
      verify(() => mockRepository.watchAreas()).called(1);
    });
  });
}
