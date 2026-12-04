# app_shell-04-09 — Retry always reloads config (F9)

## Problem
- Maintenance «إعادة المحاولة» goes back to splash, but `SplashBloc` skipped `LoadAppConfig` when `AppConfigBloc` was already `AppConfigLoaded` → it read the old config and sent the user back to maintenance forever (manual test case 6)

## Assumptions
- Every `StartSplash` (cold start or retry) should hit the network once; the extra read on cold start is cheap (one Firestore doc)
- If a config load is already running, `AppConfigBloc`'s `droppable()` drops our `LoadAppConfig` and splash simply waits for the running load's result — that is fine

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Drop the `is! AppConfigLoaded` guard — always add `LoadAppConfig` | A `forceReload` flag on `StartSplash` / a separate `RetrySplash` event only for maintenance | One path for every start, no flag to forget; retry from any screen gets fresh data | One extra config read per splash start |
| Wait with `emit.onEach(..., onData: (_) {})` instead of `emit.forEach(..., onData: (_) => SplashLoading())` | Keep `forEach` and expect an extra `SplashLoading` in tests · `await stream.firstWhere(...)` | Splash only needs to *wait*, not emit; `onEach` is cancelled with the bloc like `forEach` | Behavior change: cold start no longer emits a duplicate `SplashLoading` (the page only listens for `SplashNavigate`, so no UI change) |
| Stub a real load in tests (`givenConfigLoads` = `whenListen` Loading → Loaded) | Keep stubbing `state` only | `MockBloc.stream` is empty by default → tests would pass by accident without a real load | Slightly longer setup |

## Thinking steps
1. Read the finding: retry → splash → still maintenance with the old message
2. Found the cause: the guard at `splash_bloc.dart:52` trusts any loaded config, even a stale one
3. Wrote the bug test first: state = loaded with maintenance, stream delivers a fresh config without maintenance → expect home + `LoadAppConfig` added once. It failed (went to maintenance)
4. Removed the guard → 8 old tests failed: `forEach` emitted `SplashLoading` (Bloc does not dedupe the *first* emit, even if equal to the initial state)
5. Splash does not need that emit → `onEach`. Moved old tests to `givenConfigLoads` so they go through a real load
6. Mutation: put a stale-config guard back → only the bug test failed → restored

## Files
- `lib/features/app_config/presentation/bloc/splash_bloc.dart` — `StartSplash` always loads config and waits for Loaded / Error
- `test/features/app_config/presentation/bloc/splash_bloc_test.dart` — `givenConfigLoads` helper + F9 bug test

## Principles & patterns
- **Fix the root cause** — the stale-cache guard, not a special case in the maintenance page — a page-level hack would hide it from other retries
- **Bug test first (red → green)** — proves the test catches the bug — overkill only for pure typos
- **Wait vs. emit (`onEach` vs `forEach`)** — use `onEach` when the stream only gates the handler — `forEach` is right when each item maps to a new state

## Tests
- `should reload config when StartSplash is added and config is already loaded` — the F9 bug: stale maintenance config must be replaced by the fresh one, and `LoadAppConfig` must be added exactly once
- Existing `StartSplash` tests now run through a real Loading → Loaded stream, so they cover the load path that the app really uses
- Not tested here: config load error on splash (changes in 04-10, which adds problem states and their tests)

## Quiz
1. Why did the old tests pass with an empty `MockBloc.stream`, and why is that risky?
2. Bloc dedupes equal states — so why was `SplashLoading` emitted when the initial state was already `SplashLoading`?
3. What happens if splash adds `LoadAppConfig` while another load is still running (`droppable`)? Does splash hang?
4. When would `emit.forEach` be the right choice over `emit.onEach`?
5. Name one other way to fix F9 and its downside

