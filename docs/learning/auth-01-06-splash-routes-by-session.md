# auth-01-06 — Splash routes by session

## Problem
- A signed-in user must go home from the splash (no welcome), on every route the splash can take after the gates

## Assumptions
- S1: `authStateChanges()` emits right after subscribe → no timeout on `AuthUnknown`; the slow hint covers a slow start
- S2: order = force update → optional update → maintenance → session → first launch. Signed in → home even on first launch
- S3: config fails + signed in → home (a signed-in user is a returning user)
- The `DismissOptionalUpdate` "config not loaded → home" branch is unchanged (it cannot happen after an optional update)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Read the session through `AuthBloc` (user's pick) | `GetCurrentUser` use case (`currentUser`) · `go_router` redirect | One source of truth for the session; `currentUser` can be `null` on a cold start before Firebase restores the user; the splash already owns the start-up order | `SplashBloc` now depends on two global blocs, not only use cases (documented in the class doc) |
| `_knownSession`: current state first, then `stream.where(!Unknown).take(1)` with `emit.onEach` | Only listen to the stream | A bloc stream does not replay the current state → waiting on it alone hangs when the session is already known | Two code paths (sync + async) |
| One `_entryRoute()` returns `SplashRoute?` used by 3 callers | Inline the session check in each branch | One rule for "where does the app start"; mutation shows one change breaks all 3 | Config-error branch maps `welcome` → problem, a small indirection (commented) |
| `null` route when the bloc closes while waiting | Default to home | No emit after close, no silent route | Callers must handle `null` |

## Thinking steps
1. Find every place that decides welcome vs home → `_routeForConfig`, config-error branch, `DismissOptionalUpdate`
2. Put the session check in front of the first-launch check in one helper
3. Wait for a known session the same way the splash waits for the config (`emit.onEach` + `take(1)`)
4. Config-error branch: "welcome" means "guest on first launch" → that is the only case that sees the problem page
5. Inject `AuthBloc` in DI; give the existing tests a guest session so they stay green
6. Add the 6 planned tests, then break the code on purpose to prove each one bites

## Files
- `lib/features/app_config/presentation/bloc/splash_bloc.dart` — takes `AuthBloc`; `_entryRoute` / `_knownSession` / `_emitEntryRoute`
- `lib/core/di/injection.dart` — passes `sl<AuthBloc>()` to `SplashBloc`
- `test/features/app_config/presentation/bloc/splash_bloc_test.dart` — `MockAuthBloc` (guest by default) + `session` group (6 tests)

## Principles & patterns
- **Single source of truth** — session only from `AuthBloc` — overkill if only one screen ever read the session
- **Bloc-to-bloc dependency for global state** — splash reads `AppConfigBloc` + `AuthBloc` — overkill (and a smell) for screen-local state; use use cases there
- **Read current state, then the stream** — `_knownSession` — not needed when the source replays its last value (e.g. `BehaviorSubject`)
- **Mutation testing** — break the rule, the tests must fail

## Tests
- `should go home when signed in on first launch` — the session beats the first-launch flag
- `should go welcome when guest on first launch` — guest flow unchanged
- `should wait for the session when auth is unknown` — `AuthUnknown` then `AuthSignedIn` on the stream → home (not dropped, not treated as guest)
- `should go home when config fails and the user is signed in` — no problem page for a signed-in user on first launch
- `should go home when the optional update is dismissed and the user is signed in` — needs `mockAppConfigBloc.state` = loaded (the group's `whenListen` leaves it `AppConfigInitial`, which made the first version pass for the wrong reason — caught by mutation)
- `should still go to force update when signed in` — gates still come first
- Mutations: signed-in → first-launch check (4 fail) · `AuthUnknown` not waited (1 fails) · config-error ignores session (1 fails)
- Not tested: bloc closed while waiting for the session (`null` → no emit) — same pattern as the config wait, which is also untested; device check of the signed-in path waits for 04 (S7)

## Quiz
1. Why does `_knownSession` read `_authBloc.state` before listening to `_authBloc.stream`?
2. What would the user see if `AuthUnknown` were treated as guest on first launch, while Firebase is still restoring a signed-in user?
3. Why does the config-error branch compare the route with `welcome` instead of calling `_isFirstLaunch()` again?
4. The dismiss test first passed for the wrong reason. What was the reason, and how did the mutation reveal it?
5. When would a `go_router` redirect be the better place for this rule?

## Diff
````diff
diff --git a/lib/core/di/injection.dart b/lib/core/di/injection.dart
index a867818..5fd6aed 100644
--- a/lib/core/di/injection.dart
+++ b/lib/core/di/injection.dart
@@ -80,7 +80,12 @@ void configureDependencies() {
     ..registerLazySingleton<WatchSession>(() => WatchSession(sl()))
     ..registerLazySingleton<AuthBloc>(() => AuthBloc(sl()))
     ..registerFactory<SplashBloc>(
-      () => SplashBloc(sl<AppConfigBloc>(), sl<CheckFirstLaunch>(), sl()),
+      () => SplashBloc(
+        sl<AppConfigBloc>(),
+        sl<AuthBloc>(),
+        sl<CheckFirstLaunch>(),
+        sl(),
+      ),
     )
     ..registerFactory<WelcomeBloc>(
       () => WelcomeBloc(sl<MarkFirstLaunchDone>()),
diff --git a/lib/features/app_config/presentation/bloc/splash_bloc.dart b/lib/features/app_config/presentation/bloc/splash_bloc.dart
index b8808f1..6f125e1 100644
--- a/lib/features/app_config/presentation/bloc/splash_bloc.dart
+++ b/lib/features/app_config/presentation/bloc/splash_bloc.dart
@@ -8,6 +8,7 @@ import 'package:package_info_plus/package_info_plus.dart';
 import '../../../../core/error/failure.dart';
 import '../../../../core/result/api_result.dart';
 import '../../../../core/usecase/usecase.dart';
+import '../../../auth/presentation/bloc/auth_bloc.dart';
 import '../../domain/entities/app_config.dart';
 import '../../domain/usecases/check_first_launch.dart';
 import '../../domain/utils/version_compare.dart';
@@ -16,14 +17,18 @@ import 'app_config_bloc.dart';
 part 'splash_event.dart';
 part 'splash_state.dart';
 
-/// Depends on [AppConfigBloc] and [PackageInfo], not only on use cases, on
-/// purpose: the config is app-lifetime state shared with other screens, so
-/// the splash loads it through that one bloc and every screen sees the same
-/// result, and the app version is a platform fact with no business rule to
-/// wrap.
+/// Depends on [AppConfigBloc], [AuthBloc] and [PackageInfo], not only on use
+/// cases, on purpose: the config and the session are app-lifetime state
+/// shared with other screens, so the splash reads them through those global
+/// blocs and every screen sees the same result, and the app version is a
+/// platform fact with no business rule to wrap.
 class SplashBloc extends Bloc<SplashEvent, SplashState> {
-  SplashBloc(this._appConfigBloc, this._checkFirstLaunch, this._packageInfo)
-    : super(const SplashLoading()) {
+  SplashBloc(
+    this._appConfigBloc,
+    this._authBloc,
+    this._checkFirstLaunch,
+    this._packageInfo,
+  ) : super(const SplashLoading()) {
     on<StartSplash>(_onStartSplash, transformer: droppable());
     on<RetrySplash>(_onRetrySplash, transformer: droppable());
     on<DismissOptionalUpdate>(
@@ -36,6 +41,7 @@ class SplashBloc extends Bloc<SplashEvent, SplashState> {
   static const slowAfter = Duration(seconds: 3);
 
   final AppConfigBloc _appConfigBloc;
+  final AuthBloc _authBloc;
   final CheckFirstLaunch _checkFirstLaunch;
   final PackageInfo _packageInfo;
 
@@ -53,11 +59,7 @@ class SplashBloc extends Bloc<SplashEvent, SplashState> {
       emit(const SplashNavigate(SplashRoute.maintenance));
       return;
     }
-    emit(
-      SplashNavigate(
-        await _isFirstLaunch() ? SplashRoute.welcome : SplashRoute.home,
-      ),
-    );
+    await _emitEntryRoute(emit);
   }
 
   Future<void> _onStartSplash(StartSplash event, Emitter<SplashState> emit) =>
@@ -99,10 +101,13 @@ class SplashBloc extends Bloc<SplashEvent, SplashState> {
       case AppConfigLoaded(:final config):
         await _routeForConfig(config, emit);
       case AppConfigError(:final failure):
-        // A returning user goes home instead of the error. This includes an
-        // unreadable first launch flag (see [_isFirstLaunch]).
+        // Only a guest on first launch (the welcome route) sees the error. A
+        // signed-in or returning user goes home, including on an unreadable
+        // first launch flag (see [_isFirstLaunch]).
+        final route = await _entryRoute(emit);
+        if (route == null) return;
         emit(
-          await _isFirstLaunch()
+          route == SplashRoute.welcome
               ? SplashProblem(_problemFor(failure))
               : const SplashNavigate(SplashRoute.home),
         );
@@ -130,12 +135,39 @@ class SplashBloc extends Bloc<SplashEvent, SplashState> {
       emit(const SplashNavigate(SplashRoute.maintenance));
       return;
     }
+    await _emitEntryRoute(emit);
+  }
+
+  Future<void> _emitEntryRoute(Emitter<SplashState> emit) async {
+    final route = await _entryRoute(emit);
+    if (route != null) emit(SplashNavigate(route));
+  }
 
-    emit(
-      SplashNavigate(
+  /// Where the app starts after the gates: a signed-in user goes home even
+  /// on first launch (iOS keeps the Firebase user after a reinstall), a
+  /// guest sees the welcome on first launch. `null` when the bloc closed
+  /// before the session was known.
+  Future<SplashRoute?> _entryRoute(Emitter<SplashState> emit) async {
+    return switch (await _knownSession(emit)) {
+      AuthSignedIn() => SplashRoute.home,
+      AuthGuest() =>
         await _isFirstLaunch() ? SplashRoute.welcome : SplashRoute.home,
-      ),
+      AuthUnknown() || null => null,
+    };
+  }
+
+  /// The current session, or the first one after [AuthUnknown]. No timeout:
+  /// Firebase reports the session right after start, and the slow hint
+  /// covers a slow start.
+  Future<AuthState?> _knownSession(Emitter<SplashState> emit) async {
+    final current = _authBloc.state;
+    if (current is! AuthUnknown) return current;
+    AuthState? result;
+    await emit.onEach<AuthState>(
+      _authBloc.stream.where((s) => s is! AuthUnknown).take(1),
+      onData: (s) => result = s,
     );
+    return result;
   }
 
   SplashProblemKind _problemFor(Failure failure) => switch (failure) {
diff --git a/test/features/app_config/presentation/bloc/splash_bloc_test.dart b/test/features/app_config/presentation/bloc/splash_bloc_test.dart
index d6da88e..383407c 100644
--- a/test/features/app_config/presentation/bloc/splash_bloc_test.dart
+++ b/test/features/app_config/presentation/bloc/splash_bloc_test.dart
@@ -10,18 +10,25 @@ import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
 import 'package:hika_app/features/app_config/domain/usecases/check_first_launch.dart';
 import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
 import 'package:hika_app/features/app_config/presentation/bloc/splash_bloc.dart';
+import 'package:hika_app/features/auth/domain/entities/app_user.dart';
+import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
 import 'package:mocktail/mocktail.dart';
 import 'package:package_info_plus/package_info_plus.dart';
 
 class MockAppConfigBloc extends MockBloc<AppConfigEvent, AppConfigState>
     implements AppConfigBloc {}
 
+class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}
+
 class MockCheckFirstLaunch extends Mock implements CheckFirstLaunch {}
 
 void main() {
   late MockAppConfigBloc mockAppConfigBloc;
+  late MockAuthBloc mockAuthBloc;
   late MockCheckFirstLaunch mockCheckFirstLaunch;
 
+  const signedIn = AuthSignedIn(AppUser(uid: 'uid-1'));
+
   AppConfig makeConfig({
     String min = '1.0.0',
     String latest = '3.0.0',
@@ -41,6 +48,7 @@ void main() {
 
   SplashBloc buildBloc(String version) => SplashBloc(
     mockAppConfigBloc,
+    mockAuthBloc,
     mockCheckFirstLaunch,
     makePackageInfo(version),
   );
@@ -60,9 +68,11 @@ void main() {
 
   setUp(() {
     mockAppConfigBloc = MockAppConfigBloc();
+    mockAuthBloc = MockAuthBloc();
     mockCheckFirstLaunch = MockCheckFirstLaunch();
     when(() => mockAppConfigBloc.state)
         .thenReturn(AppConfigLoaded(makeConfig()));
+    when(() => mockAuthBloc.state).thenReturn(const AuthGuest());
     when(() => mockCheckFirstLaunch(any()))
         .thenAnswer((_) async => const ApiSuccess(false));
   });
@@ -303,5 +313,81 @@ void main() {
         expect: () => [const SplashNavigate(SplashRoute.home)],
       );
     });
+
+    group('session', () {
+      setUp(() {
+        givenConfigLoads(makeConfig());
+        when(() => mockCheckFirstLaunch(any()))
+            .thenAnswer((_) async => const ApiSuccess(true));
+      });
+
+      void givenSignedIn() =>
+          when(() => mockAuthBloc.state).thenReturn(signedIn);
+
+      blocTest<SplashBloc, SplashState>(
+        'should go home when signed in on first launch',
+        setUp: givenSignedIn,
+        build: () => buildBloc('3.0.0'),
+        act: (bloc) => bloc.add(const StartSplash()),
+        expect: () => [const SplashNavigate(SplashRoute.home)],
+      );
+
+      blocTest<SplashBloc, SplashState>(
+        'should go welcome when guest on first launch',
+        build: () => buildBloc('3.0.0'),
+        act: (bloc) => bloc.add(const StartSplash()),
+        expect: () => [const SplashNavigate(SplashRoute.welcome)],
+      );
+
+      blocTest<SplashBloc, SplashState>(
+        'should wait for the session when auth is unknown',
+        setUp: () => whenListen(
+          mockAuthBloc,
+          Stream<AuthState>.fromIterable([const AuthUnknown(), signedIn]),
+          initialState: const AuthUnknown(),
+        ),
+        build: () => buildBloc('3.0.0'),
+        act: (bloc) => bloc.add(const StartSplash()),
+        expect: () => [const SplashNavigate(SplashRoute.home)],
+      );
+
+      blocTest<SplashBloc, SplashState>(
+        'should go home when config fails and the user is signed in',
+        setUp: () {
+          givenSignedIn();
+          whenListen(
+            mockAppConfigBloc,
+            Stream<AppConfigState>.fromIterable([
+              const AppConfigLoading(),
+              const AppConfigError(NetworkFailure()),
+            ]),
+            initialState: const AppConfigInitial(),
+          );
+        },
+        build: () => buildBloc('3.0.0'),
+        act: (bloc) => bloc.add(const StartSplash()),
+        expect: () => [const SplashNavigate(SplashRoute.home)],
+      );
+
+      blocTest<SplashBloc, SplashState>(
+        'should go home when the optional update is dismissed and the user is signed in',
+        setUp: () {
+          givenSignedIn();
+          when(() => mockAppConfigBloc.state)
+              .thenReturn(AppConfigLoaded(makeConfig()));
+        },
+        build: () => buildBloc('2.0.0'),
+        act: (bloc) => bloc.add(const DismissOptionalUpdate()),
+        expect: () => [const SplashNavigate(SplashRoute.home)],
+      );
+
+      blocTest<SplashBloc, SplashState>(
+        'should still go to force update when signed in',
+        setUp: givenSignedIn,
+        build: () => buildBloc('0.9.0'),
+        act: (bloc) => bloc.add(const StartSplash()),
+        expect: () => [const SplashNavigate(SplashRoute.forceUpdate)],
+      );
+    });
   });
 }
````
