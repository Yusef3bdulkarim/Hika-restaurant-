import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/auth/data/data_sources/profile_remote_data_source.dart';
import 'package:hika_app/features/auth/data/repositories/profile_repository_impl.dart';
import 'package:mocktail/mocktail.dart';

class _MockDataSource extends Mock implements ProfileRemoteDataSource {}

/// A callable error as the plugin builds it from an `HttpsError`.
FirebaseFunctionsException _callableError(String code, [Object? details]) =>
    // The constructor is protected: only the plugin builds it in the app.
    // ignore: invalid_use_of_protected_member
    FirebaseFunctionsException(message: code, code: code, details: details);

void main() {
  const uid = 'user-1';

  late _MockDataSource mockDataSource;
  late ProfileRepositoryImpl repository;

  setUp(() {
    mockDataSource = _MockDataSource();
    repository = ProfileRepositoryImpl(mockDataSource);
  });

  group('hasProfile', () {
    test('should return true when the profile exists', () async {
      when(() => mockDataSource.profileExists(uid))
          .thenAnswer((_) async => true);

      final result = await repository.hasProfile(uid);

      expect(result, const ApiSuccess(true));
      verify(() => mockDataSource.profileExists(uid)).called(1);
    });

    test('should return false when the profile is missing', () async {
      when(() => mockDataSource.profileExists(uid))
          .thenAnswer((_) async => false);

      final result = await repository.hasProfile(uid);

      expect(result, const ApiSuccess(false));
    });

    test('should return NetworkFailure when the read is offline', () async {
      when(() => mockDataSource.profileExists(uid)).thenThrow(
        FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
      );

      final result = await repository.hasProfile(uid);

      expect(result, const ApiFailure<bool>(NetworkFailure()));
    });

    test('should return PermissionFailure when the read is denied', () async {
      when(() => mockDataSource.profileExists(uid)).thenThrow(
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
      );

      final result = await repository.hasProfile(uid);

      expect(result, const ApiFailure<bool>(PermissionFailure()));
    });

    test(
      'should return ServerFailure when an unknown exception is thrown',
      () async {
        when(() => mockDataSource.profileExists(uid))
            .thenThrow(Exception('unknown'));

        final result = await repository.hasProfile(uid);

        expect(result, const ApiFailure<bool>(ServerFailure()));
      },
    );

    test('should return ServerFailure when an error is thrown', () async {
      when(() => mockDataSource.profileExists(uid))
          .thenThrow(StateError('bad state'));

      final result = await repository.hasProfile(uid);

      expect(result, const ApiFailure<bool>(ServerFailure()));
    });
  });

  group('accountPhone', () {
    const phone = '01012345678';

    void stubData(Map<String, dynamic>? data) =>
        when(() => mockDataSource.readProfile(uid))
            .thenAnswer((_) async => data);

    void stubError(Object error) =>
        when(() => mockDataSource.readProfile(uid)).thenThrow(error);

    test('should return the phone when the profile has one', () async {
      stubData({'phone': phone, 'name': 'Ahmed'});

      final result = await repository.accountPhone(uid);

      expect(result, const ApiSuccess<String>(phone));
      verify(() => mockDataSource.readProfile(uid)).called(1);
    });

    test('should return NotFoundFailure when the profile is missing', () async {
      stubData(null);

      final result = await repository.accountPhone(uid);

      expect(result, const ApiFailure<String>(NotFoundFailure()));
    });

    test('should return ServerFailure when the phone is missing', () async {
      stubData({'name': 'Ahmed'});

      final result = await repository.accountPhone(uid);

      expect(result, const ApiFailure<String>(ServerFailure()));
    });

    test(
      'should return ServerFailure when the phone is not a string',
      () async {
        stubData({'phone': 1012345678});

        final result = await repository.accountPhone(uid);

        expect(result, const ApiFailure<String>(ServerFailure()));
      },
    );

    test('should return ServerFailure when the phone is empty', () async {
      stubData({'phone': ''});

      final result = await repository.accountPhone(uid);

      expect(result, const ApiFailure<String>(ServerFailure()));
    });

    test('should return ServerFailure when the phone has letters', () async {
      stubData({'phone': '0101234abcd'});

      final result = await repository.accountPhone(uid);

      expect(result, const ApiFailure<String>(ServerFailure()));
    });

    test(
      'should return ServerFailure when the phone does not start with 01',
      () async {
        stubData({'phone': '0201234567'});

        final result = await repository.accountPhone(uid);

        expect(result, const ApiFailure<String>(ServerFailure()));
      },
    );

    test(
      'should return NetworkFailure when offline with no copy on the phone',
      () async {
        stubError(
          FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
        );

        final result = await repository.accountPhone(uid);

        expect(result, const ApiFailure<String>(NetworkFailure()));
      },
    );

    test('should return PermissionFailure when the read is denied', () async {
      stubError(
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
      );

      final result = await repository.accountPhone(uid);

      expect(result, const ApiFailure<String>(PermissionFailure()));
    });

    test(
      'should return ServerFailure when an unknown exception is thrown',
      () async {
        stubError(Exception('unknown'));

        final result = await repository.accountPhone(uid);

        expect(result, const ApiFailure<String>(ServerFailure()));
      },
    );

    test('should return ServerFailure when an error is thrown', () async {
      stubError(StateError('bad state'));

      final result = await repository.accountPhone(uid);

      expect(result, const ApiFailure<String>(ServerFailure()));
    });
  });

  group('completeProfile', () {
    const phone = '01012345678';

    void stubError(Object error) =>
        when(() => mockDataSource.completeProfile(phone)).thenThrow(error);

    test('should return success when the profile is saved', () async {
      when(() => mockDataSource.completeProfile(phone))
          .thenAnswer((_) async {});

      final result = await repository.completeProfile(phone);

      expect(result, const ApiSuccess<void>(null));
      verify(() => mockDataSource.completeProfile(phone)).called(1);
    });

    test('should return success when the profile already exists', () async {
      stubError(
        _callableError('already-exists', {
          'fields': ['profile'],
        }),
      );

      final result = await repository.completeProfile(phone);

      expect(result, const ApiSuccess<void>(null));
    });

    test(
      'should return a taken phone failure when the phone already exists',
      () async {
        stubError(
          _callableError('already-exists', {
            'fields': ['phone'],
          }),
        );

        final result = await repository.completeProfile(phone);

        expect(
          result,
          const ApiFailure<void>(ValidationFailure({'phone': 'taken'})),
        );
      },
    );

    test(
      'should return an invalid phone failure when the server rejects it',
      () async {
        stubError(
          _callableError('invalid-argument', {
            'fields': ['phone'],
          }),
        );

        final result = await repository.completeProfile(phone);

        expect(
          result,
          const ApiFailure<void>(ValidationFailure({'phone': 'invalid'})),
        );
      },
    );

    test(
      'should return ServerFailure when already-exists has no details',
      () async {
        stubError(_callableError('already-exists'));

        final result = await repository.completeProfile(phone);

        expect(result, const ApiFailure<void>(ServerFailure()));
      },
    );

    test(
      'should return ServerFailure when the details are not a map',
      () async {
        stubError(_callableError('already-exists', 'phone'));

        final result = await repository.completeProfile(phone);

        expect(result, const ApiFailure<void>(ServerFailure()));
      },
    );

    test(
      'should return ServerFailure when the details fields are not a list',
      () async {
        stubError(_callableError('already-exists', {'fields': 'phone'}));

        final result = await repository.completeProfile(phone);

        expect(result, const ApiFailure<void>(ServerFailure()));
      },
    );

    test(
      'should return ServerFailure when invalid-argument names another field',
      () async {
        stubError(
          _callableError('invalid-argument', {
            'fields': ['name'],
          }),
        );

        final result = await repository.completeProfile(phone);

        expect(result, const ApiFailure<void>(ServerFailure()));
      },
    );

    test('should return NetworkFailure when the call is offline', () async {
      stubError(_callableError('unavailable'));

      final result = await repository.completeProfile(phone);

      expect(result, const ApiFailure<void>(NetworkFailure()));
    });

    test('should return ServerFailure when the code is unknown', () async {
      stubError(_callableError('failed-precondition'));

      final result = await repository.completeProfile(phone);

      expect(result, const ApiFailure<void>(ServerFailure()));
    });

    test(
      'should map a FirebaseException when it is not a callable error',
      () async {
        stubError(
          FirebaseException(plugin: 'firebase_auth', code: 'unavailable'),
        );

        final result = await repository.completeProfile(phone);

        expect(result, const ApiFailure<void>(NetworkFailure()));
      },
    );

    test(
      'should return ServerFailure when an unknown exception is thrown',
      () async {
        stubError(Exception('unknown'));

        final result = await repository.completeProfile(phone);

        expect(result, const ApiFailure<void>(ServerFailure()));
      },
    );

    test('should return ServerFailure when an error is thrown', () async {
      stubError(StateError('bad state'));

      final result = await repository.completeProfile(phone);

      expect(result, const ApiFailure<void>(ServerFailure()));
    });
  });
}
