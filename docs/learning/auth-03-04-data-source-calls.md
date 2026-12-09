# auth-03-04 — Data source calls

## Problem
- The repository (05) needs two raw Firebase calls: the `createAccount` callable and `signInWithEmailAndPassword`
- The data source only makes the calls. It does not map errors: exceptions go up to the repository

## Assumptions
- The `{uid}` that `createAccount` returns is not needed: the session comes from `authStateChanges()`, so the data source returns `void`
- The payload keys are the ones `parseSignup` reads on the server (`name`, `email`, `phone`, `password`). I checked them in `functions/src/auth/`

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `createAccount` takes named params (the plan said a `Map`) | `createAccount(Map<String, dynamic>)` built by the repository | the callable's wire format (keys) lives in one place, the data layer edge; a typo in a key fails a test here; the compiler checks the params | the signature is longer; adding a field means editing one more method |
| `FunctionsProvider` injected as a 2nd constructor param | a separate `AuthFunctionsDataSource` | both calls belong to the auth remote; one class = one DI entry | the constructor grows; fine at 2 deps |
| `call<void>` with the result discarded | parse `{uid}` | YAGNI: nothing reads the uid | if a later feature needs the uid, change the return type |
| No `try/catch` | catching and wrapping in a custom exception | the plan puts mapping in 05; one mapping place = no double handling | the data source contract is "throws Firebase exceptions" (written in a doc comment) |

## Thinking steps
1. Read the plan: two calls, exceptions pass through, `authStateChanges()` untouched
2. Checked the package APIs (`httpsCallable`, `HttpsCallable.call<T>`, `signInWithEmailAndPassword`). They are plain classes, so mocktail can mock them
3. Checked the server's input keys, so the payload matches
4. Added the provider dependency, then updated DI (`sl(), sl()`)
5. Tests: exact name + exact payload, forwarded args, the same exception instance rethrown
6. Mutation: renamed `phone` → `mobile` in the payload → the payload test fails

## Files
- `lib/features/auth/data/data_sources/auth_remote_data_source.dart` — adds `createAccount` + `signIn`
- `lib/core/di/injection.dart` — passes `FunctionsProvider` to the data source
- `test/features/auth/data/data_sources/auth_remote_data_source_test.dart` — 4 new tests

## Principles & patterns
- **Thin data source** — only Firebase calls, no logic and no mapping — overkill only if the source needed caching or retries (it doesn't)
- **Provider wrapper for testability** — `FunctionsProvider.instance` is mocked instead of the static `FirebaseFunctions.instanceFor` — overkill if nothing needed mocking
- **Exceptions flow up, mapped once** (data boundary = repository) — overkill: never, it keeps error handling in one place

## Tests
- `should call the createAccount callable with the exact payload when called` — the callable name + the exact map (a key typo or an extra key fails the test)
- `should rethrow the exception when the callable fails` — `same(error)`: the error is not wrapped or swallowed
- `should forward email and password to Firebase Auth when called` — both args reach Firebase unchanged
- `should rethrow the exception when sign-in fails` — same idea for Auth
- Not tested: the real network / emulator (device check in 11) · region (covered in 03-03)

## Quiz
1. Why does the data source own the payload keys instead of the repository?
2. What would `throwsA(isA<FirebaseFunctionsException>())` miss that `throwsA(same(error))` catches?
3. Why is the `uid` from the callable ignored, and how does the app still learn the user is signed in?
4. Where will `already-exists` turn into `ValidationFailure`, and why not here?
5. Why `any<dynamic>()` in `call<void>(any<dynamic>())`?

## Diff

````diff
diff --git a/lib/core/di/injection.dart b/lib/core/di/injection.dart
index 2c8c22a..dd18487 100644
--- a/lib/core/di/injection.dart
+++ b/lib/core/di/injection.dart
@@ -76,7 +76,7 @@ void configureDependencies() {
       () => ConnectivityBloc(sl()),
     )
     ..registerLazySingleton<AuthRemoteDataSource>(
-      () => AuthRemoteDataSource(sl()),
+      () => AuthRemoteDataSource(sl(), sl()),
     )
     ..registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(sl()))
     ..registerLazySingleton<WatchSession>(() => WatchSession(sl()))
diff --git a/lib/features/auth/data/data_sources/auth_remote_data_source.dart b/lib/features/auth/data/data_sources/auth_remote_data_source.dart
index 142a541..1550fcb 100644
--- a/lib/features/auth/data/data_sources/auth_remote_data_source.dart
+++ b/lib/features/auth/data/data_sources/auth_remote_data_source.dart
@@ -1,13 +1,42 @@
 import 'package:firebase_auth/firebase_auth.dart';
 
 import '../../../../core/firebase/firebase_auth_provider.dart';
+import '../../../../core/firebase/functions_provider.dart';
 
 class AuthRemoteDataSource {
-  AuthRemoteDataSource(this._authProvider);
+  AuthRemoteDataSource(this._authProvider, this._functionsProvider);
 
   final FirebaseAuthProvider _authProvider;
+  final FunctionsProvider _functionsProvider;
 
   /// Emits the restored user (or `null`) right after subscribe, then on every
   /// sign-in and sign-out.
   Stream<User?> authStateChanges() => _authProvider.instance.authStateChanges();
+
+  /// Calls the `createAccount` callable. Throws `FirebaseFunctionsException`
+  /// on failure (mapped by the repository).
+  Future<void> createAccount({
+    required String name,
+    required String email,
+    required String phone,
+    required String password,
+  }) async {
+    // Keys must match `parseSignup` in `functions/src/auth/validators.ts`.
+    await _functionsProvider.instance.httpsCallable('createAccount').call<void>(
+      <String, String>{
+        'name': name,
+        'email': email,
+        'phone': phone,
+        'password': password,
+      },
+    );
+  }
+
+  /// Throws `FirebaseAuthException` on failure (mapped by the repository).
+  Future<void> signIn({required String email, required String password}) async {
+    await _authProvider.instance.signInWithEmailAndPassword(
+      email: email,
+      password: password,
+    );
+  }
 }
