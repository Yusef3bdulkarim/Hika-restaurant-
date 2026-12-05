# auth-03-05 — Repository error mapping

## Problem
- `AuthRepositoryImpl.createAccount` / `signIn` threw `UnimplementedError`. They must turn every Firebase / unknown exception into a typed `Failure` inside `ApiResult`
- The server sends field errors in `FirebaseFunctionsException.details`. That is external input, so it must be checked before the app trusts it

## Assumptions
- The server's field keys are the same as `SignupField` names (`name`, `email`, `phone`, `password`). I checked `FieldKey` in `functions/src/auth/validators.ts`
- Error values are `SignupFieldError` names (`invalid`, `exists`). `ValidationFailure` stays `Map<String, String>` like the rest of `core/`
- A `FirebaseException` that is not a callable error in `createAccount` (not expected from the data source) → `ServerFailure`

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Any unexpected `details` shape → `ServerFailure` (no partial field errors) | keep the known keys and drop the unknown ones | a half-read error shows the user a wrong form; a generic error is honest | if the server adds a new field key, the client shows a generic error until it is updated |
| Parse `details` with map / list patterns + `when` guards | `as Map` / `as List` casts in a `try` | no cast can throw; every shape is handled by the `switch`; the `_` case is the fallback | the guard is long; `fields.cast<String>()` is safe only because the guard checked every item first |
| Allowed keys from `SignupField.values` | a hard-coded `{'name', 'email', ...}` set | one source of truth (domain); a new field is added in one place | the data layer depends on a domain enum (allowed: data → domain) |
| Other callable codes → `mapFirebaseException` (core) | a separate switch here | `unavailable`, `resource-exhausted`, `internal` already mapped in `core/` | none |
| `signIn` catches `FirebaseException` (base class) | `FirebaseAuthException` only | `FirebaseAuthException` extends it; the core mapper takes the base type | none |
| Also catch `Error` → `ServerFailure` | let `Error` crash | same as `AppConfigRepositoryImpl` (project convention); the user sees an error state, not a stuck spinner | a real programming bug (`TypeError`) is hidden behind a generic message. Tests and analyze must catch those |
| Test `tearDown` → `unawaited(controller.close())` | `await controller.close()` | awaiting `close()` on a single-subscription stream nobody listened to never completes, so every new test hung | the close is fire-and-forget (fine in tests) |

## Thinking steps
1. Read the plan: 5 mappings + defensive parsing + "unknown key → `ServerFailure`"
2. Read the server error format (`invalid-argument` + `{fields: [...]}`, `already-exists` + `{field}`)
3. Checked `core/firebase/firebase_failure_mapper.dart` so I reuse it for every other code
4. Wrote the success paths, then one `switch` per code, then a `switch` on `details` shape
5. Listed every bad shape (null, not a list, empty, non-string item, unknown key, wrong field type) → one test each
6. Mutations: removed `isNotEmpty`, the `is String` check, the key check → a test failed each time

## Files
- `lib/features/auth/data/repositories/auth_repository_impl.dart` — `createAccount` / `signIn` return `ApiResult`, plus `_mapCreateAccountError`
- `test/features/auth/data/repositories/auth_repository_impl_test.dart` — 23 new tests + the `tearDown` fix

## Principles & patterns
- **Map errors once, at the data boundary** — repository is the only place exceptions become `Failure` — overkill: never
- **Treat server data as untrusted input** — `details` is validated, not cast — overkill for values your own code built in the same process
- **Whitelist, not blacklist** — only known field keys pass — overkill if the key never reaches UI logic
- **Pattern matching (`switch` + `when`)** — replaces nested `if` + casts — overkill for a single `is` check

