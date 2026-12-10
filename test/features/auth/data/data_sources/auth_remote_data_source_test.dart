import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:hika_app/core/firebase/firebase_auth_provider.dart';
import 'package:hika_app/core/firebase/google_sign_in_provider.dart';
import 'package:hika_app/features/auth/data/data_sources/auth_remote_data_source.dart';
import 'package:mocktail/mocktail.dart';

class _MockFirebaseAuthProvider extends Mock implements FirebaseAuthProvider {}

class _MockFirebaseAuth extends Mock implements FirebaseAuth {}

class _MockUser extends Mock implements User {}

class _MockUserCredential extends Mock implements UserCredential {}

class _MockGoogleSignIn extends Mock implements GoogleSignIn {}

class _MockGoogleSignInAccount extends Mock implements GoogleSignInAccount {}

class _FakeAuthCredential extends Fake implements AuthCredential {}

const _clientId = 'ios-client-id';
const _idToken = 'google-id-token';
const _uid = 'uid-1';

void main() {
  late _MockFirebaseAuthProvider mockProvider;
  late _MockFirebaseAuth mockAuth;
  late _MockGoogleSignIn mockGoogleSignIn;
  late _MockGoogleSignInAccount mockAccount;
  late AuthRemoteDataSource dataSource;

  setUpAll(() => registerFallbackValue(_FakeAuthCredential()));

  setUp(() {
    mockProvider = _MockFirebaseAuthProvider();
    mockAuth = _MockFirebaseAuth();
    mockGoogleSignIn = _MockGoogleSignIn();
    mockAccount = _MockGoogleSignInAccount();
    when(() => mockProvider.instance).thenReturn(mockAuth);
    // The real provider: its run-once init is part of the behavior under test.
    dataSource = AuthRemoteDataSource(
      mockProvider,
      GoogleSignInProvider(mockGoogleSignIn, clientId: _clientId),
    );
  });

  /// [withUser] `false` → Firebase returns a credential with no user.
  void arrangeGoogleSuccess({
    String? idToken = _idToken,
    bool withUser = true,
  }) {
    final user = _MockUser();
    when(() => user.uid).thenReturn(_uid);
    final credential = _MockUserCredential();
    when(() => credential.user).thenReturn(withUser ? user : null);
    when(() => mockGoogleSignIn.initialize(clientId: any(named: 'clientId')))
        .thenAnswer((_) async {});
    when(() => mockGoogleSignIn.authenticate())
        .thenAnswer((_) async => mockAccount);
    when(() => mockAccount.authentication)
        .thenReturn(GoogleSignInAuthentication(idToken: idToken));
    when(() => mockAuth.signInWithCredential(any()))
        .thenAnswer((_) async => credential);
  }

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

    group('signInWithGoogle', () {
      test('should sign Firebase in with the Google ID token when Google returns one', () async {
        // Arrange
        arrangeGoogleSuccess();

        // Act
        await dataSource.signInWithGoogle();

        // Assert
        final credential =
            verify(() => mockAuth.signInWithCredential(captureAny()))
                    .captured
                    .single
                as OAuthCredential;
        expect(credential.providerId, GoogleAuthProvider.PROVIDER_ID);
        expect(credential.idToken, _idToken);
      });

      test('should return the uid when Firebase signs the user in', () async {
        // Arrange
        arrangeGoogleSuccess();

        // Act
        final uid = await dataSource.signInWithGoogle();

        // Assert
        expect(uid, _uid);
      });

      test(
        'should throw invalid-credential when Firebase returns no user',
        () async {
          // Arrange
          arrangeGoogleSuccess(withUser: false);

          // Act
          final call = dataSource.signInWithGoogle();

          // Assert
          await expectLater(
            call,
            throwsA(
              isA<FirebaseAuthException>().having(
                (e) => e.code,
                'code',
                'invalid-credential',
              ),
            ),
          );
        },
      );

      test(
        'should initialize Google once with the client ID when called twice',
        () async {
          // Arrange
          arrangeGoogleSuccess();

          // Act
          await dataSource.signInWithGoogle();
          await dataSource.signInWithGoogle();

          // Assert
          verify(() => mockGoogleSignIn.initialize(clientId: _clientId))
              .called(1);
          verify(() => mockGoogleSignIn.authenticate()).called(2);
        },
      );

      test(
        'should initialize Google again when the first initialization failed',
        () async {
          // Arrange
          arrangeGoogleSuccess();
          var calls = 0;
          when(
            () => mockGoogleSignIn.initialize(clientId: any(named: 'clientId')),
          ).thenAnswer((_) async {
            calls++;
            if (calls == 1) throw Exception('init failed');
          });

          // Act
          await expectLater(dataSource.signInWithGoogle(), throwsException);
          await dataSource.signInWithGoogle();

          // Assert
          verify(() => mockGoogleSignIn.initialize(clientId: _clientId))
              .called(2);
          verify(() => mockAuth.signInWithCredential(any())).called(1);
        },
      );

      test(
        'should rethrow the GoogleSignInException when the user cancels',
        () async {
          // Arrange
          arrangeGoogleSuccess();
          const exception = GoogleSignInException(
            code: GoogleSignInExceptionCode.canceled,
          );
          when(() => mockGoogleSignIn.authenticate()).thenThrow(exception);

          // Act
          final call = dataSource.signInWithGoogle();

          // Assert
          await expectLater(call, throwsA(same(exception)));
          verifyNever(() => mockAuth.signInWithCredential(any()));
        },
      );

      test(
        'should throw invalid-credential when Google returns no ID token',
        () async {
          // Arrange
          arrangeGoogleSuccess(idToken: null);

          // Act
          final call = dataSource.signInWithGoogle();

          // Assert
          await expectLater(
            call,
            throwsA(
              isA<FirebaseAuthException>().having(
                (e) => e.code,
                'code',
                'invalid-credential',
              ),
            ),
          );
          verifyNever(() => mockAuth.signInWithCredential(any()));
        },
      );

      test(
        'should rethrow the FirebaseAuthException when Firebase sign-in fails',
        () async {
          // Arrange
          arrangeGoogleSuccess();
          final exception = FirebaseAuthException(
            code: 'network-request-failed',
          );
          when(() => mockAuth.signInWithCredential(any())).thenThrow(exception);

          // Act
          final call = dataSource.signInWithGoogle();

          // Assert
          await expectLater(call, throwsA(same(exception)));
        },
      );
    });

    group('signOut', () {
      void arrangeSignOutSuccess() {
        when(
          () => mockGoogleSignIn.initialize(clientId: any(named: 'clientId')),
        ).thenAnswer((_) async {});
        when(() => mockGoogleSignIn.signOut()).thenAnswer((_) async {});
        when(() => mockAuth.signOut()).thenAnswer((_) async {});
      }

      test('should sign out of Google before Firebase when called', () async {
        // Arrange
        arrangeSignOutSuccess();

        // Act
        await dataSource.signOut();

        // Assert
        verifyInOrder([
          () => mockGoogleSignIn.initialize(clientId: _clientId),
          () => mockGoogleSignIn.signOut(),
          () => mockAuth.signOut(),
        ]);
      });

      List<FlutterErrorDetails> captureReportedErrors() {
        final reported = <FlutterErrorDetails>[];
        final original = FlutterError.onError;
        FlutterError.onError = reported.add;
        addTearDown(() => FlutterError.onError = original);
        return reported;
      }

      test(
        'should still sign out of Firebase when Google sign-out fails',
        () async {
          // Arrange
          arrangeSignOutSuccess();
          final reported = captureReportedErrors();
          final exception = Exception('google sign-out failed');
          when(() => mockGoogleSignIn.signOut()).thenThrow(exception);

          // Act
          await dataSource.signOut();

          // Assert
          verify(() => mockAuth.signOut()).called(1);
          expect(reported, hasLength(1));
          expect(reported.single.exception, same(exception));
          expect(reported.single.library, 'auth');
        },
      );

      test(
        'should still sign out of Firebase when Google init fails',
        () async {
          // Arrange
          arrangeSignOutSuccess();
          final reported = captureReportedErrors();
          final exception = Exception('google init failed');
          when(
            () => mockGoogleSignIn.initialize(clientId: any(named: 'clientId')),
          ).thenThrow(exception);

          // Act
          await dataSource.signOut();

          // Assert
          verifyNever(() => mockGoogleSignIn.signOut());
          verify(() => mockAuth.signOut()).called(1);
          expect(reported, hasLength(1));
          expect(reported.single.exception, same(exception));
        },
      );

      test(
        'should rethrow the FirebaseAuthException when Firebase sign-out fails',
        () async {
          // Arrange
          arrangeSignOutSuccess();
          final exception = FirebaseAuthException(code: 'internal-error');
          when(() => mockAuth.signOut()).thenThrow(exception);

          // Act
          final call = dataSource.signOut();

          // Assert
          await expectLater(call, throwsA(same(exception)));
        },
      );
    });
  });
}