diff --git a/test/features/auth/data/data_sources/auth_remote_data_source_test.dart b/test/features/auth/data/data_sources/auth_remote_data_source_test.dart
index f3414b8..e6c6c58 100644
--- a/test/features/auth/data/data_sources/auth_remote_data_source_test.dart
+++ b/test/features/auth/data/data_sources/auth_remote_data_source_test.dart
@@ -1,8 +1,10 @@
 import 'dart:async';
 
+import 'package:cloud_functions/cloud_functions.dart';
 import 'package:firebase_auth/firebase_auth.dart';
 import 'package:flutter_test/flutter_test.dart';
 import 'package:hika_app/core/firebase/firebase_auth_provider.dart';
+import 'package:hika_app/core/firebase/functions_provider.dart';
 import 'package:hika_app/features/auth/data/data_sources/auth_remote_data_source.dart';
 import 'package:mocktail/mocktail.dart';
 
@@ -12,16 +14,35 @@ class _MockFirebaseAuth extends Mock implements FirebaseAuth {}
 
 class _MockUser extends Mock implements User {}
 
+class _MockUserCredential extends Mock implements UserCredential {}
+
+class _MockFunctionsProvider extends Mock implements FunctionsProvider {}
+
+class _MockFirebaseFunctions extends Mock implements FirebaseFunctions {}
+
+class _MockHttpsCallable extends Mock implements HttpsCallable {}
+
+class _MockHttpsCallableResult extends Mock
+    implements HttpsCallableResult<void> {}
+
 void main() {
   late _MockFirebaseAuthProvider mockProvider;
   late _MockFirebaseAuth mockAuth;
+  late _MockFunctionsProvider mockFunctionsProvider;
+  late _MockFirebaseFunctions mockFunctions;
+  late _MockHttpsCallable mockCallable;
   late AuthRemoteDataSource dataSource;
 
   setUp(() {
     mockProvider = _MockFirebaseAuthProvider();
     mockAuth = _MockFirebaseAuth();
+    mockFunctionsProvider = _MockFunctionsProvider();
+    mockFunctions = _MockFirebaseFunctions();
+    mockCallable = _MockHttpsCallable();
     when(() => mockProvider.instance).thenReturn(mockAuth);
-    dataSource = AuthRemoteDataSource(mockProvider);
+    when(() => mockFunctionsProvider.instance).thenReturn(mockFunctions);
+    when(() => mockFunctions.httpsCallable(any())).thenReturn(mockCallable);
+    dataSource = AuthRemoteDataSource(mockProvider, mockFunctionsProvider);
   });
 
   group('AuthRemoteDataSource', () {
@@ -44,5 +65,90 @@ void main() {
           ..close();
       });
     });
+
+    group('createAccount', () {
+      Future<void> act() => dataSource.createAccount(
+        name: 'Ahmed',
+        email: 'a@b.co',
+        phone: '01012345678',
+        password: 'secret123',
+      );
+
+      test('should call the createAccount callable with the exact payload '
+          'when called', () async {
+        // Arrange
+        when(() => mockCallable.call<void>(any<dynamic>()))
+            .thenAnswer((_) async => _MockHttpsCallableResult());
+
+        // Act
+        await act();
+
+        // Assert
+        verify(() => mockFunctions.httpsCallable('createAccount')).called(1);
+        verify(
+          () => mockCallable.call<void>(<String, String>{
+            'name': 'Ahmed',
+            'email': 'a@b.co',
+            'phone': '01012345678',
+            'password': 'secret123',
+          }),
+        ).called(1);
+      });
+
+      test('should rethrow the exception when the callable fails', () async {
+        // Arrange
+        final error = FirebaseFunctionsException(
+          code: 'already-exists',
+          message: 'Email already in use.',
+        );
+        when(() => mockCallable.call<void>(any<dynamic>())).thenThrow(error);
+
+        // Act + Assert
+        await expectLater(act(), throwsA(same(error)));
+      });
+    });
+
+    group('signIn', () {
+      test(
+        'should forward email and password to Firebase Auth when called',
+        () async {
+          // Arrange
+          when(
+            () => mockAuth.signInWithEmailAndPassword(
+              email: any(named: 'email'),
+              password: any(named: 'password'),
+            ),
+          ).thenAnswer((_) async => _MockUserCredential());
+
+          // Act
+          await dataSource.signIn(email: 'a@b.co', password: 'secret123');
+
+          // Assert
+          verify(
+            () => mockAuth.signInWithEmailAndPassword(
+              email: 'a@b.co',
+              password: 'secret123',
+            ),
+          ).called(1);
+        },
+      );
+
+      test('should rethrow the exception when sign-in fails', () async {
+        // Arrange
+        final error = FirebaseAuthException(code: 'network-request-failed');
+        when(
+          () => mockAuth.signInWithEmailAndPassword(
+            email: any(named: 'email'),
+            password: any(named: 'password'),
+          ),
+        ).thenThrow(error);
+
+        // Act + Assert
+        await expectLater(
+          dataSource.signIn(email: 'a@b.co', password: 'secret123'),
+          throwsA(same(error)),
+        );
+      });
+    });
   });
 }
````
