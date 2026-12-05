import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:hika_app/features/auth/domain/usecases/watch_session.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late MockAuthRepository mockRepository;
  late WatchSession useCase;

  setUp(() {
    mockRepository = MockAuthRepository();
    useCase = WatchSession(mockRepository);
  });

  group('WatchSession', () {
    test('should forward the repository session stream when called', () {
      const user = AppUser(uid: 'uid-1');
      when(() => mockRepository.watchSession())
          .thenAnswer((_) => Stream.fromIterable([null, user, null]));

      final stream = useCase();

      expect(stream, emitsInOrder(<Object?>[null, user, null, emitsDone]));
      verify(() => mockRepository.watchSession()).called(1);
    });
  });
}
