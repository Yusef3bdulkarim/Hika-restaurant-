# auth-01-04 — Auth data source + repository + DI

## Problem
- Domain (03) has `Stream<AppUser?> watchSession()` but nothing implements it
- Map Firebase `authStateChanges()` (`User?`) to `AppUser?` and register the chain in `get_it`

## Assumptions
- Stream errors are passed through as is; `AuthBloc` (05) turns them into `AuthGuest` (plan S4)
- `uid` is the only field read from `User` (plan S5)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Data source returns raw `Stream<User?>`, repository maps to `AppUser` | Map inside the data source (like `ConnectivityDataSource`) | Data source = thin SDK wrapper; repository = the boundary that turns SDK types into domain types | One more hop for a one-line map |
| No `try/catch` / `ApiResult` on the stream | Wrap each event in `ApiResult<AppUser?>` | Contract from 03 is a plain stream; the only error policy (fall back to guest) lives in one place (05) | Error handling is not visible in the data layer; covered in 05 tests |
| Lazy singletons for data source, repo, use case | `registerFactory` | Stateless, same as `app_config` / `connectivity` | None real |
| Mock `User` with mocktail | `firebase_auth_mocks` package | No new dependency; only `uid` is read | Must stub `uid` per user |

## Thinking steps
1. Read the domain contract (03) and `FirebaseAuthProvider` (02)
2. Copy the shape of `connectivity` (stream data source + repo) and `app_config` (provider-based data source)
3. Put the `User` → `AppUser` map in the repository so domain never sees `firebase_auth`
4. Wire DI after `WelcomeBloc`, before `SplashBloc` (05 / 06 will use `WatchSession`)
5. Test the map on a `StreamController` so the order of events is controlled

## Files
- `lib/features/auth/data/data_sources/auth_remote_data_source.dart` — forwards `authStateChanges()` from the provider
- `lib/features/auth/data/repositories/auth_repository_impl.dart` — `User?` → `AppUser?`
- `lib/core/di/injection.dart` — registers data source, `AuthRepository`, `WatchSession`
- `test/features/auth/data/data_sources/auth_remote_data_source_test.dart` — forwarding test
- `test/features/auth/data/repositories/auth_repository_impl_test.dart` — 3 mapping tests

## Principles & patterns
- **Repository as anti-corruption layer** — SDK `User` stops at the repository — overkill if domain used SDK types already (it must not here)
- **Dependency inversion** — DI binds `AuthRepository` (interface) to `AuthRepositoryImpl` — overkill for a one-off script
- **Thin wrapper over SDK singleton** — `FirebaseAuthProvider` is injected, so tests mock it instead of `FirebaseAuth.instance`

## Tests
- `should forward the Firebase auth state stream when called` — data source passes user, null and done unchanged
- `should emit AppUser with the uid when Firebase has a user` — the map reads `uid`
- `should emit null when Firebase has no user` — guest stays `null`, no crash on null
- `should follow sign-in then sign-out in order` — map works per event, order kept (mutation: hardcoded uid → fails)
- Not tested: stream errors (no logic here; 05 owns the policy) · DI registration (no DI tests in the project; app run covers it)

## Quiz
1. Why does the repository, not the data source, create `AppUser`?
2. What would break in domain purity if `WatchSession` returned `Stream<User?>`?
3. Where is a Firebase stream error handled, and why not in the repository?
4. Why does the test use a `StreamController` instead of `Stream.fromIterable`?
5. Why lazy singleton and not factory for `AuthRepository`?

## Diff

````diff
diff --git a/lib/core/di/injection.dart b/lib/core/di/injection.dart
index 0be896a..6f8c966 100644
--- a/lib/core/di/injection.dart
+++ b/lib/core/di/injection.dart
@@ -16,6 +16,10 @@ import '../../features/app_config/domain/usecases/mark_first_launch_done.dart';
 import '../../features/app_config/presentation/bloc/app_config_bloc.dart';
 import '../../features/app_config/presentation/bloc/splash_bloc.dart';
 import '../../features/app_config/presentation/bloc/welcome_bloc.dart';
+import '../../features/auth/data/data_sources/auth_remote_data_source.dart';
+import '../../features/auth/data/repositories/auth_repository_impl.dart';
+import '../../features/auth/domain/repositories/auth_repository.dart';
+import '../../features/auth/domain/usecases/watch_session.dart';
 import '../../features/connectivity/data/data_sources/connectivity_data_source.dart';
 import '../../features/connectivity/data/repositories/connectivity_repository_impl.dart';
 import '../../features/connectivity/domain/repositories/connectivity_repository.dart';
@@ -68,6 +72,11 @@ void configureDependencies() {
     ..registerLazySingleton<ConnectivityBloc>(
       () => ConnectivityBloc(sl()),
     )
+    ..registerLazySingleton<AuthRemoteDataSource>(
+      () => AuthRemoteDataSource(sl()),
+    )
+    ..registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(sl()))
+    ..registerLazySingleton<WatchSession>(() => WatchSession(sl()))
     ..registerFactory<SplashBloc>(
       () => SplashBloc(sl<AppConfigBloc>(), sl<CheckFirstLaunch>(), sl()),
     )
