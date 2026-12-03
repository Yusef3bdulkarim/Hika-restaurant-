# app_shell-04-10 — Splash problem states + retry (F1, F6 logic)

## Problem
- F1: when config load fails, splash went home and skipped the first-launch check → first launch offline never showed welcome or any error
- F6: design `M2-01-Splash-Offline` / `-Error` need a Bloc state + a retry event (UI comes in 04-12)

## Assumptions
- Config failure + **not** first launch → home (design: «الأولوية للكاش»: the user already used the app)
- Config failure + first launch → `NetworkFailure` = offline, any other `Failure` = error
- First-launch check itself failing → treated as not first launch (existing behavior, kept)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| One `SplashProblem(SplashProblemKind)` state | Two states `SplashOffline` / `SplashError` | Same layout + same retry, only copy/illustration differ | Page must switch on `kind` |
| Map `Failure` → kind inside the Bloc | Pass the `Failure` to the page | Page stays dumb; only 2 kinds matter to the UI | New failure types fall into `error` silently by design (`_` branch) |
| Read the result from the stream (`onData: (s) => result = s`) | Re-read `_appConfigBloc.state` after waiting (old code) | The value we waited for is the one we act on; no race with a newer state | One nullable local |
| `RetrySplash` emits `SplashLoading` then reruns the flow | Page re-adds `StartSplash` | Page sees a loading state between problem and result; `StartSplash` stays "first entry" | Two handlers share `_runFlow` |
| `droppable()` on `RetrySplash` | `restartable` / none | Double tap on retry must not start two loads | A tap during loading is ignored (wanted) |

## Thinking steps
1. Check `AppConfigError` — it already carries `Failure` → no change in `app_config_state.dart`
2. Write the F1 bug test + state/event types only → see it fail (`home` instead of `offline`)
3. Split `_onStartSplash` into `_runFlow` (load + branch) and `_routeForConfig` (gates, unchanged logic)
4. `switch` on the sealed `AppConfigState`: Loaded → gates, Error → first launch? problem : home, Initial/Loading/null → stream closed, emit nothing
5. Mutation check: offline→error, problem→home, drop the retry `SplashLoading` → each fails a test

## Files
- `lib/features/app_config/presentation/bloc/splash_bloc.dart` — `_runFlow`, `_routeForConfig`, `_problemFor`, `RetrySplash` handler
- `lib/features/app_config/presentation/bloc/splash_state.dart` — `SplashProblemKind` enum + `SplashProblem` state
- `lib/features/app_config/presentation/bloc/splash_event.dart` — `RetrySplash` event
- `test/features/app_config/presentation/bloc/splash_bloc_test.dart` — 4 new tests (+ `dart format` reflow of old lines)

## Principles & patterns
- **Exhaustive `switch` on sealed state** — `AppConfigState` branches; compiler forces every case — overkill for a single `is` check with no other cases
- **Extract method for reuse** — `_runFlow` shared by start + retry — overkill if only one caller
- **Bug test first** — F1 test failed before the fix — always for bug fixes

## Tests
- `should emit offline problem when config fails with NetworkFailure on first launch` — the F1 bug (failed before the fix)
- `should emit error problem when config fails with another failure on first launch` — non-network failures map to `error`
- `should navigate to home when config fails and not first launch` — cache-first rule kept
- `should reload config and navigate when retry succeeds` — retry emits loading, reloads config, then routes
- Not tested: retry that fails again (same path as the start tests) · splash page reacting to `SplashProblem` (04-12)

## Quiz
1. Why read the config result from the stream instead of `_appConfigBloc.state` after waiting?
2. Why does a config failure go home when it is not the first launch?
3. What happens if a new `Failure` type (e.g. `PermissionFailure`) is returned? Is that OK?
4. Why `droppable()` on `RetrySplash` and not `restartable()`?
5. Why does the page currently not break even though a new state was added?

