import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:hika_app/features/auth/domain/repositories/profile_repository.dart';
import 'package:hika_app/features/auth/domain/usecases/watch_session.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockProfileRepository extends Mock implements ProfileRepository {}

void main() {
  late _MockAuthRepository mockAuthRepository;
  late _MockProfileRepository mockProfileRepository;
  late WatchSession useCase;

  setUp(() {
    mockAuthRepository = _MockAuthRepository();
    mockProfileRepository = _MockProfileRepository();
    useCase = WatchSession(mockAuthRepository, mockProfileRepository);
  });

  void givenUids(List<String?> uids) {
    when(() => mockAuthRepository.watchUid())
        .thenAnswer((_) => Stream.fromIterable(uids));
  }

  group('WatchSession', () {
    test(
      'should emit null without a profile read when the user is a guest',
      () async {
        // Arrange
        givenUids([null]);

        // Act
        final values = await useCase().toList();

        // Assert
        expect(values, [null]);
        verifyNever(() => mockProfileRepository.hasProfile(any()));
      },
    );

    test('should emit a user with a profile when the profile exists', () async {
      // Arrange
      givenUids(['uid-1']);
      when(() => mockProfileRepository.hasProfile('uid-1'))
          .thenAnswer((_) async => const ApiSuccess(true));

      // Act
      final values = await useCase().toList();

      // Assert
      expect(values, [const AppUser(uid: 'uid-1', hasProfile: true)]);
    });

    test(
      'should emit a user without a profile when the profile is missing',
      () async {
        // Arrange
        givenUids(['uid-1']);
        when(() => mockProfileRepository.hasProfile('uid-1'))
            .thenAnswer((_) async => const ApiSuccess(false));

        // Act
        final values = await useCase().toList();

        // Assert
        expect(values, [const AppUser(uid: 'uid-1', hasProfile: false)]);
      },
    );

    test(
      'should emit a user with a profile when the profile read fails',
      () async {
        // Arrange
        givenUids(['uid-1']);
        when(() => mockProfileRepository.hasProfile('uid-1'))
            .thenAnswer((_) async => const ApiFailure(NetworkFailure()));

        // Act
        final values = await useCase().toList();

        // Assert
        expect(values, [const AppUser(uid: 'uid-1', hasProfile: true)]);
      },
    );

    test('should keep the session order when a profile read is slow', () async {
      // Arrange
      final slowRead = Completer<ApiResult<bool>>();
      givenUids(['uid-1', null]);
      when(() => mockProfileRepository.hasProfile('uid-1'))
          .thenAnswer((_) => slowRead.future);

      // Act
      final values = useCase().toList();
      await Future<void>.delayed(Duration.zero);
      slowRead.complete(const ApiSuccess(false));

      // Assert
      expect(await values, [
        const AppUser(uid: 'uid-1', hasProfile: false),
        null,
      ]);
    });
  });
}
