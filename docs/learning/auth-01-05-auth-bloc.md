# auth-01-05 — `AuthBloc` (global session state)

## Problem
- The app needs one place that knows "guest or signed in" for its whole life, so the splash (06) and later screens read the session from Bloc state, not from Firebase directly

## Assumptions
- S1 `authStateChanges()` emits right after subscribe, so `AuthUnknown` is short and needs no timeout
- S4 a stream error → `AuthGuest`; Firebase keeps the user on disk, so the next start restores it. 06 decides whether this needs the session-lost sheet

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| 3 states `AuthUnknown` / `AuthGuest` / `AuthSignedIn(AppUser)` | `bool isSignedIn` · `AppUser?` in one `final class` | "not known yet" differs from "guest"; the splash must wait for the first one only | one more state to handle in every `switch` |
| `registerLazySingleton` + `BlocProvider.value` | `registerFactory` + `BlocProvider(create:)` | session is app-lifetime, same rule as `AppConfigBloc` / `ConnectivityBloc` (CLAUDE.md A6) | lives for the whole app; never closed by a widget |
| `emit.forEach` over `WatchSession` | manual `StreamSubscription` + internal event | Bloc cancels it on close, no leak, no extra event | handler stays "busy" while the stream lives |
| `restartable()` on `AuthStarted` | default `concurrent` · `droppable` | a second `AuthStarted` (hot restart, tests) cancels the old subscription; never two listeners | none in practice |
| `onError` → `AuthGuest` | stay `AuthUnknown` · add `AuthError` state | `AuthUnknown` would block the splash forever; guest browsing is allowed | a real error looks like "guest" until next start |
| `AuthStarted` added in `App.initState` | add in DI · add in splash | same pattern as `ConnectivityBloc`; starts before the splash needs it | `App` knows one more Bloc |

## Thinking steps
1. What does the app need? one live answer to "who is the user" → a Bloc that mirrors a stream
2. What states exist before / after the first value? → unknown, guest, signed in
3. Who owns its lifetime? the whole app → lazy singleton, provided above the router
4. How to bridge stream → states? `emit.forEach` + `switch` on `AppUser?`
5. What if the stream fails? never block start-up → guest (S4)
6. Splash wiring is left for 06 (plan: do not touch splash / router)

## Files
- `lib/features/auth/presentation/bloc/auth_bloc.dart` — the Bloc: `AuthStarted` → follow `WatchSession`
- `lib/features/auth/presentation/bloc/auth_event.dart` — `sealed AuthEvent` → `AuthStarted`
- `lib/features/auth/presentation/bloc/auth_state.dart` — `sealed AuthState` → 3 states
- `lib/core/di/injection.dart` — `registerLazySingleton<AuthBloc>`
- `lib/app.dart` — provide `AuthBloc` + dispatch `AuthStarted`
- `test/features/auth/presentation/bloc/auth_bloc_test.dart` — 5 Bloc tests
- `test/app_test.dart` — `_MockAuthBloc` + 2 tests (provided, started)

## Principles & patterns
- **Stream-to-state Bloc** — `emit.forEach` mirrors the session — overkill when the data is read once (a use case call is enough)
- **Sealed states + exhaustive `switch`** — the compiler forces 06 to handle all 3 — overkill for a pure on/off flag
- **Fail open to a safe default** — error → guest — wrong for data that must be correct (payments, orders)
- **Bloc depends only on use cases** — `AuthBloc(WatchSession)`, no repository, no Firebase type

## Tests
- `should start as AuthUnknown` — initial state is "not known", so the splash waits
- `should emit AuthSignedIn when the session has a user` — user → signed in
- `should emit AuthGuest when the session is null` — null → guest
- `should follow session changes in order` — the Bloc keeps listening (sign in / out later), not one value only
- `should emit AuthGuest when the session stream fails` — S4 fallback
- `App should provide AuthBloc when app starts` / `should dispatch AuthStarted to AuthBloc on start` — wiring
- Mutation check: error → `AuthUnknown`, null → `AuthSignedIn`, removed `AuthStarted` → each makes a test fail
- Not tested: `restartable()` cancelling the old stream (Bloc library behavior; same pattern is tested in `ConnectivityBloc`) · real Firebase (covered in 04 + device check in 06)

