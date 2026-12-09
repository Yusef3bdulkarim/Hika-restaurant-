# auth-03-23 — Remove email / password from the auth domain + data, move the phone rules

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- After the Google / Apple pivot, `CreateAccount`, `SignInWithEmail`, `SignupInput`, the signup rules and the
  `createAccount` callable call have no caller (the page went in 22)
- Second cleanup step (domain + data + wiring). The phone check must survive: the complete-profile screen (07)
  still asks for a phone

## Assumptions
- `normalizePhone` is moved as it was (same digit mapping, same whitespace removal). Only the phone part of the
  old file header comment is kept
- `isValidPhone` returns a `bool`, not an error enum: the only phone error left is «invalid» (`exists` comes
  from the server, `tooShort` was never a phone error)
- `FunctionsProvider` stays registered in DI with no caller (plan decision P1): `completeProfile` (07) needs it
- The country code and dashes tests were not in the plan list. They moved from `signup_rules_test` because they
  guard the same pattern
- The done-when `grep` still finds `_createAccount` in `welcome_page_test.dart`. It is the old button text used
  by the 22 absence check (`findsNothing`), not the removed API, so it stays

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| New file `domain/profile/phone_rules.dart` | Keep `signup_rules.dart` with phone only | The file name follows the feature that uses it (profile), not the deleted one | One more folder under `domain/` |
| `isValidPhone(raw)` normalizes inside | Caller calls `normalizePhone` first | One call, no way to forget the normalize step | The caller still needs `normalizePhone` to send the clean value |
| Delete the 3 use case / rules files + tests | Keep them for a later email login | No email login in the new flow. Git keeps the code | Bringing it back means reading `git log` |
| Data source: drop the `FunctionsProvider` param now | Keep it for 07 | An unused ctor param is dead code. 07 adds it back with its first call | 07 touches the ctor + DI line again |
| Keep `FunctionsProvider` registered in DI | Remove it too | P1: 07 needs it soon, and a lazy singleton costs nothing until resolved | One registration with no caller for a few tasks |

## Thinking steps
1. Callers first: 22 removed the page, so `CreateAccount` / `SignInWithEmail` are only used by DI and their tests
2. Pull the phone logic out before deleting `signup_rules.dart`, so nothing is lost
3. Delete the use cases → the repository methods lose their caller → delete them + the error mappers
4. The data source methods lose their caller → delete them + the `FunctionsProvider` param → DI gets one arg
5. Analyze flags each import left behind. `grep` the done-when names in `lib/` + `test/`
6. Mutation check on the phone rules to prove the moved tests still bite

## Files
- `lib/features/auth/domain/profile/phone_rules.dart` (new) — `normalizePhone` + `isValidPhone`
- `lib/features/auth/domain/repositories/auth_repository.dart` — `watchSession` only, `SignupInput` gone
- `lib/features/auth/data/repositories/auth_repository_impl.dart` — `watchSession` only, field error mappers gone
- `lib/features/auth/data/data_sources/auth_remote_data_source.dart` — `authStateChanges` only, one ctor arg
- `lib/core/di/injection.dart` — 2 use case lines + imports gone, data source `(sl())`
- `test/features/auth/domain/profile/phone_rules_test.dart` (new) — 15 tests
- `test/features/auth/data/...` (2 files) — only the `watchSession` / `authStateChanges` tests left
- 6 deleted files: see `## Diff`

## Principles & patterns
- **Delete dead code, git is the archive** — 3 domain files + mappers — overkill only if the code comes back for sure soon
- **Move before delete** — phone rules saved before `signup_rules.dart` goes — overkill when nothing in the file is reused
- **Client check = early feedback, server = source of truth** — `phone_rules.dart` mirrors `validators.ts` —
  overkill for rules the server cannot check (then the client is the only check)
- **Mutation testing** — break the code on purpose, a test must fail — overkill for plain deletions (nothing left to break)

## Tests
- `isValidPhone` 11 — valid · Arabic-Indic · Persian · spaces inside + around · wrong start · 10 digits · 12 digits
  · country code · dashes · letters · empty: covers the pattern edges and the normalize step
- `normalizePhone` 4 (moved as is) — Arabic-Indic · Persian · all whitespace · other chars kept
- Mutations 2/2 killed: pattern `01` → `0` + 10 digits (1 fails) · no digit mapping (4 fail)
- Not tested: the deleted methods are gone (the compiler proves it: no call site can compile)
- Suite: analyze clean · 740 pass (815 at the last commit: 3 test files + the create / sign-in tests deleted, 15 phone tests added)

