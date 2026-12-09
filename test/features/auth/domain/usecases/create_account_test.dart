import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:hika_app/features/auth/domain/usecases/create_account.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

const SignupInput _validInput = (
  firstName: 'Ali',
  lastName: 'Hassan',
  email: 'ali@hika.com',
  phone: '01012345678',
  password: 'pass1234',
);

void main() {
  late _MockAuthRepository mockRepository;
  late CreateAccount useCase;

  setUpAll(() => registerFallbackValue(_validInput));

  setUp(() {
    mockRepository = _MockAuthRepository();
    useCase = CreateAccount(mockRepository);
  });

  group('CreateAccount', () {
    test('should return ValidationFailure with field keys when the input is '
        'invalid', () async {
      // Arrange
      const input = (
        firstName: 'A',
        lastName: 'H',
        email: 'not-an-email',
        phone: '01012345678',
        password: 'short',
      );

      // Act
      final result = await useCase(input);

      // Assert
      expect(
        result,
        const ApiFailure<void>(
          ValidationFailure({
            'firstName': 'tooShort',
            'lastName': 'tooShort',
            'email': 'invalid',
            'password': 'tooShort',
          }),
        ),
      );
    });

    test('should not call the repository when the input is invalid', () async {
      // Act
      await useCase((
        firstName: '',
        lastName: '',
        email: '',
        phone: '',
        password: '',
      ));

      // Assert
      verifyNever(() => mockRepository.createAccount(any()));
    });

    test('should send normalized values when the input is valid', () async {
      // Arrange
      when(() => mockRepository.createAccount(any()))
          .thenAnswer((_) async => const ApiSuccess<void>(null));
      const input = (
        firstName: '  Ali ',
        lastName: ' Hassan  ',
        email: ' Ali@Hika.COM ',
        phone: '٠١٠ ١٢٣٤ ٥٦٧٨',
        password: ' pass 1234 ',
      );

      // Act
      await useCase(input);

      // Assert
      verify(
        () => mockRepository.createAccount((
          firstName: 'Ali',
          lastName: 'Hassan',
          email: 'ali@hika.com',
          phone: '01012345678',
          password: ' pass 1234 ',
        )),
      ).called(1);
    });

    test('should return success when the repository succeeds', () async {
      // Arrange
      when(() => mockRepository.createAccount(any()))
          .thenAnswer((_) async => const ApiSuccess<void>(null));

      // Act
      final result = await useCase(_validInput);

      // Assert
      expect(result, const ApiSuccess<void>(null));
    });

    test('should pass the failure through when the repository fails', () async {
      // Arrange
      when(() => mockRepository.createAccount(any()))
          .thenAnswer((_) async => const ApiFailure<void>(NetworkFailure()));

      // Act
      final result = await useCase(_validInput);

      // Assert
      expect(result, const ApiFailure<void>(NetworkFailure()));
    });
  });
}
