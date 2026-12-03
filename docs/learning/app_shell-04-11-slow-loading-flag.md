# app_shell-04-11 — Slow loading flag (F6)

## Problem
- Design `M2-01-Splash-Slow`: when loading takes long, the splash shows a "slow" line. The Bloc had no way to tell the page that loading is slow (UI comes in 04-12)

## Assumptions
- "Slow" = still loading after 3 s (plan value), kept as one `static const` so tests and UI use the same number
- Slow flag only matters while `SplashLoading`; once the splash navigates or shows a problem it is ignored
- `fake_async` is not exported by `flutter_test` (plan assumed it was) → added as `dev_dependency` `^1.3.3` (already in the lock as a transitive dep of `flutter_test`, so no new code is downloaded)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `isSlow` field on `SplashLoading` | New state `SplashSlow` | It is the same screen (loading) with one extra line; a field keeps one `case` in the page | Must add `props` so `isSlow: true` ≠ `false` |
| `Timer` started in `_runFlow`, cancelled in `finally` | `Future.delayed` / `stream.timeout` | A `Timer` can be cancelled; `finally` covers success, problem and exceptions | Timer callback runs outside the handler → needs guards |
| Guard `!emit.isDone && state is SplashLoading` | Only cancel the timer | If the Bloc closes while still awaiting config, `finally` has not run yet → `emit.isDone` stops a late emit | Two checks in one callback |
| `slowAfter` as `static const` on the Bloc | Constructor param | Tests read the same value; no DI change | Not configurable per instance (not needed) |
| `fake_async` in tests | Real waits (`await Future.delayed(3s)`) | Deterministic and instant | Tests use `fakeAsync` + manual stream instead of `blocTest` |

## Thinking steps
1. Where does "loading" live? Only inside `_runFlow` (start + retry both use it) → one timer there covers both
2. Wrap the old body as `_loadAndRoute` and put `try/finally` around it → no change to the routing logic
3. Callback may fire after close or after navigate → guard with `emit.isDone` and the current state
4. `RetrySplash` emits `SplashLoading()` (not slow) then reruns `_runFlow` → a fresh 3 s timer per try
5. Tests need control over time and over when config ends → `fakeAsync` + a `StreamController` for the `AppConfigBloc` stream

## Files
- `lib/features/app_config/presentation/bloc/splash_bloc.dart` — `slowAfter`, timer in `_runFlow`, old body moved to `_loadAndRoute`
- `lib/features/app_config/presentation/bloc/splash_state.dart` — `SplashLoading.isSlow` + `props`
- `test/features/app_config/presentation/bloc/splash_bloc_test.dart` — `slow loading` group (2 tests + `runWithFakeTime` helper)
- `pubspec.yaml` / `pubspec.lock` — `fake_async` as direct dev dependency

## Principles & patterns
- **Resource cleanup with `try/finally`** — timer cancelled on every exit path — overkill when nothing needs cleanup
- **Guard async callbacks** — check `emit.isDone` before emitting from a timer — not needed for code that runs inside the awaited handler body
- **Fake time in tests** — `fakeAsync` + `elapse` — overkill when no timer or delay is involved

## Tests
- `should emit slow loading when config is still loading after 3 s` — config never ends, after `slowAfter` the only state is `SplashLoading(isSlow: true)`
- `should not emit slow loading when config loads before 3 s` — config loads at 1 s → only `SplashNavigate(home)`, nothing after 3 s more
- Not tested: timer after `close()` (guarded by `emit.isDone`, no visible state to assert) · slow during retry (same `_runFlow` path) · page showing the slow line (04-12)

## Quiz
1. Why is the timer cancelled in `finally` and not right after `await _loadAndRoute(emit)`?
2. The Bloc is closed while config is still loading — what stops the timer from emitting, and why doesn't `finally` help here?
3. Why does `SplashLoading` now need `props`? What would the first test show without it?
4. Why a field `isSlow` instead of a new `SplashSlow` state?
5. Why can't these tests use real time (`await Future.delayed(...)`)?

## Diff

````diff
diff --git a/lib/features/app_config/presentation/bloc/splash_bloc.dart b/lib/features/app_config/presentation/bloc/splash_bloc.dart
index 920116b..a2b6437 100644
--- a/lib/features/app_config/presentation/bloc/splash_bloc.dart
+++ b/lib/features/app_config/presentation/bloc/splash_bloc.dart
@@ -1,3 +1,5 @@
+import 'dart:async';
+
 import 'package:bloc_concurrency/bloc_concurrency.dart';
 import 'package:equatable/equatable.dart';
 import 'package:flutter_bloc/flutter_bloc.dart';
@@ -25,6 +27,9 @@ class SplashBloc extends Bloc<SplashEvent, SplashState> {
     );
   }
 
