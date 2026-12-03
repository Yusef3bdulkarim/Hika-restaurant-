# app_shell-04-03 — SplashBloc

## Problem
- نحتاج Bloc يقرر إيه اللي يحصل بعد الـ splash: force update، optional update، maintenance، أول مرة، أو home

## Assumptions
- `AppConfigBloc` هو singleton في الـ DI — SplashBloc بيقرأ state بتاعته مباشرة
- لو config فشل (AppConfigError) → graceful degradation لـ home (مش مذكور في الـ plan، افتراض معقول)
- `PackageInfo` registered كـ `registerSingletonAsync` لأنه async init — `bootstrap` بيعمل `await sl.allReady()` قبل runApp

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `SplashBloc` بيعتمد على `FirstLaunchLocalDataSource` مباشرة (data layer) | إنشاء use case + repository للـ first launch | الـ plan approved الـ shortcut دا — 1 boolean flag مش محتاج abstraction | بيخرق قاعدة presentation → domain → data؛ لو الـ feature اتعقدت هنحتاج نعمل refactor |
| Positional parameters في constructor | Named parameters (`required AppConfigBloc appConfigBloc`) | Named params بتترك `prefer_initializing_formals` lint لأن الـ field اسمه `_appConfigBloc` والـ param اسمه `appConfigBloc` ومش نفس الاسم | Positional أقل readable في الـ DI wiring (`sl(), sl(), sl()`) |
| `emit.forEach(...take(1))` للـ wait على config stream | `await stream.firstWhere(...)` بدون emit | `emit.forEach` هو الـ idiomatic bloc pattern — بيتعامل مع bloc lifecycle صح | `.take(1)` ضروري عشان `forEach` متفضلش blocked على stream مفتوحة |
| `registerSingletonAsync` + `await sl.allReady()` | init في bootstrap وpass كـ parameter | يخلي bootstrap clean وما يغيرش signature الـ function | الـ async سجلتاشن بتأخر الـ app start (وقت صغير) |

## Thinking steps
1. قرأت plan task 03: SplashBloc بيستلم AppConfigBloc + FirstLaunchLocalDataSource + PackageInfo
2. اتأكدت إن `PackageInfo` عنده public constructor — أسهل في الـ testing
3. صممت الـ flow: config loaded؟ → check → version gates → maintenance → first launch
4. لقيت مشكلة في انتظار الـ stream: `emit.forEach` بيفضل shining blocking → حليتها بـ `.take(1)`
5. اكتشفت إن `injection_test.dart` بتفشل لأن `PackageInfo.fromPlatform()` بيتبهدل أثناء registration قبل initializing Flutter bindings → حليتها بـ `setMockInitialValues` في setUp

## Files
- `lib/features/app_config/presentation/bloc/splash_bloc.dart` — الـ Bloc + parts
- `lib/features/app_config/presentation/bloc/splash_event.dart` — `StartSplash`
- `lib/features/app_config/presentation/bloc/splash_state.dart` — `SplashLoading`, `SplashNavigate`, `SplashRoute`
- `lib/core/di/injection.dart` — `PackageInfo` async singleton + `SplashBloc` factory
- `lib/bootstrap.dart` — `await sl.allReady()` بعد configureDependencies
- `test/features/app_config/presentation/bloc/splash_bloc_test.dart` — 7 tests
- `test/core/di/injection_test.dart` — fixed: Flutter bindings + PackageInfo mock values

## Principles & patterns
- **Sealed classes for events/states** — نفس pattern الـ AppConfigBloc — overkill في أبسط features اللي عندها state واحدة بس
- **droppable() transformer** — يحمي من تشغيل الـ flow أكثر من مرة لو StartSplash اتبعت بسرعة
- **emit.forEach + .take(1)** — الطريقة الصح في الـ bloc لـ "انتظر emission واحدة من stream خارجية"
- **registerSingletonAsync** — GetIt pattern للـ singletons اللي factory بتاعتها async
- **Graceful degradation** — لو config فشل، نروح home بدل ما نعلق

