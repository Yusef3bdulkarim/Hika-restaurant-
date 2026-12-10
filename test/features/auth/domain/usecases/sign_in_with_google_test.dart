import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/usecase/usecase.dart';
import 'package:hika_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:hika_app/features/auth/domain/usecases/sign_in_with_google.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late _MockAuthRepository mockRepository;
  late SignInWithGoogle useCase;

  setUp(() {
    mockRepository = _MockAuthRepository();
    useCase = SignInWithGoogle(mockRepository);
  });

  group('SignInWithGoogle', () {
    test('should return the uid when the repository signs in', () async {
      // Arrange
      when(() => mockRepository.signInWithGoogle())
          .thenAnswer((_) async => const ApiSuccess('uid-1'));

      // Act
      final result = await useCase(const NoParams());

      // Assert
      expect(result, const ApiSuccess('uid-1'));
      verify(() => mockRepository.signInWithGoogle()).called(1);
    });

    test('should pass the failure through when the repository fails', () async {
      // Arrange
      when(() => mockRepository.signInWithGoogle())
          .thenAnswer((_) async => const ApiFailure(CancelledFailure()));

      // Act
      final result = await useCase(const NoParams());

      // Assert
      expect(result, const ApiFailure<String>(CancelledFailure()));
    });
  });
}