+  /// Loading longer than this shows the slow hint on the splash.
+  static const slowAfter = Duration(seconds: 3);
+
   final AppConfigBloc _appConfigBloc;
   final CheckFirstLaunch _checkFirstLaunch;
   final PackageInfo _packageInfo;
@@ -62,6 +67,19 @@ class SplashBloc extends Bloc<SplashEvent, SplashState> {
   }
 
   Future<void> _runFlow(Emitter<SplashState> emit) async {
+    final slowTimer = Timer(slowAfter, () {
+      if (!emit.isDone && state is SplashLoading) {
+        emit(const SplashLoading(isSlow: true));
+      }
+    });
+    try {
+      await _loadAndRoute(emit);
+    } finally {
+      slowTimer.cancel();
+    }
+  }
+
+  Future<void> _loadAndRoute(Emitter<SplashState> emit) async {
     // Always load: a retry (e.g. from maintenance) must see the latest config.
     _appConfigBloc.add(const LoadAppConfig());
     AppConfigState? result;
diff --git a/lib/features/app_config/presentation/bloc/splash_state.dart b/lib/features/app_config/presentation/bloc/splash_state.dart
index c242093..358de4c 100644
--- a/lib/features/app_config/presentation/bloc/splash_state.dart
+++ b/lib/features/app_config/presentation/bloc/splash_state.dart
@@ -13,7 +13,13 @@ sealed class SplashState extends Equatable {
 }
 
 final class SplashLoading extends SplashState {
-  const SplashLoading();
+  const SplashLoading({this.isSlow = false});
+
+  /// True when loading takes longer than [SplashBloc.slowAfter].
+  final bool isSlow;
+
+  @override
+  List<Object?> get props => [isSlow];
 }
 
 final class SplashProblem extends SplashState {
diff --git a/pubspec.yaml b/pubspec.yaml
index fd3db54..61a8823 100644
--- a/pubspec.yaml
+++ b/pubspec.yaml
@@ -67,6 +67,7 @@ dev_dependencies:
   mocktail: ^1.0.5
   shared_preferences_platform_interface: ^2.4.2
   file: ^7.0.1
+  fake_async: ^1.3.3
 
 # For information on the generic Dart part of this file, see the
 # following page: https://dart.dev/tools/pub/pubspec
diff --git a/test/features/app_config/presentation/bloc/splash_bloc_test.dart b/test/features/app_config/presentation/bloc/splash_bloc_test.dart
index b356255..d6da88e 100644
--- a/test/features/app_config/presentation/bloc/splash_bloc_test.dart
+++ b/test/features/app_config/presentation/bloc/splash_bloc_test.dart
@@ -1,4 +1,7 @@
+import 'dart:async';
+
 import 'package:bloc_test/bloc_test.dart';
+import 'package:fake_async/fake_async.dart';
 import 'package:flutter_test/flutter_test.dart';
 import 'package:hika_app/core/error/failure.dart';
 import 'package:hika_app/core/result/api_result.dart';
@@ -193,6 +196,58 @@ void main() {
       );
     });
 
+    group('slow loading', () {
+      // Runs the splash inside fake time; the caller decides when config ends.
+      void runWithFakeTime(
+        void Function(
+          FakeAsync async,
+          StreamController<AppConfigState> configStates,
+          List<SplashState> states,
+        )
+        body,
+      ) {
+        fakeAsync((async) {
+          final configStates = StreamController<AppConfigState>();
+          whenListen(
+            mockAppConfigBloc,
+            configStates.stream,
+            initialState: const AppConfigInitial(),
+          );
+          final bloc = buildBloc('3.0.0');
+          final states = <SplashState>[];
+          bloc.stream.listen(states.add);
+
+          bloc.add(const StartSplash());
+          body(async, configStates, states);
+
+          bloc.close();
+          configStates.close();
+          async.flushMicrotasks();
+        });
+      }
+
+      test(
+        'should emit slow loading when config is still loading after 3 s',
+        () {
+          runWithFakeTime((async, configStates, states) {
+            async.elapse(SplashBloc.slowAfter);
+
+            expect(states, [const SplashLoading(isSlow: true)]);
+          });
+        },
+      );
+
+      test('should not emit slow loading when config loads before 3 s', () {
+        runWithFakeTime((async, configStates, states) {
+          async.elapse(const Duration(seconds: 1));
+          configStates.add(AppConfigLoaded(makeConfig()));
+          async.elapse(SplashBloc.slowAfter);
+
+          expect(states, [const SplashNavigate(SplashRoute.home)]);
+        });
+      });
+    });
+
     group('RetrySplash', () {
       blocTest<SplashBloc, SplashState>(
         'should reload config and navigate when retry succeeds',
````
