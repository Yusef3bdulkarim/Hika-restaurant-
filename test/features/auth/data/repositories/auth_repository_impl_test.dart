import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/auth/data/data_sources/auth_remote_data_source.dart';
import 'package:hika_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}

class _MockUser extends Mock implements User {}

void main() {
  late _MockAuthRemoteDataSource mockDataSource;
  late StreamController<User?> controller;
  late AuthRepositoryImpl repository;

  setUp(() {
    mockDataSource = _MockAuthRemoteDataSource();
    controller = StreamController<User?>();
    when(() => mockDataSource.authStateChanges())
        .thenAnswer((_) => controller.stream);
    repository = AuthRepositoryImpl(mockDataSource);
  });

  // Not awaited: close() never completes when no test listened to the stream.
  tearDown(() => unawaited(controller.close()));

  _MockUser userWithUid(String uid) {
    final user = _MockUser();
    when(() => user.uid).thenReturn(uid);
    return user;
  }

  group('AuthRepositoryImpl', () {
    group('watchUid', () {
      test('should emit the uid when Firebase has a user', () {
        // Arrange
        final user = userWithUid('uid-1');

        // Act
        final stream = repository.watchUid();

        // Assert
        expect(stream, emits((uid: 'uid-1', lost: false)));
        controller.add(user);
      });

      test('should emit a guest not lost when the first value has no user', () {
        // Act
        final stream = repository.watchUid();

        // Assert
        expect(stream, emits((uid: null, lost: false)));
        controller.add(null);
      });

      test('should follow sign-in then sign-out in order', () {
        // Arrange
        final user = userWithUid('uid-1');

        // Act
        final stream = repository.watchUid();

        // Assert
        expect(
          stream,
          emitsInOrder([
            (uid: null, lost: false),
            (uid: 'uid-1', lost: false),
            (uid: null, lost: true),
          ]),
        );
        controller
          ..add(null)
          ..add(user)
          ..add(null);
      });

      group('session lost', () {
        late List<({String? uid, bool lost})> values;

        setUp(() {
          values = [];
          repository.watchUid().listen(values.add);
        });

        Future<void> send(User? user) async {
          controller.add(user);
          await Future<void>.delayed(Duration.zero);
        }

        test('should mark the guest as lost when the user drops without a sign-out', () async {
          // Arrange
          await send(userWithUid('uid-1'));

          // Act
          await send(null);

          // Assert
          expect(values.last, (uid: null, lost: true));
        });

        test(
          'should not mark the guest as lost when the app signed out',
          () async {
            // Arrange
            when(() => mockDataSource.signOut()).thenAnswer((_) async {});
            await send(userWithUid('uid-1'));
            await repository.signOut();

            // Act
            await send(null);

            // Assert
            expect(values.last, (uid: null, lost: false));
          },
        );

        test(
          'should not mark the guest as lost when the drop comes while the '
          'sign-out runs',
          () async {
            // Arrange
            when(() => mockDataSource.signOut()).thenAnswer((_) async {
              await send(null);
            });
            await send(userWithUid('uid-1'));

            // Act
            await repository.signOut();

            // Assert
            expect(values.last, (uid: null, lost: false));
          },
        );

        test(
          'should mark the next drop as lost when the sign-out failed',
          () async {
            // Arrange
            when(() => mockDataSource.signOut()).thenThrow(Exception('boom'));
            await send(userWithUid('uid-1'));
            await repository.signOut();

            // Act
            await send(null);

            // Assert
            expect(values.last, (uid: null, lost: true));
          },
        );

        test(
          'should mark a drop as lost when it comes after the asked sign-out',
          () async {
            // Arrange
            when(() => mockDataSource.signOut()).thenAnswer((_) async {});
            await send(userWithUid('uid-1'));
            await repository.signOut();
            await send(null);
            await send(userWithUid('uid-1'));

            // Act
            await send(null);

            // Assert
            expect(values.last, (uid: null, lost: true));
          },
        );

        test(
          'should mark a later drop as lost when the sign-out was asked as a '
          'guest',
          () async {
            // Arrange
            when(() => mockDataSource.signOut()).thenAnswer((_) async {});
            await send(null);
            await repository.signOut();
            await send(userWithUid('uid-1'));

            // Act
            await send(null);

            // Assert
            expect(values.last, (uid: null, lost: true));
          },
        );
      });
    });

    group('signInWithGoogle', () {
      void givenSignInThrows(Object error) {
        when(() => mockDataSource.signInWithGoogle()).thenThrow(error);
      }

      test('should return the uid when the data source signs in', () async {
        // Arrange
        when(() => mockDataSource.signInWithGoogle())
            .thenAnswer((_) async => 'uid-1');

        // Act
        final result = await repository.signInWithGoogle();

        // Assert
        expect(result, const ApiSuccess('uid-1'));
        verify(() => mockDataSource.signInWithGoogle()).called(1);
      });

      test(
        'should return ServerFailure when Firebase returns no user',
        () async {
          // Arrange
          givenSignInThrows(FirebaseAuthException(code: 'invalid-credential'));

          // Act
          final result = await repository.signInWithGoogle();

          // Assert
          expect(result, const ApiFailure<String>(ServerFailure()));
        },
      );

      for (final code in [
        GoogleSignInExceptionCode.canceled,
        GoogleSignInExceptionCode.interrupted,
      ]) {
        test(
          'should return CancelledFailure when Google sign-in is ${code.name}',
          () async {
            // Arrange
            givenSignInThrows(GoogleSignInException(code: code));

            // Act
            final result = await repository.signInWithGoogle();

            // Assert
            expect(result, const ApiFailure<String>(CancelledFailure()));
          },
        );
      }

      test('should return ServerFailure when Google sign-in fails with another code', () async {
        // Arrange
        givenSignInThrows(
          const GoogleSignInException(
            code: GoogleSignInExceptionCode.clientConfigurationError,
          ),
        );

        // Act
        final result = await repository.signInWithGoogle();

        // Assert
        expect(result, const ApiFailure<String>(ServerFailure()));
      });

      test(
        'should return NetworkFailure when Firebase reports no network',
        () async {
          // Arrange
          givenSignInThrows(
            FirebaseAuthException(code: 'network-request-failed'),
          );

          // Act
          final result = await repository.signInWithGoogle();

          // Assert
          expect(result, const ApiFailure<String>(NetworkFailure()));
        },
      );

      test('should return RateLimitFailure when Firebase reports too many requests', () async {
        // Arrange
        givenSignInThrows(FirebaseAuthException(code: 'too-many-requests'));

        // Act
        final result = await repository.signInWithGoogle();

        // Assert
        expect(result, const ApiFailure<String>(RateLimitFailure()));
      });

      test('should return ServerFailure when the account exists with another '
          'provider', () async {
        // Arrange
        givenSignInThrows(
          FirebaseAuthException(
            code: 'account-exists-with-different-credential',
          ),
        );

        // Act
        final result = await repository.signInWithGoogle();

        // Assert
        expect(result, const ApiFailure<String>(ServerFailure()));
      });

      test(
        'should return ServerFailure when an unknown exception is thrown',
        () async {
          // Arrange
          givenSignInThrows(Exception('boom'));

          // Act
          final result = await repository.signInWithGoogle();

          // Assert
          expect(result, const ApiFailure<String>(ServerFailure()));
        },
      );

      test('should return ServerFailure when an Error is thrown', () async {
        // Arrange
        givenSignInThrows(StateError('boom'));

        // Act
        final result = await repository.signInWithGoogle();

        // Assert
        expect(result, const ApiFailure<String>(ServerFailure()));
      });
    });

    group('signOut', () {
      void givenSignOutThrows(Object error) {
        when(() => mockDataSource.signOut()).thenThrow(error);
      }

      test('should return success when the data source signs out', () async {
        // Arrange
        when(() => mockDataSource.signOut()).thenAnswer((_) async {});

        // Act
        final result = await repository.signOut();

        // Assert
        expect(result, const ApiSuccess<void>(null));
        verify(() => mockDataSource.signOut()).called(1);
      });

      test('should return ServerFailure when the data source sign-out throws '
          'a GoogleSignInException', () async {
        // Arrange
        givenSignOutThrows(
          const GoogleSignInException(
            code: GoogleSignInExceptionCode.clientConfigurationError,
          ),
        );

        // Act
        final result = await repository.signOut();

        // Assert
        expect(result, const ApiFailure<void>(ServerFailure()));
      });

      test(
        'should return NetworkFailure when Firebase reports no network',
        () async {
          // Arrange
          givenSignOutThrows(
            FirebaseAuthException(code: 'network-request-failed'),
          );

          // Act
          final result = await repository.signOut();

          // Assert
          expect(result, const ApiFailure<void>(NetworkFailure()));
        },
      );

      test(
        'should return ServerFailure when an unknown exception is thrown',
        () async {
          // Arrange
          givenSignOutThrows(Exception('boom'));

          // Act
          final result = await repository.signOut();

          // Assert
          expect(result, const ApiFailure<void>(ServerFailure()));
        },
      );

      test('should return ServerFailure when an Error is thrown', () async {
        // Arrange
        givenSignOutThrows(StateError('boom'));

        // Act
        final result = await repository.signOut();

        // Assert
        expect(result, const ApiFailure<void>(ServerFailure()));
      });
    });
  });
}