## Quiz
1. Why move the phone rules before deleting `signup_rules.dart`, and why into `domain/profile/`?
2. `FunctionsProvider` is registered but nothing resolves it. Why keep it, and why drop it from the data source ctor?
3. `isValidPhone` normalizes inside. What bug does that prevent? What does the caller still need `normalizePhone` for?
4. The phone check exists on the client and the server. Which one wins, and why have both?
5. Which mutation would the «spaces inside and around» test catch?

## Diff
<!-- Code + tests only (no docs). Deleted files = one line each. -->

```text
deleted: lib/features/auth/domain/signup/signup_rules.dart (101 lines)
deleted: lib/features/auth/domain/usecases/create_account.dart (40 lines)
deleted: lib/features/auth/domain/usecases/sign_in_with_email.dart (20 lines)
deleted: test/features/auth/domain/signup/signup_rules_test.dart (327 lines)
deleted: test/features/auth/domain/usecases/create_account_test.dart (123 lines)
deleted: test/features/auth/domain/usecases/sign_in_with_email_test.dart (72 lines)
```

````diff
diff --git a/lib/core/di/injection.dart b/lib/core/di/injection.dart
index dcd010c..2c8c22a 100644
--- a/lib/core/di/injection.dart
+++ b/lib/core/di/injection.dart
@@ -19,8 +19,6 @@ import '../../features/app_config/presentation/bloc/welcome_bloc.dart';
 import '../../features/auth/data/data_sources/auth_remote_data_source.dart';
 import '../../features/auth/data/repositories/auth_repository_impl.dart';
 import '../../features/auth/domain/repositories/auth_repository.dart';
-import '../../features/auth/domain/usecases/create_account.dart';
-import '../../features/auth/domain/usecases/sign_in_with_email.dart';
 import '../../features/auth/domain/usecases/watch_session.dart';
 import '../../features/auth/presentation/bloc/auth_bloc.dart';
 import '../../features/connectivity/data/data_sources/connectivity_data_source.dart';
@@ -78,12 +76,10 @@ void configureDependencies() {
       () => ConnectivityBloc(sl()),
     )
     ..registerLazySingleton<AuthRemoteDataSource>(
-      () => AuthRemoteDataSource(sl(), sl()),
+      () => AuthRemoteDataSource(sl()),
     )
     ..registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(sl()))
     ..registerLazySingleton<WatchSession>(() => WatchSession(sl()))