diff --git a/lib/features/auth/data/data_sources/auth_remote_data_source.dart b/lib/features/auth/data/data_sources/auth_remote_data_source.dart
new file mode 100644
index 0000000..142a541
--- /dev/null
+++ b/lib/features/auth/data/data_sources/auth_remote_data_source.dart
@@ -0,0 +1,13 @@
+import 'package:firebase_auth/firebase_auth.dart';
+
+import '../../../../core/firebase/firebase_auth_provider.dart';
+
+class AuthRemoteDataSource {
+  AuthRemoteDataSource(this._authProvider);
+
+  final FirebaseAuthProvider _authProvider;
+
+  /// Emits the restored user (or `null`) right after subscribe, then on every
+  /// sign-in and sign-out.
+  Stream<User?> authStateChanges() => _authProvider.instance.authStateChanges();
+}
diff --git a/lib/features/auth/data/repositories/auth_repository_impl.dart b/lib/features/auth/data/repositories/auth_repository_impl.dart
new file mode 100644
index 0000000..0a80966
--- /dev/null
+++ b/lib/features/auth/data/repositories/auth_repository_impl.dart
@@ -0,0 +1,14 @@
+import '../../domain/entities/app_user.dart';
+import '../../domain/repositories/auth_repository.dart';
+import '../data_sources/auth_remote_data_source.dart';
+
+class AuthRepositoryImpl implements AuthRepository {
+  AuthRepositoryImpl(this._dataSource);
+
+  final AuthRemoteDataSource _dataSource;
+
+  @override
+  Stream<AppUser?> watchSession() => _dataSource.authStateChanges().map(
+    (user) => user == null ? null : AppUser(uid: user.uid),
+  );
+}
diff --git a/test/features/auth/data/data_sources/auth_remote_data_source_test.dart b/test/features/auth/data/data_sources/auth_remote_data_source_test.dart
new file mode 100644
index 0000000..f3414b8
--- /dev/null
+++ b/test/features/auth/data/data_sources/auth_remote_data_source_test.dart
@@ -0,0 +1,48 @@
+import 'dart:async';
+
+import 'package:firebase_auth/firebase_auth.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/firebase/firebase_auth_provider.dart';
+import 'package:hika_app/features/auth/data/data_sources/auth_remote_data_source.dart';
+import 'package:mocktail/mocktail.dart';
+
+class _MockFirebaseAuthProvider extends Mock implements FirebaseAuthProvider {}
+
+class _MockFirebaseAuth extends Mock implements FirebaseAuth {}
+
+class _MockUser extends Mock implements User {}
+
+void main() {
+  late _MockFirebaseAuthProvider mockProvider;
+  late _MockFirebaseAuth mockAuth;
+  late AuthRemoteDataSource dataSource;
+
+  setUp(() {
+    mockProvider = _MockFirebaseAuthProvider();
+    mockAuth = _MockFirebaseAuth();
+    when(() => mockProvider.instance).thenReturn(mockAuth);
+    dataSource = AuthRemoteDataSource(mockProvider);
+  });
+
+  group('AuthRemoteDataSource', () {
+    group('authStateChanges', () {
+      test('should forward the Firebase auth state stream when called', () {
+        // Arrange
+        final user = _MockUser();
+        final controller = StreamController<User?>();
+        when(() => mockAuth.authStateChanges())
+            .thenAnswer((_) => controller.stream);
+
+        // Act
+        final stream = dataSource.authStateChanges();
+
+        // Assert
+        expect(stream, emitsInOrder([user, null, emitsDone]));
+        controller
+          ..add(user)
+          ..add(null)
+          ..close();
+      });
+    });
+  });
+}
diff --git a/test/features/auth/data/repositories/auth_repository_impl_test.dart b/test/features/auth/data/repositories/auth_repository_impl_test.dart
new file mode 100644
index 0000000..fe0a209
--- /dev/null
+++ b/test/features/auth/data/repositories/auth_repository_impl_test.dart
@@ -0,0 +1,74 @@
+import 'dart:async';
+
+import 'package:firebase_auth/firebase_auth.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/features/auth/data/data_sources/auth_remote_data_source.dart';
+import 'package:hika_app/features/auth/data/repositories/auth_repository_impl.dart';
+import 'package:hika_app/features/auth/domain/entities/app_user.dart';
+import 'package:mocktail/mocktail.dart';
+
+class _MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}
+
+class _MockUser extends Mock implements User {}
+
+void main() {
+  late _MockAuthRemoteDataSource mockDataSource;
+  late StreamController<User?> controller;
+  late AuthRepositoryImpl repository;
+
+  setUp(() {
+    mockDataSource = _MockAuthRemoteDataSource();
+    controller = StreamController<User?>();
+    when(() => mockDataSource.authStateChanges())
+        .thenAnswer((_) => controller.stream);
+    repository = AuthRepositoryImpl(mockDataSource);
+  });
+
+  tearDown(() => controller.close());
+
+  _MockUser userWithUid(String uid) {
+    final user = _MockUser();
+    when(() => user.uid).thenReturn(uid);
+    return user;
+  }
+
+  group('AuthRepositoryImpl', () {
+    group('watchSession', () {
+      test('should emit AppUser with the uid when Firebase has a user', () {
+        // Arrange
+        final user = userWithUid('uid-1');
+
+        // Act
+        final stream = repository.watchSession();
+
+        // Assert
+        expect(stream, emits(const AppUser(uid: 'uid-1')));
+        controller.add(user);
+      });
+
+      test('should emit null when Firebase has no user', () {
+        // Act
+        final stream = repository.watchSession();
+
+        // Assert
+        expect(stream, emits(isNull));
+        controller.add(null);
+      });
+
+      test('should follow sign-in then sign-out in order', () {
+        // Arrange
+        final user = userWithUid('uid-1');
+
+        // Act
+        final stream = repository.watchSession();
+
+        // Assert
+        expect(stream, emitsInOrder([null, const AppUser(uid: 'uid-1'), null]));
+        controller
+          ..add(null)
+          ..add(user)
+          ..add(null);
+      });
+    });
+  });
+}
````