## Quiz
1. Why is `AuthUnknown` needed when `AuthGuest` already means "no user"?
2. What would go wrong if `AuthBloc` were `registerFactory` and provided with `BlocProvider(create:)`?
3. What does `restartable()` do if `AuthStarted` is added twice, and what would the default transformer do?
4. Why does `onError` return `AuthGuest` and not `AuthUnknown`? When would that choice be wrong?
5. Why does `emit.forEach` not need a manual `cancel()`?

## Diff

````diff
diff --git a/lib/app.dart b/lib/app.dart
index 174d9f7..f60d6ee 100644
--- a/lib/app.dart
+++ b/lib/app.dart
@@ -8,6 +8,7 @@ import 'core/l10n/generated/app_localizations.dart';
 import 'core/router/app_router.dart';
 import 'core/theme/hika_theme.dart';
 import 'features/app_config/presentation/bloc/app_config_bloc.dart';
+import 'features/auth/presentation/bloc/auth_bloc.dart';
 import 'features/connectivity/presentation/bloc/connectivity_bloc.dart';
 
 class App extends StatefulWidget {
@@ -27,6 +28,7 @@ class _AppState extends State<App> {
   void initState() {
     super.initState();
     sl<ConnectivityBloc>().add(const StartListening());
+    sl<AuthBloc>().add(const AuthStarted());
   }
 
   @override
@@ -43,6 +45,7 @@ class _AppState extends State<App> {
         BlocProvider<ConnectivityBloc>.value(
           value: sl<ConnectivityBloc>(),
         ),
+        BlocProvider<AuthBloc>.value(value: sl<AuthBloc>()),
       ],
       child: MaterialApp.router(
         locale: const Locale('ar'),
diff --git a/lib/core/di/injection.dart b/lib/core/di/injection.dart
index 6f8c966..a867818 100644
--- a/lib/core/di/injection.dart
+++ b/lib/core/di/injection.dart
@@ -20,6 +20,7 @@ import '../../features/auth/data/data_sources/auth_remote_data_source.dart';
 import '../../features/auth/data/repositories/auth_repository_impl.dart';
 import '../../features/auth/domain/repositories/auth_repository.dart';
 import '../../features/auth/domain/usecases/watch_session.dart';
+import '../../features/auth/presentation/bloc/auth_bloc.dart';
 import '../../features/connectivity/data/data_sources/connectivity_data_source.dart';
 import '../../features/connectivity/data/repositories/connectivity_repository_impl.dart';
 import '../../features/connectivity/domain/repositories/connectivity_repository.dart';
@@ -77,6 +78,7 @@ void configureDependencies() {
     )
     ..registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(sl()))
     ..registerLazySingleton<WatchSession>(() => WatchSession(sl()))
+    ..registerLazySingleton<AuthBloc>(() => AuthBloc(sl()))
     ..registerFactory<SplashBloc>(
       () => SplashBloc(sl<AppConfigBloc>(), sl<CheckFirstLaunch>(), sl()),
     )
diff --git a/lib/features/auth/presentation/bloc/auth_bloc.dart b/lib/features/auth/presentation/bloc/auth_bloc.dart
new file mode 100644
index 0000000..106f351
--- /dev/null
+++ b/lib/features/auth/presentation/bloc/auth_bloc.dart
@@ -0,0 +1,32 @@
+import 'package:bloc_concurrency/bloc_concurrency.dart';
+import 'package:equatable/equatable.dart';
+import 'package:flutter_bloc/flutter_bloc.dart';
+
+import '../../domain/entities/app_user.dart';
+import '../../domain/usecases/watch_session.dart';
+
+part 'auth_event.dart';
+part 'auth_state.dart';
+
+/// App-wide session state. Registered as a lazy singleton and started once
+/// from `App`.
+class AuthBloc extends Bloc<AuthEvent, AuthState> {
+  AuthBloc(this._watchSession) : super(const AuthUnknown()) {
+    on<AuthStarted>(_onStarted, transformer: restartable());
+  }
+
+  final WatchSession _watchSession;
+
+  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
+    await emit.forEach<AppUser?>(
+      _watchSession(),
+      onData: (user) => switch (user) {
+        final AppUser user => AuthSignedIn(user),
+        null => const AuthGuest(),
+      },
+      // Firebase keeps the user on disk, so the next start restores it.
+      // Guest browsing is the safe fallback and never blocks the splash.
+      onError: (_, _) => const AuthGuest(),
+    );
+  }
+}
diff --git a/lib/features/auth/presentation/bloc/auth_event.dart b/lib/features/auth/presentation/bloc/auth_event.dart
new file mode 100644
index 0000000..add9854
--- /dev/null
+++ b/lib/features/auth/presentation/bloc/auth_event.dart
@@ -0,0 +1,12 @@
+part of 'auth_bloc.dart';
+
+sealed class AuthEvent extends Equatable {
+  const AuthEvent();
+
+  @override
+  List<Object?> get props => [];
+}
+
+final class AuthStarted extends AuthEvent {
+  const AuthStarted();
+}
diff --git a/lib/features/auth/presentation/bloc/auth_state.dart b/lib/features/auth/presentation/bloc/auth_state.dart
new file mode 100644
index 0000000..88bb79c
--- /dev/null
+++ b/lib/features/auth/presentation/bloc/auth_state.dart
@@ -0,0 +1,26 @@
+part of 'auth_bloc.dart';
+
+sealed class AuthState extends Equatable {
+  const AuthState();
+
+  @override
+  List<Object?> get props => [];
+}
+
+/// Before the first session value arrives.
+final class AuthUnknown extends AuthState {
+  const AuthUnknown();
+}
+
+final class AuthGuest extends AuthState {
+  const AuthGuest();
+}
+
+final class AuthSignedIn extends AuthState {
+  const AuthSignedIn(this.user);
+
+  final AppUser user;
+
+  @override
+  List<Object?> get props => [user];
+}
diff --git a/test/app_test.dart b/test/app_test.dart
index 31ddb33..cee9aed 100644
--- a/test/app_test.dart
+++ b/test/app_test.dart
@@ -9,6 +9,7 @@ import 'package:hika_app/core/router/shell_page.dart';
 import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
 import 'package:hika_app/features/app_config/presentation/bloc/splash_bloc.dart';
 import 'package:hika_app/features/app_config/presentation/pages/splash_page.dart';
+import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
 import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
 import 'package:mocktail/mocktail.dart';
 
@@ -34,6 +35,17 @@ class _MockConnectivityBloc extends Mock implements ConnectivityBloc {
   Future<void> close() async {}
 }
 
+class _MockAuthBloc extends Mock implements AuthBloc {
+  @override
+  AuthState get state => const AuthUnknown();
+
+  @override
+  Stream<AuthState> get stream => const Stream.empty();
+
+  @override
+  Future<void> close() async {}
+}
+
 class _MockUrlLauncherService extends Mock implements UrlLauncherService {}
 
 class _MockSplashBloc extends Mock implements SplashBloc {
@@ -51,10 +63,13 @@ class _MockSplashBloc extends Mock implements SplashBloc {
 void main() {
   group('App', () {
     late _MockConnectivityBloc mockConnectivityBloc;
+    late _MockAuthBloc mockAuthBloc;
 
     setUp(() {
       mockConnectivityBloc = _MockConnectivityBloc();
+      mockAuthBloc = _MockAuthBloc();
       sl
+        ..registerLazySingleton<AuthBloc>(() => mockAuthBloc)
         ..registerLazySingleton<AppConfigBloc>(_MockAppConfigBloc.new)
         ..registerLazySingleton<ConnectivityBloc>(() => mockConnectivityBloc)
         ..registerFactory<SplashBloc>(_MockSplashBloc.new)
@@ -110,6 +125,24 @@ void main() {
       },
     );
 
+    testWidgets('should provide AuthBloc when app starts', (tester) async {
+      await tester.pumpWidget(const App(flavor: Flavor.prod));
+      await tester.pumpAndSettle();
+
+      final context = tester.element(find.byType(ShellPage));
+      expect(context.read<AuthBloc>(), isA<AuthBloc>());
+    });
+
+    testWidgets(
+      'should dispatch AuthStarted to AuthBloc on start',
+      (tester) async {
+        await tester.pumpWidget(const App(flavor: Flavor.prod));
+        await tester.pumpAndSettle();
+
+        verify(() => mockAuthBloc.add(const AuthStarted())).called(1);
+      },
+    );
+
     testWidgets(
       'should clamp text scale to 1.3 when system scale is 2.0',
       (tester) async {
diff --git a/test/features/auth/presentation/bloc/auth_bloc_test.dart b/test/features/auth/presentation/bloc/auth_bloc_test.dart
new file mode 100644
index 0000000..7e4a3bb
--- /dev/null
+++ b/test/features/auth/presentation/bloc/auth_bloc_test.dart
@@ -0,0 +1,82 @@
+import 'dart:async';
+
+import 'package:bloc_test/bloc_test.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/features/auth/domain/entities/app_user.dart';
+import 'package:hika_app/features/auth/domain/usecases/watch_session.dart';
+import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
+import 'package:mocktail/mocktail.dart';
+
+class _MockWatchSession extends Mock implements WatchSession {}
+
+void main() {
+  late _MockWatchSession mockWatchSession;
+  late StreamController<AppUser?> sessionController;
+
+  const user = AppUser(uid: 'uid-1');
+
+  setUp(() {
+    mockWatchSession = _MockWatchSession();
+    sessionController = StreamController<AppUser?>();
+    when(() => mockWatchSession()).thenAnswer((_) => sessionController.stream);
+  });
+
+  tearDown(() {
+    sessionController.close();
+  });
+
+  group('AuthBloc', () {
+    test('should start as AuthUnknown', () {
+      final bloc = AuthBloc(mockWatchSession);
+      expect(bloc.state, const AuthUnknown());
+      bloc.close();
+    });
+
+    blocTest<AuthBloc, AuthState>(
+      'should emit AuthSignedIn when the session has a user',
+      build: () => AuthBloc(mockWatchSession),
+      act: (bloc) {
+        bloc.add(const AuthStarted());
+        sessionController.add(user);
+      },
+      expect: () => [const AuthSignedIn(user)],
+    );
+
+    blocTest<AuthBloc, AuthState>(
+      'should emit AuthGuest when the session is null',
+      build: () => AuthBloc(mockWatchSession),
+      act: (bloc) {
+        bloc.add(const AuthStarted());
+        sessionController.add(null);
+      },
+      expect: () => [const AuthGuest()],
+    );
+
+    blocTest<AuthBloc, AuthState>(
+      'should follow session changes in order',
+      build: () => AuthBloc(mockWatchSession),
+      act: (bloc) {
+        bloc.add(const AuthStarted());
+        sessionController
+          ..add(null)
+          ..add(user)
+          ..add(null);
+      },
+      expect: () => [
+        const AuthGuest(),
+        const AuthSignedIn(user),
+        const AuthGuest(),
+      ],
+    );
+
+    blocTest<AuthBloc, AuthState>(
+      'should emit AuthGuest when the session stream fails',
+      build: () => AuthBloc(mockWatchSession),
+      act: (bloc) {
+        bloc.add(const AuthStarted());
+        sessionController.addError(Exception('auth error'));
+      },
+      expect: () => [const AuthGuest()],
+    );
+  });
+}
````