## Diff

````diff
diff --git a/lib/features/app_config/presentation/bloc/splash_bloc.dart b/lib/features/app_config/presentation/bloc/splash_bloc.dart
index fe45c61..920116b 100644
--- a/lib/features/app_config/presentation/bloc/splash_bloc.dart
+++ b/lib/features/app_config/presentation/bloc/splash_bloc.dart
@@ -3,8 +3,10 @@ import 'package:equatable/equatable.dart';
 import 'package:flutter_bloc/flutter_bloc.dart';
 import 'package:package_info_plus/package_info_plus.dart';
 
+import '../../../../core/error/failure.dart';
 import '../../../../core/result/api_result.dart';
 import '../../../../core/usecase/usecase.dart';
+import '../../domain/entities/app_config.dart';
 import '../../domain/usecases/check_first_launch.dart';
 import '../../domain/utils/version_compare.dart';
 import 'app_config_bloc.dart';
@@ -13,13 +15,14 @@ part 'splash_event.dart';
 part 'splash_state.dart';
 
 class SplashBloc extends Bloc<SplashEvent, SplashState> {
-  SplashBloc(
-    this._appConfigBloc,
-    this._checkFirstLaunch,
-    this._packageInfo,
-  ) : super(const SplashLoading()) {
+  SplashBloc(this._appConfigBloc, this._checkFirstLaunch, this._packageInfo)
+    : super(const SplashLoading()) {
     on<StartSplash>(_onStartSplash, transformer: droppable());
-    on<DismissOptionalUpdate>(_onDismissOptionalUpdate, transformer: droppable());
+    on<RetrySplash>(_onRetrySplash, transformer: droppable());
+    on<DismissOptionalUpdate>(
+      _onDismissOptionalUpdate,
+      transformer: droppable(),
+    );
   }
 
   final AppConfigBloc _appConfigBloc;
@@ -40,31 +43,55 @@ class SplashBloc extends Bloc<SplashEvent, SplashState> {
       emit(const SplashNavigate(SplashRoute.maintenance));
       return;
     }
-    emit(SplashNavigate(await _isFirstLaunch()
-        ? SplashRoute.welcome
-        : SplashRoute.home));
+    emit(
+      SplashNavigate(
+        await _isFirstLaunch() ? SplashRoute.welcome : SplashRoute.home,
+      ),
+    );
   }
 
-  Future<void> _onStartSplash(
-    StartSplash event,
+  Future<void> _onStartSplash(StartSplash event, Emitter<SplashState> emit) =>
+      _runFlow(emit);
+
+  Future<void> _onRetrySplash(
+    RetrySplash event,
     Emitter<SplashState> emit,
   ) async {
+    emit(const SplashLoading());
+    await _runFlow(emit);
+  }
+
+  Future<void> _runFlow(Emitter<SplashState> emit) async {
     // Always load: a retry (e.g. from maintenance) must see the latest config.
     _appConfigBloc.add(const LoadAppConfig());
+    AppConfigState? result;
     await emit.onEach<AppConfigState>(
       _appConfigBloc.stream
           .where((s) => s is AppConfigLoaded || s is AppConfigError)
           .take(1),
-      onData: (_) {},
+      onData: (s) => result = s,
     );
 
-    final configState = _appConfigBloc.state;
-    if (configState is! AppConfigLoaded) {
-      emit(const SplashNavigate(SplashRoute.home));
-      return;
+    switch (result) {
+      case AppConfigLoaded(:final config):
+        await _routeForConfig(config, emit);
+      case AppConfigError(:final failure):
+        // Not first launch = cached data exists, so home wins over the error.
+        emit(
+          await _isFirstLaunch()
+              ? SplashProblem(_problemFor(failure))
+              : const SplashNavigate(SplashRoute.home),
+        );
+      case AppConfigInitial() || AppConfigLoading() || null:
+        // The stream closed before a result (bloc closed): nothing to emit.
+        return;
     }
+  }
 
-    final config = configState.config;
+  Future<void> _routeForConfig(
+    AppConfig config,
+    Emitter<SplashState> emit,
+  ) async {
     final appVersion = _packageInfo.version;
 
     if (compareVersions(appVersion, config.minSupportedVersion) < 0) {
@@ -80,11 +107,18 @@ class SplashBloc extends Bloc<SplashEvent, SplashState> {
       return;
     }
 
-    emit(SplashNavigate(await _isFirstLaunch()
-        ? SplashRoute.welcome
-        : SplashRoute.home));
+    emit(
+      SplashNavigate(
+        await _isFirstLaunch() ? SplashRoute.welcome : SplashRoute.home,
+      ),
+    );
   }
 
+  SplashProblemKind _problemFor(Failure failure) => switch (failure) {
+    NetworkFailure() => SplashProblemKind.offline,
+    _ => SplashProblemKind.error,
+  };
+
   Future<bool> _isFirstLaunch() async {
     final result = await _checkFirstLaunch(const NoParams());
     return switch (result) {
diff --git a/lib/features/app_config/presentation/bloc/splash_event.dart b/lib/features/app_config/presentation/bloc/splash_event.dart
index 9d0eb40..19c5843 100644
--- a/lib/features/app_config/presentation/bloc/splash_event.dart
+++ b/lib/features/app_config/presentation/bloc/splash_event.dart
@@ -11,6 +11,10 @@ final class StartSplash extends SplashEvent {
   const StartSplash();
 }
 
+final class RetrySplash extends SplashEvent {
+  const RetrySplash();
+}
+
 final class DismissOptionalUpdate extends SplashEvent {
   const DismissOptionalUpdate();
 }
diff --git a/lib/features/app_config/presentation/bloc/splash_state.dart b/lib/features/app_config/presentation/bloc/splash_state.dart
index 70cb774..c242093 100644
--- a/lib/features/app_config/presentation/bloc/splash_state.dart
+++ b/lib/features/app_config/presentation/bloc/splash_state.dart
@@ -2,6 +2,9 @@ part of 'splash_bloc.dart';
 
 enum SplashRoute { forceUpdate, optionalUpdate, maintenance, welcome, home }
 
+/// Why the splash cannot continue on first launch (no cached data yet).
+enum SplashProblemKind { offline, error }
+
 sealed class SplashState extends Equatable {
   const SplashState();
 
@@ -13,6 +16,15 @@ final class SplashLoading extends SplashState {
   const SplashLoading();
 }
 
+final class SplashProblem extends SplashState {
+  const SplashProblem(this.kind);
+
+  final SplashProblemKind kind;
+
+  @override
+  List<Object?> get props => [kind];
+}
+
 final class SplashNavigate extends SplashState {
   const SplashNavigate(this.route);
 
diff --git a/test/features/app_config/presentation/bloc/splash_bloc_test.dart b/test/features/app_config/presentation/bloc/splash_bloc_test.dart
index 9d588b0..b356255 100644
--- a/test/features/app_config/presentation/bloc/splash_bloc_test.dart
+++ b/test/features/app_config/presentation/bloc/splash_bloc_test.dart
@@ -23,34 +23,33 @@ void main() {
     String min = '1.0.0',
     String latest = '3.0.0',
     bool maintenance = false,
-  }) =>
-      AppConfig(
-        minSupportedVersion: min,
-        latestVersion: latest,
-        isUnderMaintenance: maintenance,
-      );
+  }) => AppConfig(
+    minSupportedVersion: min,
+    latestVersion: latest,
+    isUnderMaintenance: maintenance,
+  );
 
   PackageInfo makePackageInfo(String version) => PackageInfo(
-        appName: 'hika',
-        packageName: 'com.hika.app.dev',
-        version: version,
-        buildNumber: '1',
-      );
+    appName: 'hika',
+    packageName: 'com.hika.app.dev',
+    version: version,
+    buildNumber: '1',
+  );
 
   SplashBloc buildBloc(String version) => SplashBloc(
-        mockAppConfigBloc,
-        mockCheckFirstLaunch,
-        makePackageInfo(version),
-      );
+    mockAppConfigBloc,
+    mockCheckFirstLaunch,
+    makePackageInfo(version),
+  );
 
   void givenConfigLoads(AppConfig config) => whenListen(
-        mockAppConfigBloc,
-        Stream<AppConfigState>.fromIterable([
-          const AppConfigLoading(),
-          AppConfigLoaded(config),
-        ]),
-        initialState: const AppConfigInitial(),
-      );
+    mockAppConfigBloc,
+    Stream<AppConfigState>.fromIterable([
+      const AppConfigLoading(),
+      AppConfigLoaded(config),
+    ]),
+    initialState: const AppConfigInitial(),
+  );
 
   setUpAll(() {
     registerFallbackValue(const NoParams());
@@ -59,9 +58,8 @@ void main() {
   setUp(() {
     mockAppConfigBloc = MockAppConfigBloc();
     mockCheckFirstLaunch = MockCheckFirstLaunch();
-    when(() => mockAppConfigBloc.state).thenReturn(
-      AppConfigLoaded(makeConfig()),
-    );
+    when(() => mockAppConfigBloc.state)
+        .thenReturn(AppConfigLoaded(makeConfig()));
     when(() => mockCheckFirstLaunch(any()))
         .thenAnswer((_) async => const ApiSuccess(false));
   });
@@ -98,8 +96,9 @@ void main() {
 
       blocTest<SplashBloc, SplashState>(
         'should navigate to welcome when first launch',
-        setUp: () => when(() => mockCheckFirstLaunch(any()))
-            .thenAnswer((_) async => const ApiSuccess(true)),
+        setUp: () =>
+            when(() => mockCheckFirstLaunch(any()))
+                .thenAnswer((_) async => const ApiSuccess(true)),
         build: () => buildBloc('3.0.0'),
         act: (bloc) => bloc.add(const StartSplash()),
         expect: () => [const SplashNavigate(SplashRoute.welcome)],
@@ -122,8 +121,9 @@ void main() {
 
       blocTest<SplashBloc, SplashState>(
         'should navigate to home when first launch check fails',
-        setUp: () => when(() => mockCheckFirstLaunch(any()))
-            .thenAnswer((_) async => const ApiFailure(CacheFailure())),
+        setUp: () =>
+            when(() => mockCheckFirstLaunch(any()))
+                .thenAnswer((_) async => const ApiFailure(CacheFailure())),
         build: () => buildBloc('3.0.0'),
         act: (bloc) => bloc.add(const StartSplash()),
         expect: () => [const SplashNavigate(SplashRoute.home)],
@@ -143,7 +143,70 @@ void main() {
         act: (bloc) => bloc.add(const StartSplash()),
         expect: () => [const SplashNavigate(SplashRoute.home)],
         verify: (_) =>
-            verify(() => mockAppConfigBloc.add(const LoadAppConfig())).called(1),
+            verify(() => mockAppConfigBloc.add(const LoadAppConfig()))
+                .called(1),
+      );
+    });
+
+    group('StartSplash when config fails', () {
+      void givenConfigFails(Failure failure) => whenListen(
+        mockAppConfigBloc,
+        Stream<AppConfigState>.fromIterable([
+          const AppConfigLoading(),
+          AppConfigError(failure),
+        ]),
+        initialState: const AppConfigInitial(),
+      );
+
+      void givenFirstLaunch() =>
+          when(() => mockCheckFirstLaunch(any()))
+              .thenAnswer((_) async => const ApiSuccess(true));
+
+      blocTest<SplashBloc, SplashState>(
+        'should emit offline problem when config fails with NetworkFailure on first launch',
+        setUp: () {
+          givenConfigFails(const NetworkFailure());
+          givenFirstLaunch();
+        },
+        build: () => buildBloc('3.0.0'),
+        act: (bloc) => bloc.add(const StartSplash()),
+        expect: () => [const SplashProblem(SplashProblemKind.offline)],
+      );
+
+      blocTest<SplashBloc, SplashState>(
+        'should emit error problem when config fails with another failure on first launch',
+        setUp: () {
+          givenConfigFails(const ServerFailure());
+          givenFirstLaunch();
+        },
+        build: () => buildBloc('3.0.0'),
+        act: (bloc) => bloc.add(const StartSplash()),
+        expect: () => [const SplashProblem(SplashProblemKind.error)],
+      );
+
+      blocTest<SplashBloc, SplashState>(
+        'should navigate to home when config fails and not first launch',
+        setUp: () => givenConfigFails(const NetworkFailure()),
+        build: () => buildBloc('3.0.0'),
+        act: (bloc) => bloc.add(const StartSplash()),
+        expect: () => [const SplashNavigate(SplashRoute.home)],
+      );
+    });
+
+    group('RetrySplash', () {
+      blocTest<SplashBloc, SplashState>(
+        'should reload config and navigate when retry succeeds',
+        setUp: () => givenConfigLoads(makeConfig()),
+        build: () => buildBloc('3.0.0'),
+        seed: () => const SplashProblem(SplashProblemKind.offline),
+        act: (bloc) => bloc.add(const RetrySplash()),
+        expect: () => [
+          const SplashLoading(),
+          const SplashNavigate(SplashRoute.home),
+        ],
+        verify: (_) =>
+            verify(() => mockAppConfigBloc.add(const LoadAppConfig()))
+                .called(1),
       );
     });
 
@@ -157,9 +220,9 @@ void main() {
 
       blocTest<SplashBloc, SplashState>(
         'should navigate to maintenance when dismissed and config has maintenance',
-        setUp: () => when(() => mockAppConfigBloc.state).thenReturn(
-          AppConfigLoaded(makeConfig(maintenance: true)),
-        ),
+        setUp: () =>
+            when(() => mockAppConfigBloc.state)
+                .thenReturn(AppConfigLoaded(makeConfig(maintenance: true))),
         build: () => buildBloc('2.0.0'),
         act: (bloc) => bloc.add(const DismissOptionalUpdate()),
         expect: () => [const SplashNavigate(SplashRoute.maintenance)],
@@ -167,8 +230,9 @@ void main() {
 
       blocTest<SplashBloc, SplashState>(
         'should navigate to welcome when dismissed and first launch',
-        setUp: () => when(() => mockCheckFirstLaunch(any()))
-            .thenAnswer((_) async => const ApiSuccess(true)),
+        setUp: () =>
+            when(() => mockCheckFirstLaunch(any()))
+                .thenAnswer((_) async => const ApiSuccess(true)),
         build: () => buildBloc('2.0.0'),
         act: (bloc) => bloc.add(const DismissOptionalUpdate()),
         expect: () => [const SplashNavigate(SplashRoute.welcome)],
@@ -176,8 +240,9 @@ void main() {
 
       blocTest<SplashBloc, SplashState>(
         'should navigate to home when dismissed and first launch check fails',
-        setUp: () => when(() => mockCheckFirstLaunch(any()))
-            .thenAnswer((_) async => const ApiFailure(CacheFailure())),
+        setUp: () =>
+            when(() => mockCheckFirstLaunch(any()))
+                .thenAnswer((_) async => const ApiFailure(CacheFailure())),
         build: () => buildBloc('2.0.0'),
         act: (bloc) => bloc.add(const DismissOptionalUpdate()),
         expect: () => [const SplashNavigate(SplashRoute.home)],
````
