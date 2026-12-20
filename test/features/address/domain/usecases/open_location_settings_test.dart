import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/address/domain/entities/location_reading.dart';
import 'package:hika_app/features/address/domain/repositories/location_repository.dart';
import 'package:hika_app/features/address/domain/usecases/open_location_settings.dart';
import 'package:mocktail/mocktail.dart';

class _MockLocationRepository extends Mock implements LocationRepository {}

void main() {
  late _MockLocationRepository mockRepository;
  late OpenLocationSettings useCase;

  setUp(() {
    mockRepository = _MockLocationRepository();
    useCase = OpenLocationSettings(mockRepository);
  });

  group('OpenLocationSettings', () {
    for (final page in LocationSettingsPage.values) {
      test('should open its page when given ${page.name}', () async {
        // Arrange
        when(() => mockRepository.openSettings(page))
            .thenAnswer((_) async => const ApiSuccess(null));

        // Act
        final result = await useCase(page);

        // Assert
        expect(result, isA<ApiSuccess<void>>());
        verify(() => mockRepository.openSettings(page)).called(1);
      });
    }

    test(
      'should pass the failure through when the page does not open',
      () async {
        // Arrange
        when(() => mockRepository.openSettings(LocationSettingsPage.app))
            .thenAnswer((_) async => const ApiFailure(LaunchFailure()));

        // Act
        final result = await useCase(LocationSettingsPage.app);

        // Assert
        expect(result, const ApiFailure<void>(LaunchFailure()));
      },
    );
  });
}