-    ..registerLazySingleton<CreateAccount>(() => CreateAccount(sl()))
-    ..registerLazySingleton<SignInWithEmail>(() => SignInWithEmail(sl()))
     ..registerLazySingleton<AuthBloc>(() => AuthBloc(sl()))
     ..registerFactory<SplashBloc>(
       () => SplashBloc(
diff --git a/lib/features/auth/data/data_sources/auth_remote_data_source.dart b/lib/features/auth/data/data_sources/auth_remote_data_source.dart
index cde4cee..142a541 100644
--- a/lib/features/auth/data/data_sources/auth_remote_data_source.dart
+++ b/lib/features/auth/data/data_sources/auth_remote_data_source.dart
@@ -1,44 +1,13 @@
 import 'package:firebase_auth/firebase_auth.dart';
 
 import '../../../../core/firebase/firebase_auth_provider.dart';
-import '../../../../core/firebase/functions_provider.dart';
 
 class AuthRemoteDataSource {
-  AuthRemoteDataSource(this._authProvider, this._functionsProvider);
+  AuthRemoteDataSource(this._authProvider);
 
   final FirebaseAuthProvider _authProvider;
-  final FunctionsProvider _functionsProvider;
 
   /// Emits the restored user (or `null`) right after subscribe, then on every
   /// sign-in and sign-out.
   Stream<User?> authStateChanges() => _authProvider.instance.authStateChanges();
-
-  /// Calls the `createAccount` callable. Throws `FirebaseFunctionsException`
-  /// on failure (mapped by the repository).
-  Future<void> createAccount({
-    required String firstName,
-    required String lastName,
-    required String email,
-    required String phone,
-    required String password,
-  }) async {
-    // Keys must match `parseSignup` in `functions/src/auth/validators.ts`.
-    await _functionsProvider.instance.httpsCallable('createAccount').call<void>(
-      <String, String>{
-        'firstName': firstName,
-        'lastName': lastName,
-        'email': email,
-        'phone': phone,
-        'password': password,
-      },
-    );
-  }
-
-  /// Throws `FirebaseAuthException` on failure (mapped by the repository).
-  Future<void> signIn({required String email, required String password}) async {
-    await _authProvider.instance.signInWithEmailAndPassword(
-      email: email,
-      password: password,
-    );
-  }
 }
diff --git a/lib/features/auth/data/repositories/auth_repository_impl.dart b/lib/features/auth/data/repositories/auth_repository_impl.dart
index fcb8303..0a80966 100644
--- a/lib/features/auth/data/repositories/auth_repository_impl.dart
+++ b/lib/features/auth/data/repositories/auth_repository_impl.dart
@@ -1,12 +1,5 @@
-import 'package:cloud_functions/cloud_functions.dart';
-import 'package:firebase_core/firebase_core.dart';
-
-import '../../../../core/error/failure.dart';
-import '../../../../core/firebase/firebase_failure_mapper.dart';
-import '../../../../core/result/api_result.dart';
 import '../../domain/entities/app_user.dart';
 import '../../domain/repositories/auth_repository.dart';
-import '../../domain/signup/signup_rules.dart';
 import '../data_sources/auth_remote_data_source.dart';
 
 class AuthRepositoryImpl implements AuthRepository {
@@ -18,66 +11,4 @@ class AuthRepositoryImpl implements AuthRepository {
   Stream<AppUser?> watchSession() => _dataSource.authStateChanges().map(
     (user) => user == null ? null : AppUser(uid: user.uid),
   );
-
-  @override
-  Future<ApiResult<void>> createAccount(SignupInput input) async {
-    try {
-      await _dataSource.createAccount(
-        firstName: input.firstName,
-        lastName: input.lastName,
-        email: input.email,
-        phone: input.phone,
-        password: input.password,
-      );
-      return const ApiSuccess(null);
-    } on FirebaseFunctionsException catch (e) {
-      return ApiFailure(_mapCreateAccountError(e));
-    } on Exception {
-      return const ApiFailure(ServerFailure());
-    } on Error {
-      return const ApiFailure(ServerFailure());
-    }
-  }
-
-  @override
-  Future<ApiResult<void>> signIn({
-    required String email,
-    required String password,
-  }) async {
-    try {
-      await _dataSource.signIn(email: email, password: password);
-      return const ApiSuccess(null);
-    } on FirebaseException catch (e) {
-      return ApiFailure(mapFirebaseException(e));
-    } on Exception {
-      return const ApiFailure(ServerFailure());
-    } on Error {
-      return const ApiFailure(ServerFailure());
-    }
-  }
 }
-
-/// Server field keys this client knows (`FieldKey` in
-/// `functions/src/auth/validators.ts`).
-final Set<String> _fieldKeys = {for (final f in SignupField.values) f.name};
-
-/// `details` comes from the server: anything not in the expected shape →
-/// [ServerFailure] (never a partial or guessed field error).
-Failure _mapCreateAccountError(FirebaseFunctionsException e) =>
-    switch (e.code) {
-      'invalid-argument' => _fieldsFailure(e.details, SignupFieldError.invalid),
-      'already-exists' => _fieldsFailure(e.details, SignupFieldError.exists),
-      _ => mapFirebaseException(e),
-    };
-
-/// `{fields: [..]}` with known keys only → every field gets [error].
-Failure _fieldsFailure(Object? details, SignupFieldError error) =>
-    switch (details) {
-      {'fields': final List<Object?> fields}
-          when fields.isNotEmpty &&
-              fields.every((f) => f is String && _fieldKeys.contains(f)) =>
-        ValidationFailure({
-          for (final f in fields.cast<String>()) f: error.name,
-        }),
-      _ => const ServerFailure(),
-    };
diff --git a/lib/features/auth/domain/repositories/auth_repository.dart b/lib/features/auth/domain/repositories/auth_repository.dart
index 8b0bbce..e2bce8a 100644
--- a/lib/features/auth/domain/repositories/auth_repository.dart
+++ b/lib/features/auth/domain/repositories/auth_repository.dart
@@ -1,25 +1,6 @@
-import '../../../../core/result/api_result.dart';
 import '../entities/app_user.dart';
 
-/// Signup form values. Raw from the form, or normalized when passed to
-/// [AuthRepository.createAccount].
-typedef SignupInput = ({
-  String firstName,
-  String lastName,
-  String email,
-  String phone,
-  String password,
-});
-
 abstract interface class AuthRepository {
   /// Emits the signed-in user, or `null` for a guest, on every session change.
   Stream<AppUser?> watchSession();
-
-  /// Creates the account on the server. Does not sign in.
-  Future<ApiResult<void>> createAccount(SignupInput input);
-
-  Future<ApiResult<void>> signIn({
-    required String email,
-    required String password,
-  });
 }
diff --git a/test/features/auth/data/data_sources/auth_remote_data_source_test.dart b/test/features/auth/data/data_sources/auth_remote_data_source_test.dart
index 83e1c89..f3414b8 100644
--- a/test/features/auth/data/data_sources/auth_remote_data_source_test.dart
+++ b/test/features/auth/data/data_sources/auth_remote_data_source_test.dart
@@ -1,10 +1,8 @@
 import 'dart:async';
 
-import 'package:cloud_functions/cloud_functions.dart';
 import 'package:firebase_auth/firebase_auth.dart';
 import 'package:flutter_test/flutter_test.dart';
 import 'package:hika_app/core/firebase/firebase_auth_provider.dart';
-import 'package:hika_app/core/firebase/functions_provider.dart';
 import 'package:hika_app/features/auth/data/data_sources/auth_remote_data_source.dart';
 import 'package:mocktail/mocktail.dart';
 
@@ -14,35 +12,16 @@ class _MockFirebaseAuth extends Mock implements FirebaseAuth {}
 
 class _MockUser extends Mock implements User {}
 
-class _MockUserCredential extends Mock implements UserCredential {}
-
-class _MockFunctionsProvider extends Mock implements FunctionsProvider {}
-
-class _MockFirebaseFunctions extends Mock implements FirebaseFunctions {}
-
-class _MockHttpsCallable extends Mock implements HttpsCallable {}
-
-class _MockHttpsCallableResult extends Mock
-    implements HttpsCallableResult<void> {}
-
 void main() {
   late _MockFirebaseAuthProvider mockProvider;
   late _MockFirebaseAuth mockAuth;
-  late _MockFunctionsProvider mockFunctionsProvider;
-  late _MockFirebaseFunctions mockFunctions;
-  late _MockHttpsCallable mockCallable;
   late AuthRemoteDataSource dataSource;
 
   setUp(() {
     mockProvider = _MockFirebaseAuthProvider();
     mockAuth = _MockFirebaseAuth();
-    mockFunctionsProvider = _MockFunctionsProvider();
-    mockFunctions = _MockFirebaseFunctions();
-    mockCallable = _MockHttpsCallable();
     when(() => mockProvider.instance).thenReturn(mockAuth);
-    when(() => mockFunctionsProvider.instance).thenReturn(mockFunctions);
-    when(() => mockFunctions.httpsCallable(any())).thenReturn(mockCallable);
-    dataSource = AuthRemoteDataSource(mockProvider, mockFunctionsProvider);
+    dataSource = AuthRemoteDataSource(mockProvider);
   });
 
   group('AuthRemoteDataSource', () {
@@ -65,92 +44,5 @@ void main() {
           ..close();
       });
     });
-
-    group('createAccount', () {
-      Future<void> act() => dataSource.createAccount(
-        firstName: 'Ahmed',
-        lastName: 'Ali',
-        email: 'a@b.co',
-        phone: '01012345678',
-        password: 'secret123',
-      );
-
-      test('should call the createAccount callable with the exact payload '
-          'when called', () async {
-        // Arrange
-        when(() => mockCallable.call<void>(any<dynamic>()))
-            .thenAnswer((_) async => _MockHttpsCallableResult());
-
-        // Act
-        await act();
-
-        // Assert
-        verify(() => mockFunctions.httpsCallable('createAccount')).called(1);
-        verify(
-          () => mockCallable.call<void>(<String, String>{
-            'firstName': 'Ahmed',
-            'lastName': 'Ali',
-            'email': 'a@b.co',
-            'phone': '01012345678',
-            'password': 'secret123',
-          }),
-        ).called(1);
-      });
-
-      test('should rethrow the exception when the callable fails', () async {
-        // Arrange
-        final error = FirebaseFunctionsException(
-          code: 'already-exists',
-          message: 'Email already in use.',
-        );
-        when(() => mockCallable.call<void>(any<dynamic>())).thenThrow(error);
-
-        // Act + Assert
-        await expectLater(act(), throwsA(same(error)));
-      });
-    });
-
-    group('signIn', () {
-      test(
-        'should forward email and password to Firebase Auth when called',
-        () async {
-          // Arrange
-          when(
-            () => mockAuth.signInWithEmailAndPassword(
-              email: any(named: 'email'),
-              password: any(named: 'password'),
-            ),
-          ).thenAnswer((_) async => _MockUserCredential());
-
-          // Act
-          await dataSource.signIn(email: 'a@b.co', password: 'secret123');
-
-          // Assert
-          verify(
-            () => mockAuth.signInWithEmailAndPassword(
-              email: 'a@b.co',
-              password: 'secret123',
-            ),
-          ).called(1);
-        },
-      );
-
-      test('should rethrow the exception when sign-in fails', () async {
-        // Arrange
-        final error = FirebaseAuthException(code: 'network-request-failed');
-        when(
-          () => mockAuth.signInWithEmailAndPassword(
-            email: any(named: 'email'),
-            password: any(named: 'password'),
-          ),
-        ).thenThrow(error);
-
-        // Act + Assert
-        await expectLater(
-          dataSource.signIn(email: 'a@b.co', password: 'secret123'),
-          throwsA(same(error)),
-        );
-      });
-    });
   });
 }