## Diff
````diff
diff --git a/lib/features/app_config/presentation/bloc/splash_bloc.dart b/lib/features/app_config/presentation/bloc/splash_bloc.dart
index 9b1a7f2..fe45c61 100644
--- a/lib/features/app_config/presentation/bloc/splash_bloc.dart
+++ b/lib/features/app_config/presentation/bloc/splash_bloc.dart
@@ -49,15 +49,14 @@ class SplashBloc extends Bloc<SplashEvent, SplashState> {
     StartSplash event,
     Emitter<SplashState> emit,
   ) async {
-    if (_appConfigBloc.state is! AppConfigLoaded) {
-      _appConfigBloc.add(const LoadAppConfig());
-      await emit.forEach<AppConfigState>(
-        _appConfigBloc.stream
-            .where((s) => s is AppConfigLoaded || s is AppConfigError)
-            .take(1),
-        onData: (_) => const SplashLoading(),
-      );
-    }
+    // Always load: a retry (e.g. from maintenance) must see the latest config.
+    _appConfigBloc.add(const LoadAppConfig());
+    await emit.onEach<AppConfigState>(
+      _appConfigBloc.stream
+          .where((s) => s is AppConfigLoaded || s is AppConfigError)
+          .take(1),
+      onData: (_) {},
+    );
 
     final configState = _appConfigBloc.state;
     if (configState is! AppConfigLoaded) {
diff --git a/test/features/app_config/presentation/bloc/splash_bloc_test.dart b/test/features/app_config/presentation/bloc/splash_bloc_test.dart
index 16d9734..9d588b0 100644
--- a/test/features/app_config/presentation/bloc/splash_bloc_test.dart
+++ b/test/features/app_config/presentation/bloc/splash_bloc_test.dart
@@ -43,6 +43,15 @@ void main() {
         makePackageInfo(version),
       );
 
+  void givenConfigLoads(AppConfig config) => whenListen(
+        mockAppConfigBloc,
+        Stream<AppConfigState>.fromIterable([
+          const AppConfigLoading(),
+          AppConfigLoaded(config),
+        ]),
+        initialState: const AppConfigInitial(),
+      );
+
   setUpAll(() {
     registerFallbackValue(const NoParams());
   });
@@ -63,11 +72,10 @@ void main() {
     });
 
     group('StartSplash', () {
+      setUp(() => givenConfigLoads(makeConfig()));
+
       blocTest<SplashBloc, SplashState>(
         'should navigate to forceUpdate when app version below min',
-        setUp: () => when(() => mockAppConfigBloc.state).thenReturn(
-          AppConfigLoaded(makeConfig()),
-        ),
         build: () => buildBloc('0.9.0'),
         act: (bloc) => bloc.add(const StartSplash()),
         expect: () => [const SplashNavigate(SplashRoute.forceUpdate)],
@@ -75,9 +83,6 @@ void main() {
 
       blocTest<SplashBloc, SplashState>(
         'should navigate to optionalUpdate when app version below latest but above min',
-        setUp: () => when(() => mockAppConfigBloc.state).thenReturn(
-          AppConfigLoaded(makeConfig()),
-        ),
         build: () => buildBloc('2.0.0'),
         act: (bloc) => bloc.add(const StartSplash()),
         expect: () => [const SplashNavigate(SplashRoute.optionalUpdate)],
@@ -85,9 +90,7 @@ void main() {
 
       blocTest<SplashBloc, SplashState>(
         'should navigate to maintenance when isUnderMaintenance is true',
-        setUp: () => when(() => mockAppConfigBloc.state).thenReturn(
-          AppConfigLoaded(makeConfig(maintenance: true)),
-        ),
+        setUp: () => givenConfigLoads(makeConfig(maintenance: true)),
         build: () => buildBloc('3.0.0'),
         act: (bloc) => bloc.add(const StartSplash()),
         expect: () => [const SplashNavigate(SplashRoute.maintenance)],
@@ -111,9 +114,7 @@ void main() {
 
       blocTest<SplashBloc, SplashState>(
         'should navigate to forceUpdate before checking maintenance',
-        setUp: () => when(() => mockAppConfigBloc.state).thenReturn(
-          AppConfigLoaded(makeConfig(maintenance: true)),
-        ),
+        setUp: () => givenConfigLoads(makeConfig(maintenance: true)),
         build: () => buildBloc('0.9.0'),
         act: (bloc) => bloc.add(const StartSplash()),
         expect: () => [const SplashNavigate(SplashRoute.forceUpdate)],
@@ -127,6 +128,23 @@ void main() {
         act: (bloc) => bloc.add(const StartSplash()),
         expect: () => [const SplashNavigate(SplashRoute.home)],
       );
+
+      blocTest<SplashBloc, SplashState>(
+        'should reload config when StartSplash is added and config is already loaded',
+        setUp: () => whenListen(
+          mockAppConfigBloc,
+          Stream<AppConfigState>.fromIterable([
+            const AppConfigLoading(),
+            AppConfigLoaded(makeConfig()),
+          ]),
+          initialState: AppConfigLoaded(makeConfig(maintenance: true)),
+        ),
+        build: () => buildBloc('3.0.0'),
+        act: (bloc) => bloc.add(const StartSplash()),
+        expect: () => [const SplashNavigate(SplashRoute.home)],
+        verify: (_) =>
+            verify(() => mockAppConfigBloc.add(const LoadAppConfig())).called(1),
+      );
     });
 
     group('DismissOptionalUpdate', () {
````
