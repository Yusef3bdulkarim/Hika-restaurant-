# app_shell-04-08 — Review fixes

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- `@code-reviewer` on `git diff develop...HEAD` found layer and error-handling gaps before the PR to `develop`.
- Also found while committing: `splash_state.dart`, the `welcome_*` files, the Bloc DI lines and `sl.allReady()` (from tasks 03 and 05) were never committed → the 04-04 … 04-07 commits do not compile alone. They go into this commit.

## Assumptions
- A failed read of the first-launch flag (`CacheFailure`) should not block the user → go to home, not welcome.
- A failed write in `WelcomeBloc` still goes home: the worst case is seeing welcome once more on the next launch.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Add `FirstLaunchRepository` + `CheckFirstLaunch` + `MarkFirstLaunchDone` | Keep Blocs on the data source | CLAUDE.md A1: Blocs depend only on use cases; same fix as 02-03 | 4 small pass-through files |
| `CacheFailure` → `false` (home) in `SplashBloc._isFirstLaunch` | Error state + retry screen | A local flag error is not worth a blocking screen; home is always safe | A broken storage can skip welcome |
| Optional update dialog: both buttons dispatch `DismissOptionalUpdate` | Only «لاحقا» continues (old code) | After «حدث» the user may come back to the app; the splash must not hang | The update button does not open the store yet (no store link or `url_launcher`) |
| `compareVersions` pads missing segments with 0 | Assert exactly 3 segments | Remote config may hold `2.1`; `2.1 == 2.1.0` is the usual semver reading | Text like `2.1-beta` still throws (`int.parse`) |

## Thinking steps
1. Splash and welcome Blocs imported `data/` → move behind domain use cases.
2. Repository catches `CacheException` → `ApiFailure(CacheFailure())`; Bloc handles it with `switch`.
3. Confirm path of the optional dialog emitted nothing → splash stuck → dispatch on both paths.
4. `compareVersions('2.1', '2.1.0')` threw `RangeError` → loop to the longer length, pad with 0.
5. Tests for each finding, then `dart analyze` + `flutter test` (594 pass).

## Files
- `lib/features/app_config/domain/repositories/first_launch_repository.dart` — interface
- `lib/features/app_config/data/repositories/first_launch_repository_impl.dart` — maps `CacheException`
- `lib/features/app_config/domain/usecases/check_first_launch.dart`, `mark_first_launch_done.dart`
- `lib/features/app_config/presentation/bloc/splash_bloc.dart` — use case + `_isFirstLaunch()`
- `lib/features/app_config/presentation/bloc/welcome_bloc.dart` — use case
- `lib/features/app_config/presentation/pages/splash_page.dart` — dismiss on both buttons
- `lib/features/app_config/domain/utils/version_compare.dart` — any segment count
- `lib/core/di/injection.dart` — repository + 2 use cases (+ missed `PackageInfo`, `SplashBloc`, `WelcomeBloc` lines)
- Missed files from 03 / 05: `splash_state.dart`, `welcome_bloc/event/state.dart`, `welcome_page.dart`, `bootstrap.dart` (`allReady`)
- Tests: repository impl, 2 use cases, version compare, splash bloc, splash page, welcome page, DI

## Principles & patterns
- **Repository maps exceptions → Failure** — the Bloc never sees `try/catch`; overkill only for a value that can not fail
- **Safe default on non-critical failure** — pick the path that never blocks the user; wrong for critical data (prices, payment)
- **Commit check** — `git status` before every commit: `A` (intent-to-add) and `??` files are easy to forget

## Tests
- Repository: success true / false, `CacheException` → `CacheFailure` (read and write)
- Use cases: pass success and failure through from the repository
- `compareVersions`: fewer than 3 segments, more than 3 segments
- `SplashBloc`: `CacheFailure` → home (start and after dismiss)
- Splash page: confirm dispatches `DismissOptionalUpdate`
- Welcome page: text + button, tap marks done, navigates home

## Quiz
1. Why does `SplashBloc` turn `CacheFailure` into home and not into an error state?
2. What did the user see before the fix when they tapped «حدث» on the optional update dialog?
3. Why is `compareVersions('2.1', '2.1.0') == 0` the right answer here?
4. The 04-04 … 04-07 commits do not compile alone. Why does that matter for `git bisect`, and how would you avoid it?
5. `WelcomeBloc` ignores the result of `MarkFirstLaunchDone`. When would that stop being acceptable?

