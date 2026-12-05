# auth-01-07 — Fix round after `@code-reviewer`

## Problem
- `@code-reviewer` (opus) on `auth_session` gave PASS WITH NITS with 3 should-fix items and 5 nits
- Fix findings 1-4 and 8; findings 5, 6 and 7 go to known issues

## Assumptions
- The emulator is never wanted in a release build. Profile and debug builds can still use it
- The `FirestoreProvider` emulator switch has the same problem, but it is outside this branch, so it goes to known issues

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `onError` calls `addError` and then returns `AuthGuest` | Add a new `AuthError` state | The guest fallback is the planned behavior (S4). `addError` sends the error to `BlocObserver` so it is not lost | Nothing in the UI shows the error, only the observer sees it |
| `!kReleaseMode && USE_EMULATOR` | Use the define alone · read the flavor at runtime | One wrong build flag can no longer send prod traffic to an endpoint without TLS | Importing `foundation` in `core/` is fine because `core/` is not `domain/` |
| `unawaited(useAuthEmulator(...))` | Make the constructor async with an init method | A constructor cannot `await`, and `unawaited` states that the wait is skipped on purpose | Any error from the call still goes to the zone |
| Restart test with 2 controllers | Check which transformer was passed | It tests what the code does, not how it is written. `sequential` and `droppable` both fail it | The test needs `await Future.delayed(Duration.zero)` between steps |
| Use `Stream.empty()` for "never known" | Close the bloc in `act` | It reaches the `null` branch of `_knownSession` directly and is simpler | It does not cover the case where the bloc closes while it is waiting |

## Thinking steps
1. Sort the findings: what fits this branch, and what belongs to a later task or needs a Mac
2. For each should-fix, ask which bug no test catches today, then write the test that catches it
3. Change the code as little as possible (F1, F4, F8)
4. Run mutations to prove each new test fails when the code is wrong

## Files
- `lib/features/auth/presentation/bloc/auth_bloc.dart` — the error is reported, then guest is emitted
- `lib/core/firebase/firebase_auth_provider.dart` — the emulator runs in non-release builds only, through `unawaited`
- `pubspec.yaml` — `firebase_auth` moved next to `firebase_core`
- `test/features/auth/presentation/bloc/auth_bloc_test.dart` — 3 tests (error report, keep going after an error, restart)
- `test/features/app_config/presentation/bloc/splash_bloc_test.dart` — 3 tests (wait then guest, wait on dismiss, never known)

## Principles & patterns
- **A safe default is not the same as silencing the error** — the fallback state stays and the error is reported. Overkill when the error is expected and has no meaning
- **Protect a transformer with a test** — `restartable` is behavior, so a test has to protect it. Overkill for `on<>` with no async work
- **Defense in depth for debug switches** — two conditions (define + `!kReleaseMode`). Overkill when the switch does nothing dangerous

## Tests
- `should report the error when the session stream fails` — `errors:` in `blocTest` reads the errors from `BlocObserver`. Mutation: remove `addError` → fails
- `should keep following the session after a stream error` — `emit.forEach` does not stop at an error, so a later user still arrives
- `should only follow the latest session stream when AuthStarted is added again` — the old stream is ignored. Mutation: `sequential()` → fails
- `should go welcome when auth turns guest on first launch` — waiting then guest still runs the first-launch check. Mutation: no wait → fails
- `should wait for the session when the optional update is dismissed` — the third entry point to the wait. Mutation: no wait → fails
- `should emit nothing when the session never becomes known` — the `null` branch. Mutation: `null → home` → fails
- Not tested: the emulator gate. `bool.fromEnvironment` and `kReleaseMode` are compile-time constants, so a test cannot switch them

## Quiz
1. Why `addError` and not an `AuthError` state?
2. If `restartable` were replaced with `droppable`, what would the user see after a second `AuthStarted`?
3. Why does the restart test need `await Future.delayed(Duration.zero)` between the two events?
4. Why is `USE_EMULATOR` alone not enough protection?
5. What is the difference between `Stream.empty()` and closing the bloc during the wait, from `_knownSession`'s point of view?

## Diff

````diff
diff --git a/lib/core/firebase/firebase_auth_provider.dart b/lib/core/firebase/firebase_auth_provider.dart
index 8df2246..7a792bc 100644
--- a/lib/core/firebase/firebase_auth_provider.dart
+++ b/lib/core/firebase/firebase_auth_provider.dart
@@ -1,9 +1,13 @@
+import 'dart:async';
+
 import 'package:firebase_auth/firebase_auth.dart';
+import 'package:flutter/foundation.dart';
 
 class FirebaseAuthProvider {
   FirebaseAuthProvider() {
-    if (const bool.fromEnvironment('USE_EMULATOR')) {
-      instance.useAuthEmulator('localhost', 9099);
+    // Never in a release build: the emulator has no TLS.
+    if (!kReleaseMode && const bool.fromEnvironment('USE_EMULATOR')) {
+      unawaited(instance.useAuthEmulator('localhost', 9099));
     }
   }
 
diff --git a/lib/features/auth/presentation/bloc/auth_bloc.dart b/lib/features/auth/presentation/bloc/auth_bloc.dart
index 106f351..708b592 100644
--- a/lib/features/auth/presentation/bloc/auth_bloc.dart
+++ b/lib/features/auth/presentation/bloc/auth_bloc.dart
@@ -26,7 +26,11 @@ class AuthBloc extends Bloc<AuthEvent, AuthState> {
       },
       // Firebase keeps the user on disk, so the next start restores it.
       // Guest browsing is the safe fallback and never blocks the splash.
-      onError: (_, _) => const AuthGuest(),
+      // The error is still reported so it is not lost.
+      onError: (error, stackTrace) {
+        addError(error, stackTrace);
+        return const AuthGuest();
+      },
     );
   }
 }
