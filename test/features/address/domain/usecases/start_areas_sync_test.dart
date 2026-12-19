import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/address/domain/repositories/delivery_areas_repository.dart';
import 'package:hika_app/features/address/domain/usecases/start_areas_sync.dart';
import 'package:mocktail/mocktail.dart';

class _MockDeliveryAreasRepository extends Mock
    implements DeliveryAreasRepository {}

void main() {
  late _MockDeliveryAreasRepository mockRepository;
  late StartAreasSync useCase;

  setUp(() {
    mockRepository = _MockDeliveryAreasRepository();
    useCase = StartAreasSync(mockRepository);
  });

  group('StartAreasSync', () {
    test('should call startSync on the repository when called', () {
      // Arrange
      when(() => mockRepository.startSync()).thenReturn(null);

      // Act
      useCase();

      // Assert
      verify(() => mockRepository.startSync()).called(1);
      verifyNoMoreInteractions(mockRepository);
    });
  });
}
