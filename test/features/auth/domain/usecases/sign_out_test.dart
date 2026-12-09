import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/usecase/usecase.dart';
import 'package:hika_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:hika_app/features/auth/domain/usecases/sign_out.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late _MockAuthRepository mockRepository;
  late SignOut useCase;

  setUp(() {
    mockRepository = _MockAuthRepository();
    useCase = SignOut(mockRepository);
  });

  group('SignOut', () {
    test('should return success when the repository signs out', () async {
      // Arrange
      when(() => mockRepository.signOut())
          .thenAnswer((_) async => const ApiSuccess(null));

      // Act
      final result = await useCase(const NoParams());

      // Assert
      expect(result, const ApiSuccess<void>(null));
      verify(() => mockRepository.signOut()).called(1);
    });

    test('should pass the failure through when the repository fails', () async {
      // Arrange
      when(() => mockRepository.signOut())
          .thenAnswer((_) async => const ApiFailure(NetworkFailure()));

      // Act
      final result = await useCase(const NoParams());

      // Assert
      expect(result, const ApiFailure<void>(NetworkFailure()));
    });
  });
}