diff --git a/test/features/auth/data/repositories/auth_repository_impl_test.dart b/test/features/auth/data/repositories/auth_repository_impl_test.dart
index e179469..d61d898 100644
--- a/test/features/auth/data/repositories/auth_repository_impl_test.dart
+++ b/test/features/auth/data/repositories/auth_repository_impl_test.dart
@@ -1,28 +1,16 @@
 import 'dart:async';
 
-import 'package:cloud_functions/cloud_functions.dart';
 import 'package:firebase_auth/firebase_auth.dart';
 import 'package:flutter_test/flutter_test.dart';
-import 'package:hika_app/core/error/failure.dart';
-import 'package:hika_app/core/result/api_result.dart';
 import 'package:hika_app/features/auth/data/data_sources/auth_remote_data_source.dart';
 import 'package:hika_app/features/auth/data/repositories/auth_repository_impl.dart';
 import 'package:hika_app/features/auth/domain/entities/app_user.dart';
-import 'package:hika_app/features/auth/domain/repositories/auth_repository.dart';
 import 'package:mocktail/mocktail.dart';
 
 class _MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}
 
 class _MockUser extends Mock implements User {}
 
-const SignupInput _input = (
-  firstName: 'Ahmed',
-  lastName: 'Ali',
-  email: 'ahmed@example.com',
-  phone: '01012345678',
-  password: 'secret123',
-);
-
 void main() {
   late _MockAuthRemoteDataSource mockDataSource;
   late StreamController<User?> controller;
@@ -83,504 +71,5 @@ void main() {
           ..add(null);
       });
     });
