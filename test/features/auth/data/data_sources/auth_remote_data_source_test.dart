import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/firebase/firebase_auth_provider.dart';
import 'package:hika_app/features/auth/data/data_sources/auth_remote_data_source.dart';
import 'package:mocktail/mocktail.dart';

class _MockFirebaseAuthProvider extends Mock implements FirebaseAuthProvider {}

class _MockFirebaseAuth extends Mock implements FirebaseAuth {}

class _MockUser extends Mock implements User {}

void main() {
  late _MockFirebaseAuthProvider mockProvider;
  late _MockFirebaseAuth mockAuth;
  late AuthRemoteDataSource dataSource;

  setUp(() {
    mockProvider = _MockFirebaseAuthProvider();
    mockAuth = _MockFirebaseAuth();
    when(() => mockProvider.instance).thenReturn(mockAuth);
    dataSource = AuthRemoteDataSource(mockProvider);
  });

  group('AuthRemoteDataSource', () {
    group('authStateChanges', () {
      test('should forward the Firebase auth state stream when called', () {
        // Arrange
        final user = _MockUser();
        final controller = StreamController<User?>();
        when(() => mockAuth.authStateChanges())
            .thenAnswer((_) => controller.stream);

        // Act
        final stream = dataSource.authStateChanges();

        // Assert
        expect(stream, emitsInOrder([user, null, emitsDone]));
        controller
          ..add(user)
          ..add(null)
          ..close();
      });
    });
  });
}