## Diff
```diff
diff --git a/lib/bootstrap.dart b/lib/bootstrap.dart
index b6518b4..a39b4d5 100644
--- a/lib/bootstrap.dart
+++ b/lib/bootstrap.dart
@@ -13,6 +13,7 @@ Future<void> bootstrap(Flavor flavor) async {
   _registerFontLicenses();
   await Firebase.initializeApp(options: firebaseOptionsFor(flavor));
   configureDependencies();
+  await sl.allReady();
   runApp(App(flavor: flavor));
 }
 
diff --git a/lib/core/di/injection.dart b/lib/core/di/injection.dart
index d7080e2..fe5f1db 100644
--- a/lib/core/di/injection.dart
+++ b/lib/core/di/injection.dart
@@ -1,13 +1,20 @@
 import 'package:connectivity_plus/connectivity_plus.dart';
 import 'package:get_it/get_it.dart';
+import 'package:package_info_plus/package_info_plus.dart';
 import 'package:shared_preferences/shared_preferences.dart';
 
 import '../../features/app_config/data/data_sources/app_config_remote_data_source.dart';
 import '../../features/app_config/data/data_sources/first_launch_local_data_source.dart';
 import '../../features/app_config/data/repositories/app_config_repository_impl.dart';
+import '../../features/app_config/data/repositories/first_launch_repository_impl.dart';
 import '../../features/app_config/domain/repositories/app_config_repository.dart';
+import '../../features/app_config/domain/repositories/first_launch_repository.dart';
+import '../../features/app_config/domain/usecases/check_first_launch.dart';
 import '../../features/app_config/domain/usecases/get_app_config.dart';
+import '../../features/app_config/domain/usecases/mark_first_launch_done.dart';
 import '../../features/app_config/presentation/bloc/app_config_bloc.dart';
+import '../../features/app_config/presentation/bloc/splash_bloc.dart';
+import '../../features/app_config/presentation/bloc/welcome_bloc.dart';
 import '../../features/connectivity/data/data_sources/connectivity_data_source.dart';
 import '../../features/connectivity/data/repositories/connectivity_repository_impl.dart';
 import '../../features/connectivity/domain/repositories/connectivity_repository.dart';
@@ -20,6 +27,7 @@ final sl = GetIt.instance;
 
 void configureDependencies() {
   sl
+    ..registerSingletonAsync<PackageInfo>(() => PackageInfo.fromPlatform())
     ..registerLazySingleton<FirestoreProvider>(FirestoreProvider.new)
     ..registerLazySingleton<SharedPreferencesAsync>(SharedPreferencesAsync.new)
     ..registerLazySingleton<LocalStorage>(() => LocalStorage(sl()))
@@ -32,7 +40,14 @@ void configureDependencies() {
     ..registerLazySingleton<AppConfigRepository>(
       () => AppConfigRepositoryImpl(sl()),
     )
+    ..registerLazySingleton<FirstLaunchRepository>(
+      () => FirstLaunchRepositoryImpl(sl()),
+    )
     ..registerLazySingleton<GetAppConfig>(() => GetAppConfig(sl()))
+    ..registerLazySingleton<CheckFirstLaunch>(() => CheckFirstLaunch(sl()))
+    ..registerLazySingleton<MarkFirstLaunchDone>(
+      () => MarkFirstLaunchDone(sl()),
+    )
     ..registerLazySingleton<AppConfigBloc>(() => AppConfigBloc(sl()))
     ..registerLazySingleton<ConnectivityDataSource>(
       () => ConnectivityDataSource(Connectivity()),
@@ -45,5 +60,11 @@ void configureDependencies() {
     )
     ..registerLazySingleton<ConnectivityBloc>(
       () => ConnectivityBloc(sl()),
+    )
+    ..registerFactory<SplashBloc>(
+      () => SplashBloc(sl<AppConfigBloc>(), sl<CheckFirstLaunch>(), sl()),
+    )
+    ..registerFactory<WelcomeBloc>(
+      () => WelcomeBloc(sl<MarkFirstLaunchDone>()),
     );
 }
diff --git a/lib/features/app_config/data/repositories/first_launch_repository_impl.dart b/lib/features/app_config/data/repositories/first_launch_repository_impl.dart
new file mode 100644
index 0000000..36aa476
--- /dev/null
+++ b/lib/features/app_config/data/repositories/first_launch_repository_impl.dart
@@ -0,0 +1,30 @@
+import '../../../../core/error/exceptions.dart';
+import '../../../../core/error/failure.dart';
+import '../../../../core/result/api_result.dart';
+import '../../domain/repositories/first_launch_repository.dart';
+import '../data_sources/first_launch_local_data_source.dart';
+
+class FirstLaunchRepositoryImpl implements FirstLaunchRepository {
+  FirstLaunchRepositoryImpl(this._dataSource);
+
+  final FirstLaunchLocalDataSource _dataSource;
+
+  @override
+  Future<ApiResult<bool>> isFirstLaunch() async {
+    try {
+      return ApiSuccess(await _dataSource.isFirstLaunch());
+    } on CacheException {
+      return const ApiFailure(CacheFailure());
+    }
+  }
+
+  @override
+  Future<ApiResult<void>> markFirstLaunchDone() async {
+    try {
+      await _dataSource.markFirstLaunchDone();
+      return const ApiSuccess(null);
+    } on CacheException {
+      return const ApiFailure(CacheFailure());
+    }
+  }
+}
diff --git a/lib/features/app_config/domain/repositories/first_launch_repository.dart b/lib/features/app_config/domain/repositories/first_launch_repository.dart
new file mode 100644
index 0000000..20822d9
--- /dev/null
+++ b/lib/features/app_config/domain/repositories/first_launch_repository.dart
@@ -0,0 +1,6 @@
+import '../../../../core/result/api_result.dart';
+
+abstract interface class FirstLaunchRepository {
+  Future<ApiResult<bool>> isFirstLaunch();
+  Future<ApiResult<void>> markFirstLaunchDone();
+}
diff --git a/lib/features/app_config/domain/usecases/check_first_launch.dart b/lib/features/app_config/domain/usecases/check_first_launch.dart
new file mode 100644
index 0000000..e43794d
--- /dev/null
+++ b/lib/features/app_config/domain/usecases/check_first_launch.dart
@@ -0,0 +1,13 @@
+import '../../../../core/result/api_result.dart';
+import '../../../../core/usecase/usecase.dart';
+import '../repositories/first_launch_repository.dart';
+
+class CheckFirstLaunch implements UseCase<bool, NoParams> {
+  CheckFirstLaunch(this._repository);
+
+  final FirstLaunchRepository _repository;
+
+  @override
+  Future<ApiResult<bool>> call(NoParams params) =>
+      _repository.isFirstLaunch();
+}
diff --git a/lib/features/app_config/domain/usecases/mark_first_launch_done.dart b/lib/features/app_config/domain/usecases/mark_first_launch_done.dart
new file mode 100644
index 0000000..6a23124
--- /dev/null
+++ b/lib/features/app_config/domain/usecases/mark_first_launch_done.dart
@@ -0,0 +1,13 @@
+import '../../../../core/result/api_result.dart';
+import '../../../../core/usecase/usecase.dart';
+import '../repositories/first_launch_repository.dart';
+
+class MarkFirstLaunchDone implements UseCase<void, NoParams> {
+  MarkFirstLaunchDone(this._repository);
+
+  final FirstLaunchRepository _repository;
+
+  @override
+  Future<ApiResult<void>> call(NoParams params) =>
+      _repository.markFirstLaunchDone();
+}
diff --git a/lib/features/app_config/domain/utils/version_compare.dart b/lib/features/app_config/domain/utils/version_compare.dart
index 61a8c2b..36511cd 100644
--- a/lib/features/app_config/domain/utils/version_compare.dart
+++ b/lib/features/app_config/domain/utils/version_compare.dart
@@ -1,8 +1,11 @@
 int compareVersions(String a, String b) {
   final aParts = a.split('.').map(int.parse).toList();
   final bParts = b.split('.').map(int.parse).toList();
-  for (var i = 0; i < 3; i++) {
-    final diff = aParts[i] - bParts[i];
+  final length = aParts.length > bParts.length ? aParts.length : bParts.length;
+  for (var i = 0; i < length; i++) {
+    final aPart = i < aParts.length ? aParts[i] : 0;
+    final bPart = i < bParts.length ? bParts[i] : 0;
+    final diff = aPart - bPart;
     if (diff != 0) return diff;
   }
   return 0;
diff --git a/lib/features/app_config/presentation/bloc/splash_bloc.dart b/lib/features/app_config/presentation/bloc/splash_bloc.dart
index b12bcc9..9b1a7f2 100644
--- a/lib/features/app_config/presentation/bloc/splash_bloc.dart
+++ b/lib/features/app_config/presentation/bloc/splash_bloc.dart
@@ -3,7 +3,9 @@ import 'package:equatable/equatable.dart';
 import 'package:flutter_bloc/flutter_bloc.dart';
 import 'package:package_info_plus/package_info_plus.dart';
 
-import '../../data/data_sources/first_launch_local_data_source.dart';
+import '../../../../core/result/api_result.dart';
+import '../../../../core/usecase/usecase.dart';
+import '../../domain/usecases/check_first_launch.dart';
 import '../../domain/utils/version_compare.dart';
 import 'app_config_bloc.dart';
 
@@ -13,7 +15,7 @@ part 'splash_state.dart';
 class SplashBloc extends Bloc<SplashEvent, SplashState> {
   SplashBloc(
     this._appConfigBloc,
-    this._firstLaunchDataSource,
+    this._checkFirstLaunch,
     this._packageInfo,
   ) : super(const SplashLoading()) {
     on<StartSplash>(_onStartSplash, transformer: droppable());
@@ -21,7 +23,7 @@ class SplashBloc extends Bloc<SplashEvent, SplashState> {
   }
 
   final AppConfigBloc _appConfigBloc;
-  final FirstLaunchLocalDataSource _firstLaunchDataSource;
+  final CheckFirstLaunch _checkFirstLaunch;
   final PackageInfo _packageInfo;
 
   Future<void> _onDismissOptionalUpdate(
@@ -38,8 +40,9 @@ class SplashBloc extends Bloc<SplashEvent, SplashState> {
       emit(const SplashNavigate(SplashRoute.maintenance));
       return;
     }
-    final isFirst = await _firstLaunchDataSource.isFirstLaunch();
-    emit(SplashNavigate(isFirst ? SplashRoute.welcome : SplashRoute.home));
+    emit(SplashNavigate(await _isFirstLaunch()
+        ? SplashRoute.welcome
+        : SplashRoute.home));
   }
 
   Future<void> _onStartSplash(
@@ -78,7 +81,16 @@ class SplashBloc extends Bloc<SplashEvent, SplashState> {
       return;
     }
 
-    final isFirst = await _firstLaunchDataSource.isFirstLaunch();
-    emit(SplashNavigate(isFirst ? SplashRoute.welcome : SplashRoute.home));
+    emit(SplashNavigate(await _isFirstLaunch()
+        ? SplashRoute.welcome
+        : SplashRoute.home));
+  }
+
+  Future<bool> _isFirstLaunch() async {
+    final result = await _checkFirstLaunch(const NoParams());
+    return switch (result) {
+      ApiSuccess(:final data) => data,
+      ApiFailure() => false,
+    };
   }
 }
diff --git a/lib/features/app_config/presentation/bloc/splash_state.dart b/lib/features/app_config/presentation/bloc/splash_state.dart
new file mode 100644
index 0000000..70cb774
--- /dev/null
+++ b/lib/features/app_config/presentation/bloc/splash_state.dart
@@ -0,0 +1,23 @@
+part of 'splash_bloc.dart';
+
+enum SplashRoute { forceUpdate, optionalUpdate, maintenance, welcome, home }
+
+sealed class SplashState extends Equatable {
+  const SplashState();
+
+  @override
+  List<Object?> get props => [];
+}
+
+final class SplashLoading extends SplashState {
+  const SplashLoading();
+}
+
+final class SplashNavigate extends SplashState {
+  const SplashNavigate(this.route);
+
+  final SplashRoute route;
+
+  @override
+  List<Object?> get props => [route];
+}
diff --git a/lib/features/app_config/presentation/bloc/welcome_bloc.dart b/lib/features/app_config/presentation/bloc/welcome_bloc.dart
new file mode 100644
index 0000000..2a3fb24
--- /dev/null
+++ b/lib/features/app_config/presentation/bloc/welcome_bloc.dart
@@ -0,0 +1,22 @@
+import 'package:bloc_concurrency/bloc_concurrency.dart';
+import 'package:equatable/equatable.dart';
+import 'package:flutter_bloc/flutter_bloc.dart';
+
+import '../../../../core/usecase/usecase.dart';
+import '../../domain/usecases/mark_first_launch_done.dart';
+
+part 'welcome_event.dart';
+part 'welcome_state.dart';
+
+class WelcomeBloc extends Bloc<WelcomeEvent, WelcomeState> {
+  WelcomeBloc(this._markFirstLaunchDone) : super(const WelcomeInitial()) {
+    on<StartApp>(_onStartApp, transformer: droppable());
+  }
+
+  final MarkFirstLaunchDone _markFirstLaunchDone;
+
+  Future<void> _onStartApp(StartApp event, Emitter<WelcomeState> emit) async {
+    await _markFirstLaunchDone(const NoParams());
+    emit(const WelcomeNavigateHome());
+  }
+}
diff --git a/lib/features/app_config/presentation/bloc/welcome_event.dart b/lib/features/app_config/presentation/bloc/welcome_event.dart
new file mode 100644
index 0000000..12b1935
--- /dev/null
+++ b/lib/features/app_config/presentation/bloc/welcome_event.dart
@@ -0,0 +1,12 @@
+part of 'welcome_bloc.dart';
+
+sealed class WelcomeEvent extends Equatable {
+  const WelcomeEvent();
+
+  @override
+  List<Object?> get props => [];
+}
+
+final class StartApp extends WelcomeEvent {
+  const StartApp();
+}
diff --git a/lib/features/app_config/presentation/bloc/welcome_state.dart b/lib/features/app_config/presentation/bloc/welcome_state.dart
new file mode 100644
index 0000000..e00a472
--- /dev/null
+++ b/lib/features/app_config/presentation/bloc/welcome_state.dart
@@ -0,0 +1,16 @@
+part of 'welcome_bloc.dart';
+
+sealed class WelcomeState extends Equatable {
+  const WelcomeState();
+
+  @override
+  List<Object?> get props => [];
+}
+
+final class WelcomeInitial extends WelcomeState {
+  const WelcomeInitial();
+}
+
+final class WelcomeNavigateHome extends WelcomeState {
+  const WelcomeNavigateHome();
+}
diff --git a/lib/features/app_config/presentation/pages/splash_page.dart b/lib/features/app_config/presentation/pages/splash_page.dart
index 8c418ad..4c1ed54 100644
--- a/lib/features/app_config/presentation/pages/splash_page.dart
+++ b/lib/features/app_config/presentation/pages/splash_page.dart
@@ -59,7 +59,7 @@ class _SplashPageState extends State<SplashPage> {
 
   Future<void> _showOptionalUpdateDialog(BuildContext context) async {
     final l10n = AppLocalizations.of(context);
-    final confirmed = await showHikaDialog(
+    await showHikaDialog(
       context,
       title: l10n.optionalUpdateTitle,
       message: l10n.optionalUpdateMessage,
@@ -67,8 +67,6 @@ class _SplashPageState extends State<SplashPage> {
       cancelLabel: l10n.optionalUpdateLater,
     );
     if (!context.mounted) return;
-    if (!confirmed) {
-      context.read<SplashBloc>().add(const DismissOptionalUpdate());
-    }
+    context.read<SplashBloc>().add(const DismissOptionalUpdate());
   }
 }
diff --git a/lib/features/app_config/presentation/pages/welcome_page.dart b/lib/features/app_config/presentation/pages/welcome_page.dart
new file mode 100644
index 0000000..106caf8
--- /dev/null
+++ b/lib/features/app_config/presentation/pages/welcome_page.dart
@@ -0,0 +1,63 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_bloc/flutter_bloc.dart';
+import 'package:go_router/go_router.dart';
+
+import '../../../../core/l10n/generated/app_localizations.dart';
+import '../../../../core/router/app_routes.dart';
+import '../../../../core/theme/hika_spacing.dart';
+import '../../../../core/theme/theme_context.dart';
+import '../../../../core/widgets/hika_button.dart';
+import '../../../../core/widgets/hika_logo.dart';
+import '../bloc/welcome_bloc.dart';
+
+class WelcomePage extends StatelessWidget {
+  const WelcomePage({super.key});
+
+  @override
+  Widget build(BuildContext context) {
+    final l10n = AppLocalizations.of(context);
+    return BlocListener<WelcomeBloc, WelcomeState>(
+      listener: (context, state) {
+        if (state is WelcomeNavigateHome) {
+          context.go(AppRoutes.home);
+        }
+      },
+      child: Scaffold(
+        backgroundColor: context.colors.background,
+        body: SafeArea(
+          child: Padding(
+            padding: const EdgeInsets.symmetric(
+              horizontal: HikaSpacing.screenMargin,
+            ),
+            child: Column(
+              crossAxisAlignment: CrossAxisAlignment.stretch,
+              children: [
+                const Spacer(),
+                const Center(child: HikaLogo(width: 120)),
+                const SizedBox(height: HikaSpacing.xl),
+                Text(
+                  l10n.welcomeTitle,
+                  style: context.textStyles.h1,
+                  textAlign: TextAlign.center,
+                ),
+                const SizedBox(height: HikaSpacing.sm),
+                Text(
+                  l10n.welcomeSubtitle,
+                  style: context.textStyles.body,
+                  textAlign: TextAlign.center,
+                ),
+                const Spacer(),
+                HikaButton.primary(
+                  label: l10n.welcomeStart,
+                  onPressed: () =>
+                      context.read<WelcomeBloc>().add(const StartApp()),
+                ),
+                const SizedBox(height: HikaSpacing.lg),
+              ],
+            ),
+          ),
+        ),
+      ),
+    );
+  }
+}
diff --git a/test/core/di/injection_test.dart b/test/core/di/injection_test.dart
index 51480a3..5e986ef 100644
--- a/test/core/di/injection_test.dart
+++ b/test/core/di/injection_test.dart
@@ -1,13 +1,23 @@
 import 'package:flutter_test/flutter_test.dart';
 import 'package:hika_app/core/di/injection.dart';
 import 'package:hika_app/core/storage/local_storage.dart';
+import 'package:package_info_plus/package_info_plus.dart';
 import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
 import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
 
 void main() {
+  TestWidgetsFlutterBinding.ensureInitialized();
+
   setUp(() {
     SharedPreferencesAsyncPlatform.instance =
         InMemorySharedPreferencesAsync.empty();
+    PackageInfo.setMockInitialValues(
+      appName: 'hika',
+      packageName: 'com.hika.app.dev',
+      version: '1.0.0',
+      buildNumber: '1',
+      buildSignature: '',
+    );
   });
 
   tearDown(() => sl.reset());
@@ -15,8 +25,9 @@ void main() {
   group('configureDependencies', () {
     test(
       'should return the same LocalStorage instance when resolved twice',
-      () {
+      () async {
         configureDependencies();
+        await sl.allReady();
 
         expect(sl<LocalStorage>(), same(sl<LocalStorage>()));
       },
diff --git a/test/features/app_config/data/repositories/first_launch_repository_impl_test.dart b/test/features/app_config/data/repositories/first_launch_repository_impl_test.dart
new file mode 100644
index 0000000..eb5bbce
--- /dev/null
+++ b/test/features/app_config/data/repositories/first_launch_repository_impl_test.dart
@@ -0,0 +1,75 @@
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/error/exceptions.dart';
+import 'package:hika_app/core/error/failure.dart';
+import 'package:hika_app/core/result/api_result.dart';
+import 'package:hika_app/features/app_config/data/data_sources/first_launch_local_data_source.dart';
+import 'package:hika_app/features/app_config/data/repositories/first_launch_repository_impl.dart';
+import 'package:mocktail/mocktail.dart';
+
+class MockFirstLaunchLocalDataSource extends Mock
+    implements FirstLaunchLocalDataSource {}
+
+void main() {
+  late MockFirstLaunchLocalDataSource mockDataSource;
+  late FirstLaunchRepositoryImpl repository;
+
+  setUp(() {
+    mockDataSource = MockFirstLaunchLocalDataSource();
+    repository = FirstLaunchRepositoryImpl(mockDataSource);
+  });
+
+  group('FirstLaunchRepositoryImpl', () {
+    group('isFirstLaunch', () {
+      test('should return ApiSuccess(true) when data source returns true',
+          () async {
+        when(() => mockDataSource.isFirstLaunch())
+            .thenAnswer((_) async => true);
+
+        final result = await repository.isFirstLaunch();
+
+        expect(result, const ApiSuccess(true));
+      });
+
+      test('should return ApiSuccess(false) when data source returns false',
+          () async {
+        when(() => mockDataSource.isFirstLaunch())
+            .thenAnswer((_) async => false);
+
+        final result = await repository.isFirstLaunch();
+
+        expect(result, const ApiSuccess(false));
+      });
+
+      test('should return ApiFailure(CacheFailure) when data source throws',
+          () async {
+        when(() => mockDataSource.isFirstLaunch())
+            .thenThrow(const CacheException('disk error'));
+
+        final result = await repository.isFirstLaunch();
+
+        expect(result, const ApiFailure<bool>(CacheFailure()));
+      });
+    });
+
+    group('markFirstLaunchDone', () {
+      test('should return ApiSuccess when data source succeeds', () async {
+        when(() => mockDataSource.markFirstLaunchDone())
+            .thenAnswer((_) async {});
+
+        final result = await repository.markFirstLaunchDone();
+
+        expect(result, isA<ApiSuccess<void>>());
+      });
+
+      test('should return ApiFailure(CacheFailure) when data source throws',
+          () async {
+        when(() => mockDataSource.markFirstLaunchDone())
+            .thenThrow(const CacheException('disk error'));
+
+        final result = await repository.markFirstLaunchDone();
+
+        expect(result, const ApiFailure<void>(CacheFailure()));
+      });
+    });
+  });
+}
diff --git a/test/features/app_config/domain/usecases/check_first_launch_test.dart b/test/features/app_config/domain/usecases/check_first_launch_test.dart
new file mode 100644
index 0000000..e81f3f5
--- /dev/null
+++ b/test/features/app_config/domain/usecases/check_first_launch_test.dart
@@ -0,0 +1,41 @@
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/error/failure.dart';
+import 'package:hika_app/core/result/api_result.dart';
+import 'package:hika_app/core/usecase/usecase.dart';
+import 'package:hika_app/features/app_config/domain/repositories/first_launch_repository.dart';
+import 'package:hika_app/features/app_config/domain/usecases/check_first_launch.dart';
+import 'package:mocktail/mocktail.dart';
+
+class MockFirstLaunchRepository extends Mock
+    implements FirstLaunchRepository {}
+
+void main() {
+  late MockFirstLaunchRepository mockRepository;
+  late CheckFirstLaunch useCase;
+
+  setUp(() {
+    mockRepository = MockFirstLaunchRepository();
+    useCase = CheckFirstLaunch(mockRepository);
+  });
+
+  group('CheckFirstLaunch', () {
+    test('should return ApiSuccess(true) from repository', () async {
+      when(() => mockRepository.isFirstLaunch())
+          .thenAnswer((_) async => const ApiSuccess(true));
+
+      final result = await useCase(const NoParams());
+
+      expect(result, const ApiSuccess(true));
+      verify(() => mockRepository.isFirstLaunch()).called(1);
+    });
+
+    test('should return ApiFailure from repository', () async {
+      when(() => mockRepository.isFirstLaunch())
+          .thenAnswer((_) async => const ApiFailure(CacheFailure()));
+
+      final result = await useCase(const NoParams());
+
+      expect(result, const ApiFailure<bool>(CacheFailure()));
+    });
+  });
+}
diff --git a/test/features/app_config/domain/usecases/mark_first_launch_done_test.dart b/test/features/app_config/domain/usecases/mark_first_launch_done_test.dart
new file mode 100644
index 0000000..8ff148b
--- /dev/null
+++ b/test/features/app_config/domain/usecases/mark_first_launch_done_test.dart
@@ -0,0 +1,41 @@
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/error/failure.dart';
+import 'package:hika_app/core/result/api_result.dart';
+import 'package:hika_app/core/usecase/usecase.dart';
+import 'package:hika_app/features/app_config/domain/repositories/first_launch_repository.dart';
+import 'package:hika_app/features/app_config/domain/usecases/mark_first_launch_done.dart';
+import 'package:mocktail/mocktail.dart';
+
+class MockFirstLaunchRepository extends Mock
+    implements FirstLaunchRepository {}
+
+void main() {
+  late MockFirstLaunchRepository mockRepository;
+  late MarkFirstLaunchDone useCase;
+
+  setUp(() {
+    mockRepository = MockFirstLaunchRepository();
+    useCase = MarkFirstLaunchDone(mockRepository);
+  });
+
+  group('MarkFirstLaunchDone', () {
+    test('should return ApiSuccess from repository', () async {
+      when(() => mockRepository.markFirstLaunchDone())
+          .thenAnswer((_) async => const ApiSuccess(null));
+
+      final result = await useCase(const NoParams());
+
+      expect(result, isA<ApiSuccess<void>>());
+      verify(() => mockRepository.markFirstLaunchDone()).called(1);
+    });
+
+    test('should return ApiFailure from repository', () async {
+      when(() => mockRepository.markFirstLaunchDone())
+          .thenAnswer((_) async => const ApiFailure(CacheFailure()));
+
+      final result = await useCase(const NoParams());
+
+      expect(result, const ApiFailure<void>(CacheFailure()));
+    });
+  });
+}
diff --git a/test/features/app_config/domain/utils/version_compare_test.dart b/test/features/app_config/domain/utils/version_compare_test.dart
index 82e999b..1f17b15 100644
--- a/test/features/app_config/domain/utils/version_compare_test.dart
+++ b/test/features/app_config/domain/utils/version_compare_test.dart
@@ -24,5 +24,17 @@ void main() {
       expect(compareVersions('1.2.3', '1.2.4'), isNegative);
       expect(compareVersions('1.2.5', '1.2.4'), isPositive);
     });
+
+    test('should handle fewer than 3 segments by padding with zero', () {
+      expect(compareVersions('2', '2.0.0'), 0);
+      expect(compareVersions('1.2', '1.2.0'), 0);
+      expect(compareVersions('2', '1.9.9'), isPositive);
+      expect(compareVersions('1', '2'), isNegative);
+    });
+
+    test('should handle more than 3 segments', () {
+      expect(compareVersions('1.0.0.1', '1.0.0.0'), isPositive);
+      expect(compareVersions('1.0.0', '1.0.0.1'), isNegative);
+    });
   });
 }
diff --git a/test/features/app_config/presentation/bloc/splash_bloc_test.dart b/test/features/app_config/presentation/bloc/splash_bloc_test.dart
index 8c0900a..16d9734 100644
--- a/test/features/app_config/presentation/bloc/splash_bloc_test.dart
+++ b/test/features/app_config/presentation/bloc/splash_bloc_test.dart
@@ -1,7 +1,10 @@
 import 'package:bloc_test/bloc_test.dart';
 import 'package:flutter_test/flutter_test.dart';
-import 'package:hika_app/features/app_config/data/data_sources/first_launch_local_data_source.dart';
+import 'package:hika_app/core/error/failure.dart';
+import 'package:hika_app/core/result/api_result.dart';
+import 'package:hika_app/core/usecase/usecase.dart';
 import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
+import 'package:hika_app/features/app_config/domain/usecases/check_first_launch.dart';
 import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
 import 'package:hika_app/features/app_config/presentation/bloc/splash_bloc.dart';
 import 'package:mocktail/mocktail.dart';
@@ -10,12 +13,11 @@ import 'package:package_info_plus/package_info_plus.dart';
 class MockAppConfigBloc extends MockBloc<AppConfigEvent, AppConfigState>
     implements AppConfigBloc {}
 
-class MockFirstLaunchLocalDataSource extends Mock
-    implements FirstLaunchLocalDataSource {}
+class MockCheckFirstLaunch extends Mock implements CheckFirstLaunch {}
 
 void main() {
   late MockAppConfigBloc mockAppConfigBloc;
-  late MockFirstLaunchLocalDataSource mockFirstLaunchDataSource;
+  late MockCheckFirstLaunch mockCheckFirstLaunch;
 
   AppConfig makeConfig({
     String min = '1.0.0',
@@ -37,18 +39,22 @@ void main() {
 
   SplashBloc buildBloc(String version) => SplashBloc(
         mockAppConfigBloc,
-        mockFirstLaunchDataSource,
+        mockCheckFirstLaunch,
         makePackageInfo(version),
       );
 
+  setUpAll(() {
+    registerFallbackValue(const NoParams());
+  });
+
   setUp(() {
     mockAppConfigBloc = MockAppConfigBloc();
-    mockFirstLaunchDataSource = MockFirstLaunchLocalDataSource();
+    mockCheckFirstLaunch = MockCheckFirstLaunch();
     when(() => mockAppConfigBloc.state).thenReturn(
       AppConfigLoaded(makeConfig()),
     );
-    when(() => mockFirstLaunchDataSource.isFirstLaunch())
-        .thenAnswer((_) async => false);
+    when(() => mockCheckFirstLaunch(any()))
+        .thenAnswer((_) async => const ApiSuccess(false));
   });
 
   group('SplashBloc', () {
@@ -89,8 +95,8 @@ void main() {
 
       blocTest<SplashBloc, SplashState>(
         'should navigate to welcome when first launch',
-        setUp: () => when(() => mockFirstLaunchDataSource.isFirstLaunch())
-            .thenAnswer((_) async => true),
+        setUp: () => when(() => mockCheckFirstLaunch(any()))
+            .thenAnswer((_) async => const ApiSuccess(true)),
         build: () => buildBloc('3.0.0'),
         act: (bloc) => bloc.add(const StartSplash()),
         expect: () => [const SplashNavigate(SplashRoute.welcome)],
@@ -112,6 +118,15 @@ void main() {
         act: (bloc) => bloc.add(const StartSplash()),
         expect: () => [const SplashNavigate(SplashRoute.forceUpdate)],
       );
+
+      blocTest<SplashBloc, SplashState>(
+        'should navigate to home when first launch check fails',
+        setUp: () => when(() => mockCheckFirstLaunch(any()))
+            .thenAnswer((_) async => const ApiFailure(CacheFailure())),
+        build: () => buildBloc('3.0.0'),
+        act: (bloc) => bloc.add(const StartSplash()),
+        expect: () => [const SplashNavigate(SplashRoute.home)],
+      );
     });
 
     group('DismissOptionalUpdate', () {
@@ -134,13 +149,21 @@ void main() {
 
       blocTest<SplashBloc, SplashState>(
         'should navigate to welcome when dismissed and first launch',
-        setUp: () => when(
-          () => mockFirstLaunchDataSource.isFirstLaunch(),
-        ).thenAnswer((_) async => true),
+        setUp: () => when(() => mockCheckFirstLaunch(any()))
+            .thenAnswer((_) async => const ApiSuccess(true)),
         build: () => buildBloc('2.0.0'),
         act: (bloc) => bloc.add(const DismissOptionalUpdate()),
         expect: () => [const SplashNavigate(SplashRoute.welcome)],
       );
+
+      blocTest<SplashBloc, SplashState>(
+        'should navigate to home when dismissed and first launch check fails',
+        setUp: () => when(() => mockCheckFirstLaunch(any()))
+            .thenAnswer((_) async => const ApiFailure(CacheFailure())),
+        build: () => buildBloc('2.0.0'),
+        act: (bloc) => bloc.add(const DismissOptionalUpdate()),
+        expect: () => [const SplashNavigate(SplashRoute.home)],
+      );
     });
   });
 }
diff --git a/test/features/app_config/presentation/pages/splash_page_test.dart b/test/features/app_config/presentation/pages/splash_page_test.dart
index 13cca91..e8da0a8 100644
--- a/test/features/app_config/presentation/pages/splash_page_test.dart
+++ b/test/features/app_config/presentation/pages/splash_page_test.dart
@@ -164,10 +164,14 @@ void main() {
         );
       });
 
-      testWidgets('should dismiss dialog without navigating when confirmed',
+      testWidgets('should dispatch DismissOptionalUpdate when confirmed',
           (tester) async {
         final bloc = _MockStreamSplashBloc();
         addTearDown(bloc.close);
+        when(() => bloc.add(const DismissOptionalUpdate())).thenAnswer((_) {
+          bloc.emitState(const SplashNavigate(SplashRoute.home));
+        });
+
         final router = await _pump(tester, bloc);
 
         bloc.emitState(const SplashNavigate(SplashRoute.optionalUpdate));
@@ -176,10 +180,10 @@ void main() {
         await tester.tap(find.byType(HikaButton).first);
         await tester.pumpAndSettle();
 
-        expect(find.byType(Dialog), findsNothing);
+        verify(() => bloc.add(const DismissOptionalUpdate())).called(1);
         expect(
           router.routeInformationProvider.value.uri.path,
-          AppRoutes.splash,
+          AppRoutes.home,
         );
       });
     });
diff --git a/test/features/app_config/presentation/pages/welcome_page_test.dart b/test/features/app_config/presentation/pages/welcome_page_test.dart
new file mode 100644
index 0000000..c754e49
--- /dev/null
+++ b/test/features/app_config/presentation/pages/welcome_page_test.dart
@@ -0,0 +1,101 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_bloc/flutter_bloc.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:go_router/go_router.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/router/app_routes.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_button.dart';
+import 'package:hika_app/core/widgets/hika_logo.dart';
+import 'package:hika_app/features/app_config/presentation/bloc/welcome_bloc.dart';
+import 'package:hika_app/features/app_config/presentation/pages/welcome_page.dart';
+import 'package:mocktail/mocktail.dart';
+
+class _MockWelcomeBloc extends Mock implements WelcomeBloc {
+  _MockWelcomeBloc(this._state);
+
+  final WelcomeState _state;
+
+  @override
+  WelcomeState get state => _state;
+
+  @override
+  Stream<WelcomeState> get stream => Stream.value(_state);
+
+  @override
+  Future<void> close() async {}
+}
+
+GoRouter _buildRouter(_MockWelcomeBloc bloc) {
+  return GoRouter(
+    initialLocation: AppRoutes.welcome,
+    routes: [
+      GoRoute(
+        path: AppRoutes.welcome,
+        builder: (context, state) => BlocProvider<WelcomeBloc>.value(
+          value: bloc,
+          child: const WelcomePage(),
+        ),
+      ),
+      GoRoute(
+        path: AppRoutes.home,
+        builder: (context, state) => const Scaffold(key: Key('home')),
+      ),
+    ],
+  );
+}
+
+Future<GoRouter> _pump(WidgetTester tester, _MockWelcomeBloc bloc) async {
+  final router = _buildRouter(bloc);
+  addTearDown(router.dispose);
+  await tester.pumpWidget(
+    MaterialApp.router(
+      locale: const Locale('ar'),
+      localizationsDelegates: AppLocalizations.localizationsDelegates,
+      supportedLocales: AppLocalizations.supportedLocales,
+      theme: HikaTheme.light(),
+      routerConfig: router,
+    ),
+  );
+  await tester.pumpAndSettle();
+  return router;
+}
+
+void main() {
+  setUpAll(() {
+    registerFallbackValue(const StartApp());
+  });
+
+  group('WelcomePage', () {
+    testWidgets('should show branding text and start button', (tester) async {
+      final bloc = _MockWelcomeBloc(const WelcomeInitial());
+      await _pump(tester, bloc);
+
+      expect(find.byType(HikaLogo), findsOneWidget);
+      expect(find.byType(HikaButton), findsOneWidget);
+    });
+
+    testWidgets('should navigate to home when WelcomeBloc emits home',
+        (tester) async {
+      final bloc = _MockWelcomeBloc(const WelcomeNavigateHome());
+      final router = await _pump(tester, bloc);
+
+      expect(
+        router.routeInformationProvider.value.uri.path,
+        AppRoutes.home,
+      );
+    });
+
+    testWidgets('should mark first launch done when start tapped',
+        (tester) async {
+      final bloc = _MockWelcomeBloc(const WelcomeInitial());
+      when(() => bloc.add(any())).thenReturn(null);
+      await _pump(tester, bloc);
+
+      await tester.tap(find.byType(HikaButton));
+      await tester.pump();
+
+      verify(() => bloc.add(const StartApp())).called(1);
+    });
+  });
+}
```