-
-    group('createAccount', () {
-      Future<ApiResult<void>> act() => repository.createAccount(_input);
-
-      void stubCreateAccountSucceeds() {
-        when(
-          () => mockDataSource.createAccount(
-            firstName: any(named: 'firstName'),
-            lastName: any(named: 'lastName'),
-            email: any(named: 'email'),
-            phone: any(named: 'phone'),
-            password: any(named: 'password'),
-          ),
-        ).thenAnswer((_) async {});
-      }
-
-      void stubCreateAccountThrows(Object error) {
-        when(
-          () => mockDataSource.createAccount(
-            firstName: any(named: 'firstName'),
-            lastName: any(named: 'lastName'),
-            email: any(named: 'email'),
-            phone: any(named: 'phone'),
-            password: any(named: 'password'),
-          ),
-        ).thenThrow(error);
-      }
-
-      void stubCallableError(String code, {Object? details}) =>
-          stubCreateAccountThrows(
-            FirebaseFunctionsException(
-              code: code,
-              message: 'error',
-              details: details,
-            ),
-          );
-
-      test('should return ApiSuccess when the callable succeeds', () async {
-        // Arrange
-        stubCreateAccountSucceeds();
-
-        // Act
-        final result = await act();
-
-        // Assert
-        expect(result, const ApiSuccess<void>(null));
-      });
-
-      test('should pass every input value to the data source', () async {
-        // Arrange
-        stubCreateAccountSucceeds();
-
-        // Act
-        await act();
-
-        // Assert
-        verify(
-          () => mockDataSource.createAccount(
-            firstName: 'Ahmed',
-            lastName: 'Ali',
-            email: 'ahmed@example.com',
-            phone: '01012345678',
-            password: 'secret123',
-          ),
-        ).called(1);
-      });
-
-      test(
-        'should return invalid field errors when invalid-argument has fields',
-        () async {
-          // Arrange
-          stubCallableError(
-            'invalid-argument',
-            details: {
-              'fields': ['email', 'phone'],
-            },
-          );
-
-          // Act
-          final result = await act();
-
-          // Assert
-          expect(
-            result,
-            const ApiFailure<void>(
-              ValidationFailure({'email': 'invalid', 'phone': 'invalid'}),
-            ),
-          );
-        },
-      );
-
-      test('should return invalid for both name parts when invalid-argument '
-          'fields has firstName and lastName', () async {
-        // Arrange
-        stubCallableError(
-          'invalid-argument',
-          details: {
-            'fields': ['firstName', 'lastName'],
-          },
-        );
-
-        // Act
-        final result = await act();
-
-        // Assert
-        expect(
-          result,
-          const ApiFailure<void>(
-            ValidationFailure({'firstName': 'invalid', 'lastName': 'invalid'}),
-          ),
-        );
-      });
-
-      test(
-        'should return ServerFailure when invalid-argument fields has the old '
-        'name key',
-        () async {
-          // Arrange
-          stubCallableError(
-            'invalid-argument',
-            details: {
-              'fields': ['name'],
-            },
-          );
-
-          // Act
-          final result = await act();
-
-          // Assert
-          expect(result, const ApiFailure<void>(ServerFailure()));
-        },
-      );
-
-      test(
-        'should return ServerFailure when invalid-argument has no details',
-        () async {
-          // Arrange
-          stubCallableError('invalid-argument');
-
-          // Act
-          final result = await act();
-
-          // Assert
-          expect(result, const ApiFailure<void>(ServerFailure()));
-        },
-      );
-
-      test('should return ServerFailure when invalid-argument fields is not a list', () async {
-        // Arrange
-        stubCallableError('invalid-argument', details: {'fields': 'email'});
-
-        // Act
-        final result = await act();
-
-        // Assert
-        expect(result, const ApiFailure<void>(ServerFailure()));
-      });
-
-      test(
-        'should return ServerFailure when invalid-argument fields is empty',
-        () async {
-          // Arrange
-          stubCallableError(
-            'invalid-argument',
-            details: {'fields': <Object?>[]},
-          );
-
-          // Act
-          final result = await act();
-
-          // Assert
-          expect(result, const ApiFailure<void>(ServerFailure()));
-        },
-      );
-
-      test('should return ServerFailure when invalid-argument fields has a non string', () async {
-        // Arrange
-        stubCallableError(
-          'invalid-argument',
-          details: {
-            'fields': ['email', 1],
-          },
-        );
-
-        // Act
-        final result = await act();
-
-        // Assert
-        expect(result, const ApiFailure<void>(ServerFailure()));
-      });
-
-      test('should return ServerFailure when invalid-argument has an unknown field key', () async {
-        // Arrange
-        stubCallableError(
-          'invalid-argument',
-          details: {
-            'fields': ['email', 'birthday'],
-          },
-        );
-
-        // Act
-        final result = await act();
-
-        // Assert
-        expect(result, const ApiFailure<void>(ServerFailure()));
-      });
-
-      test(
-        'should return email exists when already-exists fields names the email',
-        () async {
-          // Arrange
-          stubCallableError(
-            'already-exists',
-            details: {
-              'fields': ['email'],
-            },
-          );
-
-          // Act
-          final result = await act();
-
-          // Assert
-          expect(
-            result,
-            const ApiFailure<void>(ValidationFailure({'email': 'exists'})),
-          );
-        },
-      );
-
-      test(
-        'should return phone exists when already-exists fields names the phone',
-        () async {
-          // Arrange
-          stubCallableError(
-            'already-exists',
-            details: {
-              'fields': ['phone'],
-            },
-          );
-
-          // Act
-          final result = await act();
-
-          // Assert
-          expect(
-            result,
-            const ApiFailure<void>(ValidationFailure({'phone': 'exists'})),
-          );
-        },
-      );
-
-      test('should return both exists errors when already-exists fields names email and phone', () async {
-        // Arrange
-        stubCallableError(
-          'already-exists',
-          details: {
-            'fields': ['email', 'phone'],
-          },
-        );
-
-        // Act
-        final result = await act();
-
-        // Assert
-        expect(
-          result,
-          const ApiFailure<void>(
-            ValidationFailure({'email': 'exists', 'phone': 'exists'}),
-          ),
-        );
-      });
-
-      test(
-        'should return ServerFailure when already-exists has no details',
-        () async {
-          // Arrange
-          stubCallableError('already-exists');
-
-          // Act
-          final result = await act();
-
-          // Assert
-          expect(result, const ApiFailure<void>(ServerFailure()));
-        },
-      );
-
-      test('should return ServerFailure when already-exists uses the old single field shape', () async {
-        // Arrange
-        stubCallableError('already-exists', details: {'field': 'email'});
-
-        // Act
-        final result = await act();
-
-        // Assert
-        expect(result, const ApiFailure<void>(ServerFailure()));
-      });
-
-      test(
-        'should return ServerFailure when already-exists fields is empty',
-        () async {
-          // Arrange
-          stubCallableError('already-exists', details: {'fields': <Object?>[]});
-
-          // Act
-          final result = await act();
-
-          // Assert
-          expect(result, const ApiFailure<void>(ServerFailure()));
-        },
-      );
-
-      test('should return ServerFailure when already-exists fields has a non string', () async {
-        // Arrange
-        stubCallableError(
-          'already-exists',
-          details: {
-            'fields': ['email', 1],
-          },
-        );
-
-        // Act
-        final result = await act();
-
-        // Assert
-        expect(result, const ApiFailure<void>(ServerFailure()));
-      });
-
-      test('should return ServerFailure when already-exists fields has the profile key', () async {
-        // Arrange
-        stubCallableError(
-          'already-exists',
-          details: {
-            'fields': ['profile'],
-          },
-        );
-
-        // Act
-        final result = await act();
-
-        // Assert
-        expect(result, const ApiFailure<void>(ServerFailure()));
-      });
-
-      test(
-        'should return NetworkFailure when the callable is unavailable',
-        () async {
-          // Arrange
-          stubCallableError('unavailable');
-
-          // Act
-          final result = await act();
-
-          // Assert
-          expect(result, const ApiFailure<void>(NetworkFailure()));
-        },
-      );
-
-      test(
-        'should return RateLimitFailure when the callable is rate limited',
-        () async {
-          // Arrange
-          stubCallableError('resource-exhausted');
-
-          // Act
-          final result = await act();
-
-          // Assert
-          expect(result, const ApiFailure<void>(RateLimitFailure()));
-        },
-      );
-
-      test(
-        'should return ServerFailure when the callable fails internally',
-        () async {
-          // Arrange
-          stubCallableError('internal');
-
-          // Act
-          final result = await act();
-
-          // Assert
-          expect(result, const ApiFailure<void>(ServerFailure()));
-        },
-      );
-
-      test(
-        'should return ServerFailure when an unknown exception is thrown',
-        () async {
-          // Arrange
-          stubCreateAccountThrows(Exception('unknown'));
-
-          // Act
-          final result = await act();
-
-          // Assert
-          expect(result, const ApiFailure<void>(ServerFailure()));
-        },
-      );
-
-      test('should return ServerFailure when an Error is thrown', () async {
-        // Arrange
-        stubCreateAccountThrows(StateError('bad state'));
-
-        // Act
-        final result = await act();
-
-        // Assert
-        expect(result, const ApiFailure<void>(ServerFailure()));
-      });
-    });
-
-    group('signIn', () {
-      Future<ApiResult<void>> act() =>
-          repository.signIn(email: 'ahmed@example.com', password: 'secret123');
-
-      void stubSignInSucceeds() {
-        when(
-          () => mockDataSource.signIn(
-            email: any(named: 'email'),
-            password: any(named: 'password'),
-          ),
-        ).thenAnswer((_) async {});
-      }
-
-      void stubSignInThrows(Object error) {
-        when(
-          () => mockDataSource.signIn(
-            email: any(named: 'email'),
-            password: any(named: 'password'),
-          ),
-        ).thenThrow(error);
-      }
-
-      test('should return ApiSuccess when sign-in succeeds', () async {
-        // Arrange
-        stubSignInSucceeds();
-
-        // Act
-        final result = await act();
-
-        // Assert
-        expect(result, const ApiSuccess<void>(null));
-      });
-
-      test('should pass email and password to the data source', () async {
-        // Arrange
-        stubSignInSucceeds();
-
-        // Act
-        await act();
-
-        // Assert
-        verify(
-          () => mockDataSource.signIn(
-            email: 'ahmed@example.com',
-            password: 'secret123',
-          ),
-        ).called(1);
-      });
-
-      test('should return NetworkFailure when there is no network', () async {
-        // Arrange
-        stubSignInThrows(FirebaseAuthException(code: 'network-request-failed'));
-
-        // Act
-        final result = await act();
-
-        // Assert
-        expect(result, const ApiFailure<void>(NetworkFailure()));
-      });
-
-      test(
-        'should return ServerFailure when the auth code is unknown',
-        () async {
-          // Arrange
-          stubSignInThrows(FirebaseAuthException(code: 'internal-error'));
-
-          // Act
-          final result = await act();
-
-          // Assert
-          expect(result, const ApiFailure<void>(ServerFailure()));
-        },
-      );
-
-      test(
-        'should return ServerFailure when an unknown exception is thrown',
-        () async {
-          // Arrange
-          stubSignInThrows(Exception('unknown'));
-
-          // Act
-          final result = await act();
-
-          // Assert
-          expect(result, const ApiFailure<void>(ServerFailure()));
-        },
-      );
-    });
   });
 }