## Tests
- `createAccount`: success · every input value forwarded · `invalid-argument` with fields → `{email: invalid, phone: invalid}` · email / phone `exists`
- Bad `details`: no details · fields not a list · empty list · non-string item · unknown key · `already-exists` with no details / non-string / unknown key → all `ServerFailure` (each guard has a test that fails if it is removed)
- Other codes: `unavailable` → `NetworkFailure` · `resource-exhausted` → `RateLimitFailure` · `internal` → `ServerFailure` · unknown `Exception` / `Error` → `ServerFailure`
- `signIn`: success · args forwarded · `network-request-failed` → `NetworkFailure` · unknown auth code → `ServerFailure` · unknown exception → `ServerFailure`
- Not tested: every auth code (the core mapper has its own tests) · real emulator (device check in 11)

## Quiz
1. Why return `ServerFailure` for `{fields: ['email', 'age']}` instead of a field error only on `email`?
2. Why is `fields.cast<String>()` safe here but would be dangerous without the `when` guard?
3. What changes for the app when the server adds a new `FieldKey` but the client is not updated?
4. Why does `await controller.close()` hang when no test listened to the stream?
5. What is the risk of `on Error`, and what in this project protects against it?

## Diff

````diff
diff --git a/lib/features/auth/data/repositories/auth_repository_impl.dart b/lib/features/auth/data/repositories/auth_repository_impl.dart
index 26b4bb0..64759d3 100644
--- a/lib/features/auth/data/repositories/auth_repository_impl.dart
+++ b/lib/features/auth/data/repositories/auth_repository_impl.dart
@@ -1,6 +1,12 @@
+import 'package:cloud_functions/cloud_functions.dart';
+import 'package:firebase_core/firebase_core.dart';
+
+import '../../../../core/error/failure.dart';
+import '../../../../core/firebase/firebase_failure_mapper.dart';
 import '../../../../core/result/api_result.dart';
 import '../../domain/entities/app_user.dart';
 import '../../domain/repositories/auth_repository.dart';
+import '../../domain/signup/signup_rules.dart';
 import '../data_sources/auth_remote_data_source.dart';
 
 class AuthRepositoryImpl implements AuthRepository {
@@ -13,15 +19,65 @@ class AuthRepositoryImpl implements AuthRepository {
     (user) => user == null ? null : AppUser(uid: user.uid),
   );
 
-  // Filled in auth 03-05 (repository error mapping).
   @override
-  Future<ApiResult<void>> createAccount(SignupInput input) =>
-      throw UnimplementedError();
+  Future<ApiResult<void>> createAccount(SignupInput input) async {
+    try {
+      await _dataSource.createAccount(
+        name: input.name,
+        email: input.email,
+        phone: input.phone,
+        password: input.password,
+      );
+      return const ApiSuccess(null);
+    } on FirebaseFunctionsException catch (e) {
+      return ApiFailure(_mapCreateAccountError(e));
+    } on Exception {
+      return const ApiFailure(ServerFailure());
+    } on Error {
+      return const ApiFailure(ServerFailure());
+    }
+  }
 
-  // Filled in auth 03-05 (repository error mapping).
   @override
   Future<ApiResult<void>> signIn({
     required String email,
     required String password,
-  }) => throw UnimplementedError();
+  }) async {
+    try {
+      await _dataSource.signIn(email: email, password: password);
+      return const ApiSuccess(null);
+    } on FirebaseException catch (e) {
+      return ApiFailure(mapFirebaseException(e));
+    } on Exception {
+      return const ApiFailure(ServerFailure());
+    } on Error {
+      return const ApiFailure(ServerFailure());
+    }
+  }
 }