diff --git a/pubspec.yaml b/pubspec.yaml
index 0aef354..860830b 100644
--- a/pubspec.yaml
+++ b/pubspec.yaml
@@ -42,6 +42,7 @@ dependencies:
   shared_preferences: ^2.5.6
   get_it: ^9.3.0
   firebase_core: ^5.2.0
+  firebase_auth: ^7.1.0
   cloud_firestore: ^7.2.0
   flutter_bloc: ^9.1.2
   bloc_concurrency: ^0.3.1
@@ -52,7 +53,6 @@ dependencies:
   connectivity_plus: ^7.3.2
   package_info_plus: ^10.2.2
   url_launcher: ^6.3.3
-  firebase_auth: ^7.1.0
 
 dev_dependencies:
   flutter_test:
diff --git a/test/features/app_config/presentation/bloc/splash_bloc_test.dart b/test/features/app_config/presentation/bloc/splash_bloc_test.dart
index 383407c..8a61deb 100644
--- a/test/features/app_config/presentation/bloc/splash_bloc_test.dart
+++ b/test/features/app_config/presentation/bloc/splash_bloc_test.dart
@@ -351,6 +351,49 @@ void main() {
         expect: () => [const SplashNavigate(SplashRoute.home)],
       );
 
+      blocTest<SplashBloc, SplashState>(
+        'should go welcome when auth turns guest on first launch',
+        setUp: () => whenListen(
+          mockAuthBloc,
+          Stream<AuthState>.fromIterable([
+            const AuthUnknown(),
+            const AuthGuest(),
+          ]),
+          initialState: const AuthUnknown(),
+        ),
+        build: () => buildBloc('3.0.0'),
+        act: (bloc) => bloc.add(const StartSplash()),
+        expect: () => [const SplashNavigate(SplashRoute.welcome)],
+      );
+
+      blocTest<SplashBloc, SplashState>(
+        'should wait for the session when the optional update is dismissed',
+        setUp: () {
+          whenListen(
+            mockAuthBloc,
+            Stream<AuthState>.fromIterable([const AuthUnknown(), signedIn]),
+            initialState: const AuthUnknown(),
+          );
+          when(() => mockAppConfigBloc.state)
+              .thenReturn(AppConfigLoaded(makeConfig()));
+        },
+        build: () => buildBloc('2.0.0'),
+        act: (bloc) => bloc.add(const DismissOptionalUpdate()),
+        expect: () => [const SplashNavigate(SplashRoute.home)],
+      );
+
+      blocTest<SplashBloc, SplashState>(
+        'should emit nothing when the session never becomes known',
+        setUp: () => whenListen(
+          mockAuthBloc,
+          const Stream<AuthState>.empty(),
+          initialState: const AuthUnknown(),
+        ),
+        build: () => buildBloc('3.0.0'),
+        act: (bloc) => bloc.add(const StartSplash()),
+        expect: () => <SplashState>[],
+      );
+
       blocTest<SplashBloc, SplashState>(
         'should go home when config fails and the user is signed in',
         setUp: () {
diff --git a/test/features/auth/presentation/bloc/auth_bloc_test.dart b/test/features/auth/presentation/bloc/auth_bloc_test.dart
index 7e4a3bb..566a195 100644
--- a/test/features/auth/presentation/bloc/auth_bloc_test.dart
+++ b/test/features/auth/presentation/bloc/auth_bloc_test.dart
@@ -78,5 +78,57 @@ void main() {
       },
       expect: () => [const AuthGuest()],
     );
+
+    final authError = Exception('auth error');
+
+    blocTest<AuthBloc, AuthState>(
+      'should report the error when the session stream fails',
+      build: () => AuthBloc(mockWatchSession),
+      act: (bloc) {
+        bloc.add(const AuthStarted());
+        sessionController.addError(authError);
+      },
+      errors: () => [authError],
+    );
+
+    blocTest<AuthBloc, AuthState>(
+      'should keep following the session after a stream error',
+      build: () => AuthBloc(mockWatchSession),
+      act: (bloc) {
+        bloc.add(const AuthStarted());
+        sessionController
+          ..addError(authError)
+          ..add(user);
+      },
+      expect: () => [const AuthGuest(), const AuthSignedIn(user)],
+    );
+
+    group('restart', () {
+      late StreamController<AppUser?> latestController;
+
+      setUp(() {
+        latestController = StreamController<AppUser?>();
+        final streams = [sessionController.stream, latestController.stream];
+        when(() => mockWatchSession()).thenAnswer((_) => streams.removeAt(0));
+      });
+
+      tearDown(() {
+        latestController.close();
+      });
+
+      blocTest<AuthBloc, AuthState>(
+        'should only follow the latest session stream when AuthStarted is added again',
+        build: () => AuthBloc(mockWatchSession),
+        act: (bloc) async {
+          bloc.add(const AuthStarted());
+          await Future<void>.delayed(Duration.zero);
+          bloc.add(const AuthStarted());
+          await Future<void>.delayed(Duration.zero);
+          sessionController.add(const AppUser(uid: 'old'));
+          latestController.add(user);
+        },
+        expect: () => [const AuthSignedIn(user)],
+      );
+    });
   });
 }
````
