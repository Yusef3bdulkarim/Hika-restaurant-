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

    group('slow profile read', () {
      late StreamController<String?> uids;
      late Completer<ApiResult<bool>> slowRead;

      setUp(() {
        uids = StreamController<String?>();
        slowRead = Completer<ApiResult<bool>>();
        when(() => mockAuthRepository.watchUid())
            .thenAnswer((_) => uids.stream);
        when(() => mockProfileRepository.hasProfile('uid-1'))
            .thenAnswer((_) => slowRead.future);
      });

      test(
        'should emit only null when the user signs out before the read ends',
        () async {
          // Arrange
          final values = useCase().toList();

          // Act
          uids.add('uid-1');
          await Future<void>.delayed(Duration.zero);
          uids.add(null);
          await Future<void>.delayed(Duration.zero);
          slowRead.complete(const ApiSuccess(false));
          await uids.close();

          // Assert
          expect(await values, [null]);
        },
      );

      test('should emit only the newer user when the uid changes before the read ends', () async {
        // Arrange
        when(() => mockProfileRepository.hasProfile('uid-2'))
            .thenAnswer((_) async => const ApiSuccess(true));
        final values = useCase().toList();

        // Act
        uids.add('uid-1');
        await Future<void>.delayed(Duration.zero);
        uids.add('uid-2');
        await Future<void>.delayed(Duration.zero);
        slowRead.complete(const ApiSuccess(false));
        await uids.close();

        // Assert
        expect(await values, [const AppUser(uid: 'uid-2', hasProfile: true)]);
      });
    });
  });
}
