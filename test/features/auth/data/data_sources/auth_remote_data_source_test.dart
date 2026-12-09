import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/firebase/firebase_auth_provider.dart';
import 'package:hika_app/core/firebase/functions_provider.dart';
import 'package:hika_app/features/auth/data/data_sources/auth_remote_data_source.dart';
import 'package:mocktail/mocktail.dart';

class _MockFirebaseAuthProvider extends Mock implements FirebaseAuthProvider {}

class _MockFirebaseAuth extends Mock implements FirebaseAuth {}

class _MockUser extends Mock implements User {}

class _MockUserCredential extends Mock implements UserCredential {}

class _MockFunctionsProvider extends Mock implements FunctionsProvider {}

class _MockFirebaseFunctions extends Mock implements FirebaseFunctions {}

class _MockHttpsCallable extends Mock implements HttpsCallable {}

class _MockHttpsCallableResult extends Mock
    implements HttpsCallableResult<void> {}

void main() {
  late _MockFirebaseAuthProvider mockProvider;
  late _MockFirebaseAuth mockAuth;
  late _MockFunctionsProvider mockFunctionsProvider;
  late _MockFirebaseFunctions mockFunctions;
  late _MockHttpsCallable mockCallable;
  late AuthRemoteDataSource dataSource;

  setUp(() {
    mockProvider = _MockFirebaseAuthProvider();
    mockAuth = _MockFirebaseAuth();
    mockFunctionsProvider = _MockFunctionsProvider();
    mockFunctions = _MockFirebaseFunctions();
    mockCallable = _MockHttpsCallable();
    when(() => mockProvider.instance).thenReturn(mockAuth);
    when(() => mockFunctionsProvider.instance).thenReturn(mockFunctions);
    when(() => mockFunctions.httpsCallable(any())).thenReturn(mockCallable);
    dataSource = AuthRemoteDataSource(mockProvider, mockFunctionsProvider);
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

    group('createAccount', () {
      Future<void> act() => dataSource.createAccount(
        firstName: 'Ahmed',
        lastName: 'Ali',
        email: 'a@b.co',
        phone: '01012345678',
        password: 'secret123',
      );

      test('should call the createAccount callable with the exact payload '
          'when called', () async {
        // Arrange
        when(() => mockCallable.call<void>(any<dynamic>()))
            .thenAnswer((_) async => _MockHttpsCallableResult());

        // Act
        await act();

        // Assert
        verify(() => mockFunctions.httpsCallable('createAccount')).called(1);
        verify(
          () => mockCallable.call<void>(<String, String>{
            'firstName': 'Ahmed',
            'lastName': 'Ali',
            'email': 'a@b.co',
            'phone': '01012345678',
            'password': 'secret123',
          }),
        ).called(1);
      });

      test('should rethrow the exception when the callable fails', () async {
        // Arrange
        final error = FirebaseFunctionsException(
          code: 'already-exists',
          message: 'Email already in use.',
        );
        when(() => mockCallable.call<void>(any<dynamic>())).thenThrow(error);

        // Act + Assert
        await expectLater(act(), throwsA(same(error)));
      });
    });

    group('signIn', () {
      test(
        'should forward email and password to Firebase Auth when called',
        () async {
          // Arrange
          when(
            () => mockAuth.signInWithEmailAndPassword(
              email: any(named: 'email'),
              password: any(named: 'password'),
            ),
          ).thenAnswer((_) async => _MockUserCredential());

          // Act
          await dataSource.signIn(email: 'a@b.co', password: 'secret123');

          // Assert
          verify(
            () => mockAuth.signInWithEmailAndPassword(
              email: 'a@b.co',
              password: 'secret123',
            ),
          ).called(1);
        },
      );

      test('should rethrow the exception when sign-in fails', () async {
        // Arrange
        final error = FirebaseAuthException(code: 'network-request-failed');
        when(
          () => mockAuth.signInWithEmailAndPassword(
            email: any(named: 'email'),
            password: any(named: 'password'),
          ),
        ).thenThrow(error);

        // Act + Assert
        await expectLater(
          dataSource.signIn(email: 'a@b.co', password: 'secret123'),
          throwsA(same(error)),
        );
      });
    });
  });
}
