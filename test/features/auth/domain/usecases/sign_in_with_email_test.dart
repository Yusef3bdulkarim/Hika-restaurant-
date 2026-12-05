import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:hika_app/features/auth/domain/usecases/sign_in_with_email.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late _MockAuthRepository mockRepository;
  late SignInWithEmail useCase;

  setUp(() {
    mockRepository = _MockAuthRepository();
    useCase = SignInWithEmail(mockRepository);
  });

  void stubSignIn(ApiResult<void> result) => when(
    () => mockRepository.signIn(
      email: any(named: 'email'),
      password: any(named: 'password'),
    ),
  ).thenAnswer((_) async => result);

  group('SignInWithEmail', () {
    test('should send a trimmed lowercase email and the password as typed '
        'when called', () async {
      // Arrange
      stubSignIn(const ApiSuccess<void>(null));

      // Act
      await useCase((email: ' Ali@Hika.COM ', password: ' pass 1234 '));

      // Assert
      verify(
        () => mockRepository.signIn(
          email: 'ali@hika.com',
          password: ' pass 1234 ',
        ),
      ).called(1);
    });

    test('should return success when the repository succeeds', () async {
      // Arrange
      stubSignIn(const ApiSuccess<void>(null));

      // Act
      final result = await useCase((
        email: 'ali@hika.com',
        password: 'pass1234',
      ));

      // Assert
      expect(result, const ApiSuccess<void>(null));
    });

    test('should pass the failure through when the repository fails', () async {
      // Arrange
      stubSignIn(const ApiFailure<void>(ServerFailure()));

      // Act
      final result = await useCase((
        email: 'ali@hika.com',
        password: 'pass1234',
      ));

      // Assert
      expect(result, const ApiFailure<void>(ServerFailure()));
    });
  });
}
