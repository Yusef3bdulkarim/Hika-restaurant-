import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/auth/domain/repositories/profile_repository.dart';
import 'package:hika_app/features/auth/domain/usecases/get_account_phone.dart';
import 'package:mocktail/mocktail.dart';

class _MockProfileRepository extends Mock implements ProfileRepository {}

void main() {
  const uid = 'user-1';
  const phone = '01012345678';

  late _MockProfileRepository mockRepository;
  late GetAccountPhone useCase;

  setUp(() {
    mockRepository = _MockProfileRepository();
    useCase = GetAccountPhone(mockRepository);
  });

  group('GetAccountPhone', () {
    test('should return the phone when the repository finds it', () async {
      // Arrange
      when(() => mockRepository.accountPhone(uid))
          .thenAnswer((_) async => const ApiSuccess(phone));

      // Act
      final result = await useCase(uid);

      // Assert
      expect(result, const ApiSuccess<String>(phone));
      verify(() => mockRepository.accountPhone(uid)).called(1);
    });

    test('should pass the failure through when the repository fails', () async {
      // Arrange
      when(() => mockRepository.accountPhone(uid))
          .thenAnswer((_) async => const ApiFailure(NotFoundFailure()));

      // Act
      final result = await useCase(uid);

      // Assert
      expect(result, const ApiFailure<String>(NotFoundFailure()));
    });
  });
}