## Tests
- `initial state is SplashLoading` — يتأكد إن الـ bloc ما يعملش حاجة قبل StartSplash
- `forceUpdate when version below min` — أهم gate: appVersion < minSupportedVersion
- `optionalUpdate when below latest but above min` — الـ range المتوسطة `>= min && < latest`
- `maintenance when isUnderMaintenance is true` — gate الـ maintenance بيتشيك بعد الـ version
- `welcome when first launch` — أول مرة يفتح الـ app
- `home when not first launch and no gates` — الـ happy path العادي
- `forceUpdate before checking maintenance` — يتأكد من ترتيب الأولوية (force > maintenance)
- مش اتعمل test لـ config loading من stream: الـ tests في task 03 بتفترض config already loaded — الـ stream path هيتغطى في integration tests في task 07

## Quiz
1. ليه بنستخدم `.take(1)` مع `emit.forEach` بدل `.firstWhere`؟
2. إيه الفرق بين `registerFactory` و`registerLazySingleton` في GetIt وليه SplashBloc كـ factory؟
3. لو AppConfigBloc state كان `AppConfigLoading` وقت ما `StartSplash` وصل، إيه اللي بيحصل بالضبط في الـ Bloc؟
4. ليه `FirstLaunchLocalDataSource` بيتـ inject مباشرة في presentation layer رغم إن ده violation للـ architecture؟ إيه البديل؟
5. `PackageInfo.setMockInitialValues` بيخلي الـ singleton الـ cached يتبدل — إيه المشكلة اللي ممكن تحصل لو test A عمل setMockInitialValues وtest B اعتمد على الـ value الـ default؟

## Diff

````diff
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
index d7080e2..e5f2974 100644
--- a/lib/core/di/injection.dart
+++ b/lib/core/di/injection.dart
@@ -1,5 +1,6 @@
 import 'package:connectivity_plus/connectivity_plus.dart';
 import 'package:get_it/get_it.dart';
+import 'package:package_info_plus/package_info_plus.dart';
 import 'package:shared_preferences/shared_preferences.dart';
 
 import '../../features/app_config/data/data_sources/app_config_remote_data_source.dart';
@@ -8,6 +9,7 @@ import '../../features/app_config/data/repositories/app_config_repository_impl.
 import '../../features/app_config/domain/repositories/app_config_repository.dart';
 import '../../features/app_config/domain/usecases/get_app_config.dart';
 import '../../features/app_config/presentation/bloc/app_config_bloc.dart';
+import '../../features/app_config/presentation/bloc/splash_bloc.dart';
 import '../../features/connectivity/data/data_sources/connectivity_data_source.dart';
 import '../../features/connectivity/data/repositories/connectivity_repository_impl.dart';
 import '../../features/connectivity/domain/repositories/connectivity_repository.dart';
@@ -20,6 +22,7 @@ final sl = GetIt.instance;
 
 void configureDependencies() {
   sl
+    ..registerSingletonAsync<PackageInfo>(() => PackageInfo.fromPlatform())
     ..registerLazySingleton<FirestoreProvider>(FirestoreProvider.new)
     ..registerLazySingleton<SharedPreferencesAsync>(SharedPreferencesAsync.new)
@@ -45,5 +48,6 @@ void configureDependencies() {
     )
     ..registerLazySingleton<ConnectivityBloc>(
       () => ConnectivityBloc(sl()),
-    );
+    )
+    ..registerFactory<SplashBloc>(() => SplashBloc(sl(), sl(), sl()));
 }
