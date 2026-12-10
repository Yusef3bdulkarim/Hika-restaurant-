import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/auth/domain/repositories/profile_repository.dart';
import 'package:hika_app/features/auth/domain/usecases/complete_profile.dart';
import 'package:mocktail/mocktail.dart';

class _MockProfileRepository extends Mock implements ProfileRepository {}

void main() {
  late _MockProfileRepository mockRepository;
  late CompleteProfile useCase;

  setUp(() {
    mockRepository = _MockProfileRepository();
    useCase = CompleteProfile(mockRepository);
  });

  group('CompleteProfile', () {
    test('should save the phone when it is valid', () async {
      // Arrange
      when(() => mockRepository.completeProfile('01012345678'))
          .thenAnswer((_) async => const ApiSuccess(null));

      // Act
      final result = await useCase('01012345678');

      // Assert
      expect(result, const ApiSuccess<void>(null));
      verify(() => mockRepository.completeProfile('01012345678')).called(1);
    });

    test(
      'should send ASCII digits when the phone has Arabic-Indic digits',
      () async {
        // Arrange
        when(() => mockRepository.completeProfile(any()))
            .thenAnswer((_) async => const ApiSuccess(null));

        // Act
        await useCase('٠١٠ ١٢٣٤ ٥٦٧٨');

        // Assert
        verify(() => mockRepository.completeProfile('01012345678')).called(1);
      },
    );

    test(
      'should return an invalid phone failure without calling the repository '
      'when the phone is invalid',
      () async {
        // Act
        final result = await useCase('0101234');

        // Assert
        expect(
          result,
          const ApiFailure<void>(ValidationFailure({'phone': 'invalid'})),
        );
        verifyNever(() => mockRepository.completeProfile(any()));
      },
    );

    test('should pass the failure through when the repository fails', () async {
      // Arrange
      when(() => mockRepository.completeProfile(any())).thenAnswer(
        (_) async => const ApiFailure(ValidationFailure({'phone': 'taken'})),
      );

      // Act
      final result = await useCase('01012345678');

      // Assert
      expect(
        result,
        const ApiFailure<void>(ValidationFailure({'phone': 'taken'})),
      );
    });
  });
}