+
+/// Server field keys this client knows (`FieldKey` in
+/// `functions/src/auth/validators.ts`).
+final Set<String> _fieldKeys = {for (final f in SignupField.values) f.name};
+
+/// `details` comes from the server: anything not in the expected shape →
+/// [ServerFailure] (never a partial or guessed field error).
+Failure _mapCreateAccountError(FirebaseFunctionsException e) =>
+    switch (e.code) {
+      'invalid-argument' => switch (e.details) {
+        {'fields': final List<Object?> fields}
+            when fields.isNotEmpty &&
+                fields.every((f) => f is String && _fieldKeys.contains(f)) =>
+          ValidationFailure({
+            for (final f in fields.cast<String>())
+              f: SignupFieldError.invalid.name,
+          }),
+        _ => const ServerFailure(),
+      },
+      'already-exists' => switch (e.details) {
+        {'field': final String field} when _fieldKeys.contains(field) =>
+          ValidationFailure({field: SignupFieldError.exists.name}),
+        _ => const ServerFailure(),
+      },
+      _ => mapFirebaseException(e),
+    };
diff --git a/test/features/auth/data/repositories/auth_repository_impl_test.dart b/test/features/auth/data/repositories/auth_repository_impl_test.dart
index fe0a209..3f76ca9 100644
--- a/test/features/auth/data/repositories/auth_repository_impl_test.dart
+++ b/test/features/auth/data/repositories/auth_repository_impl_test.dart
@@ -1,16 +1,27 @@
 import 'dart:async';
 
+import 'package:cloud_functions/cloud_functions.dart';
 import 'package:firebase_auth/firebase_auth.dart';
 import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/error/failure.dart';
+import 'package:hika_app/core/result/api_result.dart';
 import 'package:hika_app/features/auth/data/data_sources/auth_remote_data_source.dart';
 import 'package:hika_app/features/auth/data/repositories/auth_repository_impl.dart';
 import 'package:hika_app/features/auth/domain/entities/app_user.dart';
+import 'package:hika_app/features/auth/domain/repositories/auth_repository.dart';
 import 'package:mocktail/mocktail.dart';
 
 class _MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}
 
 class _MockUser extends Mock implements User {}
 
+const SignupInput _input = (
+  name: 'Ahmed',
+  email: 'ahmed@example.com',
+  phone: '01012345678',
+  password: 'secret123',
+);
+
 void main() {
   late _MockAuthRemoteDataSource mockDataSource;
   late StreamController<User?> controller;
@@ -24,7 +35,8 @@ void main() {
     repository = AuthRepositoryImpl(mockDataSource);
   });
 
-  tearDown(() => controller.close());
+  // Not awaited: close() never completes when no test listened to the stream.
+  tearDown(() => unawaited(controller.close()));
 
   _MockUser userWithUid(String uid) {
     final user = _MockUser();
@@ -70,5 +82,408 @@ void main() {
           ..add(null);
       });
     });