diff --git a/lib/features/auth/domain/profile/phone_rules.dart b/lib/features/auth/domain/profile/phone_rules.dart
new file mode 100644
index 0000000..d41585e
--- /dev/null
+++ b/lib/features/auth/domain/profile/phone_rules.dart
@@ -0,0 +1,29 @@
+// Client copy of the server phone check (functions/src/auth/validators.ts).
+// The server stays the source of truth: this only gives early feedback.
+
+final _phonePattern = RegExp(r'^01[0-9]{9}$');
+final _whitespacePattern = RegExp(r'\s');
+
+const _arabicIndicZero = 0x0660;
+const _persianZero = 0x06F0;
+const _asciiZero = 0x0030;
+
+/// Arabic-Indic and Persian digits → ASCII, all whitespace removed.
+String normalizePhone(String phone) =>
+    _toAsciiDigits(phone).replaceAll(_whitespacePattern, '');
+
+/// Egyptian mobile number: `01` + 9 digits, checked after [normalizePhone].
+bool isValidPhone(String raw) => _phonePattern.hasMatch(normalizePhone(raw));
+
+String _toAsciiDigits(String value) {
+  final codes = value.codeUnits.map((code) {
+    if (code >= _arabicIndicZero && code <= _arabicIndicZero + 9) {
+      return code - _arabicIndicZero + _asciiZero;
+    }
+    if (code >= _persianZero && code <= _persianZero + 9) {
+      return code - _persianZero + _asciiZero;
+    }
+    return code;
+  });
+  return String.fromCharCodes(codes);
+}
diff --git a/test/features/auth/domain/profile/phone_rules_test.dart b/test/features/auth/domain/profile/phone_rules_test.dart
new file mode 100644
index 0000000..88b89d5
--- /dev/null
+++ b/test/features/auth/domain/profile/phone_rules_test.dart
@@ -0,0 +1,71 @@
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/features/auth/domain/profile/phone_rules.dart';
+
+void main() {
+  group('isValidPhone', () {
+    test('should return true when the phone is 01 and 9 digits', () {
+      expect(isValidPhone('01012345678'), isTrue);
+    });
+
+    test('should return true when the phone is in Arabic-Indic digits', () {
+      expect(isValidPhone('٠١٠١٢٣٤٥٦٧٨'), isTrue);
+    });
+
+    test('should return true when the phone is in Persian digits', () {
+      expect(isValidPhone('۰۱۰۱۲۳۴۵۶۷۸'), isTrue);
+    });
+
+    test('should return true when the phone has spaces inside and around', () {
+      expect(isValidPhone(' 010 1234 5678 '), isTrue);
+    });
+
+    test('should return false when the phone does not start with 01', () {
+      expect(isValidPhone('02012345678'), isFalse);
+    });
+
+    test('should return false when the phone has 10 digits', () {
+      expect(isValidPhone('0101234567'), isFalse);
+    });
+
+    test('should return false when the phone has 12 digits', () {
+      expect(isValidPhone('010123456789'), isFalse);
+    });
+
+    test('should return false when the phone has the country code', () {
+      expect(isValidPhone('+201012345678'), isFalse);
+    });
+
+    test('should return false when the phone has dashes', () {
+      expect(isValidPhone('010-1234-5678'), isFalse);
+    });
+
+    test('should return false when the phone has letters', () {
+      expect(isValidPhone('0101234567a'), isFalse);
+    });
+
+    test('should return false when the phone is empty', () {
+      expect(isValidPhone(''), isFalse);
+    });
+  });
+
+  group('normalizePhone', () {
+    test(
+      'should turn Arabic-Indic digits into ASCII when the phone has them',
+      () {
+        expect(normalizePhone('٠١٢٣٤٥٦٧٨٩'), '0123456789');
+      },
+    );
+
+    test('should turn Persian digits into ASCII when the phone has them', () {
+      expect(normalizePhone('۰۱۲۳۴۵۶۷۸۹'), '0123456789');
+    });
+
+    test('should remove all spaces when the phone has them', () {
+      expect(normalizePhone(' 010\t1234 5678 '), '01012345678');
+    });
+
+    test('should keep other characters when they are not digits or spaces', () {
+      expect(normalizePhone('+20-10'), '+20-10');
+    });
+  });
+}
````
