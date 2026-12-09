import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/auth/data/data_sources/auth_remote_data_source.dart';
import 'package:hika_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}

class _MockUser extends Mock implements User {}

const SignupInput _input = (
  firstName: 'Ahmed',
  lastName: 'Ali',
  email: 'ahmed@example.com',
  phone: '01012345678',
  password: 'secret123',
);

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
    group('watchSession', () {
      test('should emit AppUser with the uid when Firebase has a user', () {
        // Arrange
        final user = userWithUid('uid-1');

        // Act
        final stream = repository.watchSession();

        // Assert
        expect(stream, emits(const AppUser(uid: 'uid-1')));
        controller.add(user);
      });

      test('should emit null when Firebase has no user', () {
        // Act
        final stream = repository.watchSession();

        // Assert
        expect(stream, emits(isNull));
        controller.add(null);
      });

      test('should follow sign-in then sign-out in order', () {
        // Arrange
        final user = userWithUid('uid-1');

        // Act
        final stream = repository.watchSession();

        // Assert
        expect(stream, emitsInOrder([null, const AppUser(uid: 'uid-1'), null]));
        controller
          ..add(null)
          ..add(user)
          ..add(null);
      });
    });

    group('createAccount', () {
      Future<ApiResult<void>> act() => repository.createAccount(_input);

      void stubCreateAccountSucceeds() {
        when(
          () => mockDataSource.createAccount(
            firstName: any(named: 'firstName'),
            lastName: any(named: 'lastName'),
            email: any(named: 'email'),
            phone: any(named: 'phone'),
            password: any(named: 'password'),
          ),
        ).thenAnswer((_) async {});
      }

      void stubCreateAccountThrows(Object error) {
        when(
          () => mockDataSource.createAccount(
            firstName: any(named: 'firstName'),
            lastName: any(named: 'lastName'),
            email: any(named: 'email'),
            phone: any(named: 'phone'),
            password: any(named: 'password'),
          ),
        ).thenThrow(error);
      }

      void stubCallableError(String code, {Object? details}) =>
          stubCreateAccountThrows(
            FirebaseFunctionsException(
              code: code,
              message: 'error',
              details: details,
            ),
          );

      test('should return ApiSuccess when the callable succeeds', () async {
        // Arrange
        stubCreateAccountSucceeds();

        // Act
        final result = await act();

        // Assert
        expect(result, const ApiSuccess<void>(null));
      });

      test('should pass every input value to the data source', () async {
        // Arrange
        stubCreateAccountSucceeds();

        // Act
        await act();

        // Assert
        verify(
          () => mockDataSource.createAccount(
            firstName: 'Ahmed',
            lastName: 'Ali',
            email: 'ahmed@example.com',
            phone: '01012345678',
            password: 'secret123',
          ),
        ).called(1);
      });

      test(
        'should return invalid field errors when invalid-argument has fields',
        () async {
          // Arrange
          stubCallableError(
            'invalid-argument',
            details: {
              'fields': ['email', 'phone'],
            },
          );

          // Act
          final result = await act();

          // Assert
          expect(
            result,
            const ApiFailure<void>(
              ValidationFailure({'email': 'invalid', 'phone': 'invalid'}),
            ),
          );
        },
      );

      test('should return invalid for both name parts when invalid-argument '
          'fields has firstName and lastName', () async {
        // Arrange
        stubCallableError(
          'invalid-argument',
          details: {
            'fields': ['firstName', 'lastName'],
          },
        );

        // Act
        final result = await act();

        // Assert
        expect(
          result,
          const ApiFailure<void>(
            ValidationFailure({'firstName': 'invalid', 'lastName': 'invalid'}),
          ),
        );
      });

      test(
        'should return ServerFailure when invalid-argument fields has the old '
        'name key',
        () async {
          // Arrange
          stubCallableError(
            'invalid-argument',
            details: {
              'fields': ['name'],
            },
          );

          // Act
          final result = await act();

          // Assert
          expect(result, const ApiFailure<void>(ServerFailure()));
        },
      );

      test(
        'should return ServerFailure when invalid-argument has no details',
        () async {
          // Arrange
          stubCallableError('invalid-argument');

          // Act
          final result = await act();

          // Assert
          expect(result, const ApiFailure<void>(ServerFailure()));
        },
      );

      test('should return ServerFailure when invalid-argument fields is not a list', () async {
        // Arrange
        stubCallableError('invalid-argument', details: {'fields': 'email'});

        // Act
        final result = await act();

        // Assert
        expect(result, const ApiFailure<void>(ServerFailure()));
      });

      test(
        'should return ServerFailure when invalid-argument fields is empty',
        () async {
          // Arrange
          stubCallableError(
            'invalid-argument',
            details: {'fields': <Object?>[]},
          );

          // Act
          final result = await act();

          // Assert
          expect(result, const ApiFailure<void>(ServerFailure()));
        },
      );

      test('should return ServerFailure when invalid-argument fields has a non string', () async {
        // Arrange
        stubCallableError(
          'invalid-argument',
          details: {
            'fields': ['email', 1],
          },
        );

        // Act
        final result = await act();

        // Assert
        expect(result, const ApiFailure<void>(ServerFailure()));
      });

      test('should return ServerFailure when invalid-argument has an unknown field key', () async {
        // Arrange
        stubCallableError(
          'invalid-argument',
          details: {
            'fields': ['email', 'birthday'],
          },
        );

        // Act
        final result = await act();

        // Assert
        expect(result, const ApiFailure<void>(ServerFailure()));
      });

      test(
        'should return email exists when already-exists fields names the email',
        () async {
          // Arrange
          stubCallableError(
            'already-exists',
            details: {
              'fields': ['email'],
            },
          );

          // Act
          final result = await act();

          // Assert
          expect(
            result,
            const ApiFailure<void>(ValidationFailure({'email': 'exists'})),
          );
        },
      );

      test(
        'should return phone exists when already-exists fields names the phone',
        () async {
          // Arrange
          stubCallableError(
            'already-exists',
            details: {
              'fields': ['phone'],
            },
          );

          // Act
          final result = await act();

          // Assert
          expect(
            result,
            const ApiFailure<void>(ValidationFailure({'phone': 'exists'})),
          );
        },
      );

      test('should return both exists errors when already-exists fields names email and phone', () async {
        // Arrange
        stubCallableError(
          'already-exists',
          details: {
            'fields': ['email', 'phone'],
          },
        );

        // Act
        final result = await act();

        // Assert
        expect(
          result,
          const ApiFailure<void>(
            ValidationFailure({'email': 'exists', 'phone': 'exists'}),
          ),
        );
      });

      test(
        'should return ServerFailure when already-exists has no details',
        () async {
          // Arrange
          stubCallableError('already-exists');

          // Act
          final result = await act();

          // Assert
          expect(result, const ApiFailure<void>(ServerFailure()));
        },
      );

      test('should return ServerFailure when already-exists uses the old single field shape', () async {
        // Arrange
        stubCallableError('already-exists', details: {'field': 'email'});

        // Act
        final result = await act();

        // Assert
        expect(result, const ApiFailure<void>(ServerFailure()));
      });

      test(
        'should return ServerFailure when already-exists fields is empty',
        () async {
          // Arrange
          stubCallableError('already-exists', details: {'fields': <Object?>[]});

          // Act
          final result = await act();

          // Assert
          expect(result, const ApiFailure<void>(ServerFailure()));
        },
      );

      test('should return ServerFailure when already-exists fields has a non string', () async {
        // Arrange
        stubCallableError(
          'already-exists',
          details: {
            'fields': ['email', 1],
          },
        );

        // Act
        final result = await act();

        // Assert
        expect(result, const ApiFailure<void>(ServerFailure()));
      });

      test('should return ServerFailure when already-exists fields has the profile key', () async {
        // Arrange
        stubCallableError(
          'already-exists',
          details: {
            'fields': ['profile'],
          },
        );

        // Act
        final result = await act();

        // Assert
        expect(result, const ApiFailure<void>(ServerFailure()));
      });

      test(
        'should return NetworkFailure when the callable is unavailable',
        () async {
          // Arrange
          stubCallableError('unavailable');

          // Act
          final result = await act();

          // Assert
          expect(result, const ApiFailure<void>(NetworkFailure()));
        },
      );

      test(
        'should return RateLimitFailure when the callable is rate limited',
        () async {
          // Arrange
          stubCallableError('resource-exhausted');

          // Act
          final result = await act();

          // Assert
          expect(result, const ApiFailure<void>(RateLimitFailure()));
        },
      );

      test(
        'should return ServerFailure when the callable fails internally',
        () async {
          // Arrange
          stubCallableError('internal');

          // Act
          final result = await act();

          // Assert
          expect(result, const ApiFailure<void>(ServerFailure()));
        },
      );

      test(
        'should return ServerFailure when an unknown exception is thrown',
        () async {
          // Arrange
          stubCreateAccountThrows(Exception('unknown'));

          // Act
          final result = await act();

          // Assert
          expect(result, const ApiFailure<void>(ServerFailure()));
        },
      );

      test('should return ServerFailure when an Error is thrown', () async {
        // Arrange
        stubCreateAccountThrows(StateError('bad state'));

        // Act
        final result = await act();

        // Assert
        expect(result, const ApiFailure<void>(ServerFailure()));
      });
    });

    group('signIn', () {
      Future<ApiResult<void>> act() =>
          repository.signIn(email: 'ahmed@example.com', password: 'secret123');

      void stubSignInSucceeds() {
        when(
          () => mockDataSource.signIn(
            email: any(named: 'email'),
            password: any(named: 'password'),
          ),
        ).thenAnswer((_) async {});
      }

      void stubSignInThrows(Object error) {
        when(
          () => mockDataSource.signIn(
            email: any(named: 'email'),
            password: any(named: 'password'),
          ),
        ).thenThrow(error);
      }

      test('should return ApiSuccess when sign-in succeeds', () async {
        // Arrange
        stubSignInSucceeds();

        // Act
        final result = await act();

        // Assert
        expect(result, const ApiSuccess<void>(null));
      });

      test('should pass email and password to the data source', () async {
        // Arrange
        stubSignInSucceeds();

        // Act
        await act();

        // Assert
        verify(
          () => mockDataSource.signIn(
            email: 'ahmed@example.com',
            password: 'secret123',
          ),
        ).called(1);
      });

      test('should return NetworkFailure when there is no network', () async {
        // Arrange
        stubSignInThrows(FirebaseAuthException(code: 'network-request-failed'));

        // Act
        final result = await act();

        // Assert
        expect(result, const ApiFailure<void>(NetworkFailure()));
      });

      test(
        'should return ServerFailure when the auth code is unknown',
        () async {
          // Arrange
          stubSignInThrows(FirebaseAuthException(code: 'internal-error'));

          // Act
          final result = await act();

          // Assert
          expect(result, const ApiFailure<void>(ServerFailure()));
        },
      );

      test(
        'should return ServerFailure when an unknown exception is thrown',
        () async {
          // Arrange
          stubSignInThrows(Exception('unknown'));

          // Act
          final result = await act();

          // Assert
          expect(result, const ApiFailure<void>(ServerFailure()));
        },
      );
    });
  });
}