+
+    group('createAccount', () {
+      Future<ApiResult<void>> act() => repository.createAccount(_input);
+
+      void stubCreateAccountSucceeds() {
+        when(
+          () => mockDataSource.createAccount(
+            name: any(named: 'name'),
+            email: any(named: 'email'),
+            phone: any(named: 'phone'),
+            password: any(named: 'password'),
+          ),
+        ).thenAnswer((_) async {});
+      }
+
+      void stubCreateAccountThrows(Object error) {
+        when(
+          () => mockDataSource.createAccount(
+            name: any(named: 'name'),
+            email: any(named: 'email'),
+            phone: any(named: 'phone'),
+            password: any(named: 'password'),
+          ),
+        ).thenThrow(error);
+      }
+
+      void stubCallableError(String code, {Object? details}) =>
+          stubCreateAccountThrows(
+            FirebaseFunctionsException(
+              code: code,
+              message: 'error',
+              details: details,
+            ),
+          );
+
+      test('should return ApiSuccess when the callable succeeds', () async {
+        // Arrange
+        stubCreateAccountSucceeds();
+
+        // Act
+        final result = await act();
+
+        // Assert
+        expect(result, const ApiSuccess<void>(null));
+      });
+
+      test('should pass every input value to the data source', () async {
+        // Arrange
+        stubCreateAccountSucceeds();
+
+        // Act
+        await act();
+
+        // Assert
+        verify(
+          () => mockDataSource.createAccount(
+            name: 'Ahmed',
+            email: 'ahmed@example.com',
+            phone: '01012345678',
+            password: 'secret123',
+          ),
+        ).called(1);
+      });
+
+      test(
+        'should return invalid field errors when invalid-argument has fields',
+        () async {
+          // Arrange
+          stubCallableError(
+            'invalid-argument',
+            details: {
+              'fields': ['email', 'phone'],
+            },
+          );
+
+          // Act
+          final result = await act();
+
+          // Assert
+          expect(
+            result,
+            const ApiFailure<void>(
+              ValidationFailure({'email': 'invalid', 'phone': 'invalid'}),
+            ),
+          );
+        },
+      );
+
+      test(
+        'should return ServerFailure when invalid-argument has no details',
+        () async {
+          // Arrange
+          stubCallableError('invalid-argument');
+
+          // Act
+          final result = await act();
+
+          // Assert
+          expect(result, const ApiFailure<void>(ServerFailure()));
+        },
+      );
+
+      test(
+        'should return ServerFailure when invalid-argument fields is not a list',
+        () async {
+          // Arrange
+          stubCallableError('invalid-argument', details: {'fields': 'email'});
+
+          // Act
+          final result = await act();
+
+          // Assert
+          expect(result, const ApiFailure<void>(ServerFailure()));
+        },
+      );
+
+      test(
+        'should return ServerFailure when invalid-argument fields is empty',
+        () async {
+          // Arrange
+          stubCallableError(
+            'invalid-argument',
+            details: {'fields': <Object?>[]},
+          );
+
+          // Act
+          final result = await act();
+
+          // Assert
+          expect(result, const ApiFailure<void>(ServerFailure()));
+        },
+      );
+
+      test(
+        'should return ServerFailure when invalid-argument fields has a non string',
+        () async {
+          // Arrange
+          stubCallableError(
+            'invalid-argument',
+            details: {
+              'fields': ['email', 1],
+            },
+          );
+
+          // Act
+          final result = await act();
+
+          // Assert
+          expect(result, const ApiFailure<void>(ServerFailure()));
+        },
+      );
+
+      test(
+        'should return ServerFailure when invalid-argument has an unknown field key',
+        () async {
+          // Arrange
+          stubCallableError(
+            'invalid-argument',
+            details: {
+              'fields': ['email', 'birthday'],
+            },
+          );
+
+          // Act
+          final result = await act();
+
+          // Assert
+          expect(result, const ApiFailure<void>(ServerFailure()));
+        },
+      );
+
+      test(
+        'should return email exists when already-exists names the email',
+        () async {
+          // Arrange
+          stubCallableError('already-exists', details: {'field': 'email'});
+
+          // Act
+          final result = await act();
+
+          // Assert
+          expect(
+            result,
+            const ApiFailure<void>(ValidationFailure({'email': 'exists'})),
+          );
+        },
+      );
+
+      test(
+        'should return phone exists when already-exists names the phone',
+        () async {
+          // Arrange
+          stubCallableError('already-exists', details: {'field': 'phone'});
+
+          // Act
+          final result = await act();
+
+          // Assert
+          expect(
+            result,
+            const ApiFailure<void>(ValidationFailure({'phone': 'exists'})),
+          );
+        },
+      );
+
+      test(
+        'should return ServerFailure when already-exists has no details',
+        () async {
+          // Arrange
+          stubCallableError('already-exists');
+
+          // Act
+          final result = await act();
+
+          // Assert
+          expect(result, const ApiFailure<void>(ServerFailure()));
+        },
+      );
+
+      test(
+        'should return ServerFailure when already-exists field is not a string',
+        () async {
+          // Arrange
+          stubCallableError('already-exists', details: {'field': 1});
+
+          // Act
+          final result = await act();
+
+          // Assert
+          expect(result, const ApiFailure<void>(ServerFailure()));
+        },
+      );
+
+      test(
+        'should return ServerFailure when already-exists has an unknown field key',
+        () async {
+          // Arrange
+          stubCallableError('already-exists', details: {'field': 'profile'});
+
+          // Act
+          final result = await act();
+
+          // Assert
+          expect(result, const ApiFailure<void>(ServerFailure()));
+        },
+      );
+
+      test(
+        'should return NetworkFailure when the callable is unavailable',
+        () async {
+          // Arrange
+          stubCallableError('unavailable');
+
+          // Act
+          final result = await act();
+
+          // Assert
+          expect(result, const ApiFailure<void>(NetworkFailure()));
+        },
+      );
+
+      test(
+        'should return RateLimitFailure when the callable is rate limited',
+        () async {
+          // Arrange
+          stubCallableError('resource-exhausted');
+
+          // Act
+          final result = await act();
+
+          // Assert
+          expect(result, const ApiFailure<void>(RateLimitFailure()));
+        },
+      );
+
+      test(
+        'should return ServerFailure when the callable fails internally',
+        () async {
+          // Arrange
+          stubCallableError('internal');
+
+          // Act
+          final result = await act();
+
+          // Assert
+          expect(result, const ApiFailure<void>(ServerFailure()));
+        },
+      );
+
+      test(
+        'should return ServerFailure when an unknown exception is thrown',
+        () async {
+          // Arrange
+          stubCreateAccountThrows(Exception('unknown'));
+
+          // Act
+          final result = await act();
+
+          // Assert
+          expect(result, const ApiFailure<void>(ServerFailure()));
+        },
+      );
+
+      test('should return ServerFailure when an Error is thrown', () async {
+        // Arrange
+        stubCreateAccountThrows(StateError('bad state'));
+
+        // Act
+        final result = await act();
+
+        // Assert
+        expect(result, const ApiFailure<void>(ServerFailure()));
+      });
+    });
+
+    group('signIn', () {
+      Future<ApiResult<void>> act() =>
+          repository.signIn(email: 'ahmed@example.com', password: 'secret123');
+
+      void stubSignInSucceeds() {
+        when(
+          () => mockDataSource.signIn(
+            email: any(named: 'email'),
+            password: any(named: 'password'),
+          ),
+        ).thenAnswer((_) async {});
+      }
+
+      void stubSignInThrows(Object error) {
+        when(
+          () => mockDataSource.signIn(
+            email: any(named: 'email'),
+            password: any(named: 'password'),
+          ),
+        ).thenThrow(error);
+      }
+
+      test('should return ApiSuccess when sign-in succeeds', () async {
+        // Arrange
+        stubSignInSucceeds();
+
+        // Act
+        final result = await act();
+
+        // Assert
+        expect(result, const ApiSuccess<void>(null));
+      });
+
+      test('should pass email and password to the data source', () async {
+        // Arrange
+        stubSignInSucceeds();
+
+        // Act
+        await act();
+
+        // Assert
+        verify(
+          () => mockDataSource.signIn(
+            email: 'ahmed@example.com',
+            password: 'secret123',
+          ),
+        ).called(1);
+      });
+
+      test('should return NetworkFailure when there is no network', () async {
+        // Arrange
+        stubSignInThrows(FirebaseAuthException(code: 'network-request-failed'));
+
+        // Act
+        final result = await act();
+
+        // Assert
+        expect(result, const ApiFailure<void>(NetworkFailure()));
+      });
+
+      test(
+        'should return ServerFailure when the auth code is unknown',
+        () async {
+          // Arrange
+          stubSignInThrows(FirebaseAuthException(code: 'internal-error'));
+
+          // Act
+          final result = await act();
+
+          // Assert
+          expect(result, const ApiFailure<void>(ServerFailure()));
+        },
+      );
+
+      test(
+        'should return ServerFailure when an unknown exception is thrown',
+        () async {
+          // Arrange
+          stubSignInThrows(Exception('unknown'));
+
+          // Act
+          final result = await act();
+
+          // Assert
+          expect(result, const ApiFailure<void>(ServerFailure()));
+        },
+      );
+    });
   });
 }
````