diff --git a/lib/features/app_config/presentation/bloc/splash_bloc.dart b/lib/features/app_config/presentation/bloc/splash_bloc.dart
new file mode 100644
--- /dev/null
+++ b/lib/features/app_config/presentation/bloc/splash_bloc.dart
@@ -0,0 +1,65 @@
+import 'package:bloc_concurrency/bloc_concurrency.dart';
+import 'package:equatable/equatable.dart';
+import 'package:flutter_bloc/flutter_bloc.dart';
+import 'package:package_info_plus/package_info_plus.dart';
+
+import '../../data/data_sources/first_launch_local_data_source.dart';
+import '../../domain/utils/version_compare.dart';
+import 'app_config_bloc.dart';
+
+part 'splash_event.dart';
+part 'splash_state.dart';
+
+class SplashBloc extends Bloc<SplashEvent, SplashState> {
+  SplashBloc(
+    this._appConfigBloc,
+    this._firstLaunchDataSource,
+    this._packageInfo,
+  ) : super(const SplashLoading()) {
+    on<StartSplash>(_onStartSplash, transformer: droppable());
+  }
+
+  final AppConfigBloc _appConfigBloc;
+  final FirstLaunchLocalDataSource _firstLaunchDataSource;
+  final PackageInfo _packageInfo;
+
+  Future<void> _onStartSplash(StartSplash event, Emitter<SplashState> emit) async {
+    if (_appConfigBloc.state is! AppConfigLoaded) {
+      _appConfigBloc.add(const LoadAppConfig());
+      await emit.forEach<AppConfigState>(
+        _appConfigBloc.stream
+            .where((s) => s is AppConfigLoaded || s is AppConfigError)
+            .take(1),
+        onData: (_) => const SplashLoading(),
+      );
+    }
+    final configState = _appConfigBloc.state;
+    if (configState is! AppConfigLoaded) {
+      emit(const SplashNavigate(SplashRoute.home));
+      return;
+    }
+    final config = configState.config;
+    final appVersion = _packageInfo.version;
+    if (compareVersions(appVersion, config.minSupportedVersion) < 0) {
+      emit(const SplashNavigate(SplashRoute.forceUpdate));
+      return;
+    }
+    if (compareVersions(appVersion, config.latestVersion) < 0) {
+      emit(const SplashNavigate(SplashRoute.optionalUpdate));
+      return;
+    }
+    if (config.isUnderMaintenance) {
+      emit(const SplashNavigate(SplashRoute.maintenance));
+      return;
+    }
+    final isFirst = await _firstLaunchDataSource.isFirstLaunch();
+    emit(SplashNavigate(isFirst ? SplashRoute.welcome : SplashRoute.home));
+  }
+}
diff --git a/lib/features/app_config/presentation/bloc/splash_event.dart b/lib/features/app_config/presentation/bloc/splash_event.dart
new file mode 100644
--- /dev/null
+++ b/lib/features/app_config/presentation/bloc/splash_event.dart
@@ -0,0 +1,12 @@
+part of 'splash_bloc.dart';
+
+sealed class SplashEvent extends Equatable {
+  const SplashEvent();
+
+  @override
+  List<Object?> get props => [];
+}
+
+final class StartSplash extends SplashEvent {
+  const StartSplash();
+}
diff --git a/lib/features/app_config/presentation/bloc/splash_state.dart b/lib/features/app_config/presentation/bloc/splash_state.dart
new file mode 100644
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
diff --git a/test/core/di/injection_test.dart b/test/core/di/injection_test.dart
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

   group('configureDependencies', () {
-    test('should return the same LocalStorage instance when resolved twice', () {
+    test('should return the same LocalStorage instance when resolved twice', () async {
       configureDependencies();
+      await sl.allReady();
       expect(sl<LocalStorage>(), same(sl<LocalStorage>()));
     });
   });
 }
diff --git a/test/features/app_config/presentation/bloc/splash_bloc_test.dart b/test/features/app_config/presentation/bloc/splash_bloc_test.dart
new file mode 100644
--- /dev/null
+++ b/test/features/app_config/presentation/bloc/splash_bloc_test.dart
@@ -0,0 +1,117 @@
+import 'package:bloc_test/bloc_test.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/features/app_config/data/data_sources/first_launch_local_data_source.dart';
+import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
+import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
+import 'package:hika_app/features/app_config/presentation/bloc/splash_bloc.dart';
+import 'package:mocktail/mocktail.dart';
+import 'package:package_info_plus/package_info_plus.dart';
+
+class MockAppConfigBloc extends MockBloc<AppConfigEvent, AppConfigState>
+    implements AppConfigBloc {}
+
+class MockFirstLaunchLocalDataSource extends Mock
+    implements FirstLaunchLocalDataSource {}
+
+void main() {
+  // ... 7 tests
+}
````
