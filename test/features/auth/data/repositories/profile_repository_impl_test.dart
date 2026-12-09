import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/auth/data/data_sources/profile_remote_data_source.dart';
import 'package:hika_app/features/auth/data/repositories/profile_repository_impl.dart';
import 'package:mocktail/mocktail.dart';

class _MockDataSource extends Mock implements ProfileRemoteDataSource {}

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
}
