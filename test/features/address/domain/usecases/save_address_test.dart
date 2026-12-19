import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/domain/repositories/addresses_repository.dart';
import 'package:hika_app/features/address/domain/usecases/save_address.dart';
import 'package:mocktail/mocktail.dart';

class _MockAddressesRepository extends Mock implements AddressesRepository {}

AddressDraft _draft({
  AddressLabel label = const HomeLabel(),
  String description = 'شارع المحطة جنب الصيدلية',
}) => AddressDraft(
  id: 'a1',
  label: label,
  areaId: 'city-a',
  description: description,
  location: const GeoLocation(lat: 27.1, lng: 29.2),
);

void main() {
  late _MockAddressesRepository mockRepository;
  late SaveAddress useCase;

  setUpAll(() => registerFallbackValue(_draft()));

  setUp(() {
    mockRepository = _MockAddressesRepository();
    useCase = SaveAddress(mockRepository);
  });

  group('SaveAddress', () {
    /// Saves [draft] and gives back what the repository received.
    Future<AddressDraft> sent(AddressDraft draft) async {
      when(() => mockRepository.save(any()))
          .thenAnswer((_) async => const ApiSuccess(null));
      await useCase((draft: draft, restoreCreatedAt: null));
      return verify(() => mockRepository.save(captureAny())).captured.single
          as AddressDraft;
    }

    test('should return the repository success when the save works', () async {
      // Arrange
      when(() => mockRepository.save(_draft()))
          .thenAnswer((_) async => const ApiSuccess(null));

      // Act
      final result = await useCase((draft: _draft(), restoreCreatedAt: null));

      // Assert
      expect(result, isA<ApiSuccess<void>>());
    });

    test('should pass the failure through when the save fails', () async {
      // Arrange
      const failure = ValidationFailure({'name': 'taken'});
      when(() => mockRepository.save(_draft()))
          .thenAnswer((_) async => const ApiFailure(failure));

      // Act
      final result = await useCase((draft: _draft(), restoreCreatedAt: null));

      // Assert
      expect(result, const ApiFailure<void>(failure));
    });

    test('should send the old creation time when it is given', () async {
      // Arrange
      final createdAt = DateTime.utc(2026, 12, 19);
      when(() => mockRepository.save(_draft(), restoreCreatedAt: createdAt))
          .thenAnswer((_) async => const ApiSuccess(null));

      // Act
      await useCase((draft: _draft(), restoreCreatedAt: createdAt));

      // Assert
      verify(() => mockRepository.save(_draft(), restoreCreatedAt: createdAt))
          .called(1);
    });

    test('should send only the description cleaned when it is not', () async {
      // Act
      final draft = await sent(
        _draft(description: '  شارع المحطة\n\nجنب   الصيدلية\u200F '),
      );

      // Assert
      expect(draft, _draft());
    });

    test('should send the typed name cleaned when it is not', () async {
      // Act
      final draft = await sent(
        _draft(label: const OtherLabel(' بيت\u200B   جدتي ')),
      );

      // Assert
      expect(draft, _draft(label: const OtherLabel('بيت جدتي')));
    });

    for (final label in const [HomeLabel(), WorkLabel()]) {
      test('should keep the label when it is $label', () async {
        // Act
        final draft = await sent(_draft(label: label));

        // Assert
        expect(draft, _draft(label: label));
      });
    }
  });
}
