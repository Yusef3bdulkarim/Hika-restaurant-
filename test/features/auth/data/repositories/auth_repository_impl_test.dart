import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/auth/data/data_sources/auth_remote_data_source.dart';
import 'package:hika_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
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
  });
}
