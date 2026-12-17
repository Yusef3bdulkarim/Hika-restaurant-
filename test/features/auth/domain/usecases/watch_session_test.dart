import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/domain/entities/session.dart';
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

  void givenChanges(List<({String? uid, String? name, bool lost})> changes) {
    when(() => mockAuthRepository.watchUser())
        .thenAnswer((_) => Stream.fromIterable(changes));
  }

  group('WatchSession', () {
    test(
      'should emit a guest not lost without a profile read when the user is a '
      'guest',
      () async {
        // Arrange
        givenChanges([(uid: null, name: null, lost: false)]);

        // Act
        final values = await useCase().toList();

        // Assert
        expect(values, [const SessionGuest()]);
        verifyNever(() => mockProfileRepository.hasProfile(any()));
      },
    );

    test(
      'should emit a lost guest when the user without a profile drops',
      () async {
        // Arrange
        givenChanges([
          (uid: 'uid-1', name: null, lost: false),
          (uid: null, name: null, lost: true),
        ]);
        when(() => mockProfileRepository.hasProfile('uid-1'))
            .thenAnswer((_) async => const ApiSuccess(false));

        // Act
        final values = await useCase().toList();

        // Assert
        expect(values, [
          const SessionUser(AppUser(uid: 'uid-1', hasProfile: false)),
          const SessionGuest(lost: true),
        ]);
      },
    );

    test('should emit a user with a profile when the profile exists', () async {
      // Arrange
      givenChanges([(uid: 'uid-1', name: null, lost: false)]);
      when(() => mockProfileRepository.hasProfile('uid-1'))
          .thenAnswer((_) async => const ApiSuccess(true));

      // Act
      final values = await useCase().toList();

      // Assert
      expect(values, [
        const SessionUser(AppUser(uid: 'uid-1', hasProfile: true)),
      ]);
    });

    test(
      'should emit the user with the name when the account has one',
      () async {
        // Arrange
        givenChanges([(uid: 'uid-1', name: 'أحمد علي', lost: false)]);
        when(() => mockProfileRepository.hasProfile('uid-1'))
            .thenAnswer((_) async => const ApiSuccess(true));

        // Act
        final values = await useCase().toList();

        // Assert
        expect(values, [
          const SessionUser(
            AppUser(uid: 'uid-1', hasProfile: true, name: 'أحمد علي'),
          ),
        ]);
      },
    );

    test(
      'should emit a user without a profile when the profile is missing',
      () async {
        // Arrange
        givenChanges([(uid: 'uid-1', name: null, lost: false)]);
        when(() => mockProfileRepository.hasProfile('uid-1'))
            .thenAnswer((_) async => const ApiSuccess(false));

        // Act
        final values = await useCase().toList();

        // Assert
        expect(values, [
          const SessionUser(AppUser(uid: 'uid-1', hasProfile: false)),
        ]);
      },
    );

    test(
      'should emit a user with a profile when the profile read fails',
      () async {
        // Arrange
        givenChanges([(uid: 'uid-1', name: null, lost: false)]);
        when(() => mockProfileRepository.hasProfile('uid-1'))
            .thenAnswer((_) async => const ApiFailure(NetworkFailure()));

        // Act
        final values = await useCase().toList();

        // Assert
        expect(values, [
          const SessionUser(AppUser(uid: 'uid-1', hasProfile: true)),
        ]);
      },
    );

    group('slow profile read', () {
      late StreamController<({String? uid, String? name, bool lost})> uids;
      late Completer<ApiResult<bool>> slowRead;

      setUp(() {
        uids = StreamController<({String? uid, String? name, bool lost})>();
        slowRead = Completer<ApiResult<bool>>();
        when(() => mockAuthRepository.watchUser())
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
          uids.add((uid: 'uid-1', name: null, lost: false));
          await Future<void>.delayed(Duration.zero);
          uids.add((uid: null, name: null, lost: false));
          await Future<void>.delayed(Duration.zero);
          slowRead.complete(const ApiSuccess(false));
          await uids.close();

          // Assert
          expect(await values, [const SessionGuest()]);
        },
      );

      test('should emit only the newer user when the uid changes before the read ends', () async {
        // Arrange
        when(() => mockProfileRepository.hasProfile('uid-2'))
            .thenAnswer((_) async => const ApiSuccess(true));
        final values = useCase().toList();

        // Act
        uids.add((uid: 'uid-1', name: null, lost: false));
        await Future<void>.delayed(Duration.zero);
        uids.add((uid: 'uid-2', name: null, lost: false));
        await Future<void>.delayed(Duration.zero);
        slowRead.complete(const ApiSuccess(false));
        await uids.close();

        // Assert
        expect(await values, [
          const SessionUser(AppUser(uid: 'uid-2', hasProfile: true)),
        ]);
      });
    });
  });
}
