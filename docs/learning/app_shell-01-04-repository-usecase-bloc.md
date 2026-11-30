# app_shell-01-04 — Repository + use case + AppConfigBloc

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Need the full vertical slice from Firestore data to Bloc state: repository catches exceptions and returns `ApiResult`, use case delegates, Bloc emits typed states
- `AppConfigBloc` must be a global singleton available above the router for splash and gate screens

## Assumptions
- `AppConfigBloc` is `registerLazySingleton` (not `registerFactory`) — it lives for the app lifetime, one instance
- `BlocProvider.value` is used because the Bloc is owned by DI, not by the widget tree — `BlocProvider` with `create` would call `close()` on dispose, destroying the global singleton
- Repository catches `Failure` (thrown by data source), `FirebaseException` (from Firestore SDK), and generic `Exception` as a fallback

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `BlocProvider.value` for global Bloc | `BlocProvider(create: ...)` | DI owns the lifecycle; `create` would close the Bloc when the provider disposes | Must manually close in a shutdown hook if needed |
| Three `catch` clauses in repo | Single generic catch | `Failure` re-wrap, `FirebaseException` mapped via `mapFirebaseException`, fallback for unexpected | More code but each error type handled precisely |
| `abstract interface class` for repository | `abstract class` | Dart 3 `interface` modifier prevents accidental extension, only allows `implements` | None — cleaner contract |
| `part`/`part of` for event + state files | Separate files with imports | Keeps the Bloc, events and states in one library — standard Bloc convention, allows private access | All three files are coupled |

## Thinking steps
1. Created `AppConfigRepository` abstract interface returning `Future<ApiResult<AppConfig>>`
2. `AppConfigRepositoryImpl` wraps data source call in try/catch — catches `Failure` (data source throws `ServerFailure`), `FirebaseException` (SDK errors), generic `Exception`
3. `GetAppConfig` use case implements `UseCase<AppConfig, NoParams>` — pure delegation
4. `AppConfigBloc` with sealed events (`LoadAppConfig`) and sealed states (`Initial`, `Loading`, `Loaded`, `Error`)
5. `_onLoad` handler: emit `Loading` → call use case → switch on `ApiResult` → emit `Loaded` or `Error`
6. DI: registered data source → repository → use case → Bloc, all as `registerLazySingleton`
7. `App.build`: wrapped `MaterialApp.router` in `MultiBlocProvider` with `BlocProvider.value`
8. Updated `app_test.dart`: registered mock `AppConfigBloc` in DI to avoid `GetIt` resolution failure

## Files
- `lib/features/app_config/domain/repositories/app_config_repository.dart` — abstract interface
- `lib/features/app_config/data/repositories/app_config_repository_impl.dart` — catches exceptions, maps to `ApiResult`
- `lib/features/app_config/domain/usecases/get_app_config.dart` — delegates to repository
- `lib/features/app_config/presentation/bloc/app_config_bloc.dart` — Bloc + event + state (3 files via `part`)
- `lib/core/di/injection.dart` — registers data source, repository, use case, Bloc
- `lib/app.dart` — `MultiBlocProvider` above `MaterialApp.router`
- `test/app_test.dart` — mock `AppConfigBloc` registered in DI for existing tests
- `test/features/app_config/data/repositories/app_config_repository_impl_test.dart` — 4 repository tests
- `test/features/app_config/domain/usecases/get_app_config_test.dart` — 2 use case tests
- `test/features/app_config/presentation/bloc/app_config_bloc_test.dart` — 3 Bloc tests (initial + 2 blocTest)

## Principles & patterns
- **Repository pattern** — abstract interface in domain, implementation in data; domain never imports data layer — overkill if the app has only one data source that will never change
- **Use case (interactor)** — single-responsibility callable class between Bloc and repository; trivial here but becomes the place for multi-repo orchestration or validation — overkill for CRUD with no logic
- **Sealed state hierarchy** — `AppConfigState` with `Initial`, `Loading`, `Loaded`, `Error` gives exhaustive `switch` in the UI — `ViewStatus` enum is better for screens with mixed loaded+error states
- **DI singleton Bloc** — `registerLazySingleton` + `BlocProvider.value` for global Blocs that outlive any single screen — `registerFactory` + `BlocProvider(create:)` is better for screen-scoped Blocs

## Tests
- `should return AppConfig when data source succeeds` — proves happy path: data source map → `ApiSuccess(AppConfig)`
- `should return ServerFailure when data source throws ServerFailure` — proves `Failure` catch clause works
- `should return mapped failure when data source throws FirebaseException` — proves `mapFirebaseException` integration (unavailable → NetworkFailure)
- `should return ServerFailure when data source throws unknown exception` — proves fallback catch
- `should delegate to repository` — proves use case passes through to repo
- `should return failure when repository fails` — proves use case doesn't swallow errors
- `should have AppConfigInitial as initial state` — proves default state
- `should emit Loading then Loaded when LoadAppConfig succeeds` — proves happy Bloc flow
- `should emit Loading then Error when LoadAppConfig fails` — proves error Bloc flow

## Quiz
1. Why is `AppConfigBloc` registered as `registerLazySingleton` instead of `registerFactory`? What would happen if splash and a gate screen both read `sl<AppConfigBloc>()` with `registerFactory`?
2. Why does `App` use `BlocProvider.value` instead of `BlocProvider(create: (_) => sl<AppConfigBloc>())`? What lifecycle problem would `create` cause for a singleton Bloc?
3. The repository has three catch clauses: `on Failure`, `on FirebaseException`, `on Exception`. Why not just catch `Exception` and map everything to `ServerFailure`?
4. What does `abstract interface class` mean in Dart 3? How is it different from `abstract class`?
5. The Bloc test uses `registerFallbackValue(const NoParams())`. Why is this needed, and when does mocktail use fallback values?

## Diff

````diff
diff --git a/lib/app.dart b/lib/app.dart
index 8cf4a4c..20334f3 100644
--- a/lib/app.dart
+++ b/lib/app.dart
@@ -1,10 +1,13 @@
 import 'package:flutter/material.dart';
+import 'package:flutter_bloc/flutter_bloc.dart';
 import 'package:go_router/go_router.dart';
 
 import 'core/config/flavor.dart';
+import 'core/di/injection.dart';
 import 'core/l10n/generated/app_localizations.dart';
 import 'core/router/app_router.dart';
 import 'core/theme/hika_theme.dart';
+import 'features/app_config/presentation/bloc/app_config_bloc.dart';
 
 class App extends StatefulWidget {
   const App({required this.flavor, super.key});
@@ -27,13 +30,18 @@ class _AppState extends State<App> {
 
   @override
   Widget build(BuildContext context) {
-    return MaterialApp.router(
-      locale: const Locale('ar'),
-      localizationsDelegates: AppLocalizations.localizationsDelegates,
-      supportedLocales: AppLocalizations.supportedLocales,
-      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
-      theme: _theme,
-      routerConfig: _router,
+    return MultiBlocProvider(
+      providers: [
+        BlocProvider<AppConfigBloc>.value(value: sl<AppConfigBloc>()),
+      ],
+      child: MaterialApp.router(
+        locale: const Locale('ar'),
+        localizationsDelegates: AppLocalizations.localizationsDelegates,
+        supportedLocales: AppLocalizations.supportedLocales,
+        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
+        theme: _theme,
+        routerConfig: _router,
+      ),
     );
   }
 }
diff --git a/lib/core/di/injection.dart b/lib/core/di/injection.dart
index b7dcf6c..a50ff16 100644
--- a/lib/core/di/injection.dart
+++ b/lib/core/di/injection.dart
@@ -1,6 +1,11 @@
 import 'package:get_it/get_it.dart';
 import 'package:shared_preferences/shared_preferences.dart';
 
+import '../../features/app_config/data/data_sources/app_config_remote_data_source.dart';
+import '../../features/app_config/data/repositories/app_config_repository_impl.dart';
+import '../../features/app_config/domain/repositories/app_config_repository.dart';
+import '../../features/app_config/domain/usecases/get_app_config.dart';
+import '../../features/app_config/presentation/bloc/app_config_bloc.dart';
 import '../firebase/firestore_provider.dart';
 import '../storage/local_storage.dart';
 
@@ -10,5 +15,13 @@ void configureDependencies() {
   sl
     ..registerLazySingleton<FirestoreProvider>(FirestoreProvider.new)
     ..registerLazySingleton<SharedPreferencesAsync>(SharedPreferencesAsync.new)
-    ..registerLazySingleton<LocalStorage>(() => LocalStorage(sl()));
+    ..registerLazySingleton<LocalStorage>(() => LocalStorage(sl()))
+    ..registerLazySingleton<AppConfigRemoteDataSource>(
+      () => AppConfigRemoteDataSource(sl()),
+    )
+    ..registerLazySingleton<AppConfigRepository>(
+      () => AppConfigRepositoryImpl(sl()),
+    )
+    ..registerLazySingleton<GetAppConfig>(() => GetAppConfig(sl()))
+    ..registerLazySingleton<AppConfigBloc>(() => AppConfigBloc(sl()));
 }
diff --git a/lib/features/app_config/data/repositories/app_config_repository_impl.dart b/lib/features/app_config/data/repositories/app_config_repository_impl.dart
new file mode 100644
index 0000000..74ed3f4
--- /dev/null
+++ b/lib/features/app_config/data/repositories/app_config_repository_impl.dart
@@ -0,0 +1,28 @@
+import 'package:firebase_core/firebase_core.dart';
+
+import '../../../../core/error/failure.dart';
+import '../../../../core/firebase/firebase_failure_mapper.dart';
+import '../../../../core/result/api_result.dart';
+import '../../domain/entities/app_config.dart';
+import '../../domain/repositories/app_config_repository.dart';
+import '../data_sources/app_config_remote_data_source.dart';
+
+class AppConfigRepositoryImpl implements AppConfigRepository {
+  AppConfigRepositoryImpl(this._dataSource);
+
+  final AppConfigRemoteDataSource _dataSource;
+
+  @override
+  Future<ApiResult<AppConfig>> getAppConfig() async {
+    try {
+      final json = await _dataSource.getAppConfig();
+      return ApiSuccess(AppConfig.fromJson(json));
+    } on Failure catch (f) {
+      return ApiFailure(f);
+    } on FirebaseException catch (e) {
+      return ApiFailure(mapFirebaseException(e));
+    } on Exception {
+      return const ApiFailure(ServerFailure());
+    }
+  }
+}
diff --git a/lib/features/app_config/domain/repositories/app_config_repository.dart b/lib/features/app_config/domain/repositories/app_config_repository.dart
new file mode 100644
index 0000000..a9508fc
--- /dev/null
+++ b/lib/features/app_config/domain/repositories/app_config_repository.dart
@@ -0,0 +1,6 @@
+import '../../../../core/result/api_result.dart';
+import '../entities/app_config.dart';
+
+abstract interface class AppConfigRepository {
+  Future<ApiResult<AppConfig>> getAppConfig();
+}
diff --git a/lib/features/app_config/domain/usecases/get_app_config.dart b/lib/features/app_config/domain/usecases/get_app_config.dart
new file mode 100644
index 0000000..d54d0c9
--- /dev/null
+++ b/lib/features/app_config/domain/usecases/get_app_config.dart
@@ -0,0 +1,14 @@
+import '../../../../core/result/api_result.dart';
+import '../../../../core/usecase/usecase.dart';
+import '../entities/app_config.dart';
+import '../repositories/app_config_repository.dart';
+
+class GetAppConfig implements UseCase<AppConfig, NoParams> {
+  GetAppConfig(this._repository);
+
+  final AppConfigRepository _repository;
+
+  @override
+  Future<ApiResult<AppConfig>> call(NoParams params) =>
+      _repository.getAppConfig();
+}
diff --git a/lib/features/app_config/presentation/bloc/app_config_bloc.dart b/lib/features/app_config/presentation/bloc/app_config_bloc.dart
new file mode 100644
index 0000000..71ab69c
--- /dev/null
+++ b/lib/features/app_config/presentation/bloc/app_config_bloc.dart
@@ -0,0 +1,35 @@
+import 'package:equatable/equatable.dart';
+import 'package:flutter_bloc/flutter_bloc.dart';
+
+import '../../../../core/error/failure.dart';
+import '../../../../core/result/api_result.dart';
+import '../../../../core/usecase/usecase.dart';
+import '../../domain/entities/app_config.dart';
+import '../../domain/usecases/get_app_config.dart';
+
+part 'app_config_event.dart';
+part 'app_config_state.dart';
+
+class AppConfigBloc extends Bloc<AppConfigEvent, AppConfigState> {
+  AppConfigBloc(this._getAppConfig) : super(const AppConfigInitial()) {
+    on<LoadAppConfig>(_onLoad);
+  }
+
+  final GetAppConfig _getAppConfig;
+
+  Future<void> _onLoad(
+    LoadAppConfig event,
+    Emitter<AppConfigState> emit,
+  ) async {
+    emit(const AppConfigLoading());
+
+    final result = await _getAppConfig(const NoParams());
+
+    switch (result) {
+      case ApiSuccess(:final data):
+        emit(AppConfigLoaded(data));
+      case ApiFailure(:final failure):
+        emit(AppConfigError(failure));
+    }
+  }
+}
diff --git a/lib/features/app_config/presentation/bloc/app_config_event.dart b/lib/features/app_config/presentation/bloc/app_config_event.dart
new file mode 100644
index 0000000..27336b0
--- /dev/null
+++ b/lib/features/app_config/presentation/bloc/app_config_event.dart
@@ -0,0 +1,12 @@
+part of 'app_config_bloc.dart';
+
+sealed class AppConfigEvent extends Equatable {
+  const AppConfigEvent();
+
+  @override
+  List<Object?> get props => [];
+}
+
+final class LoadAppConfig extends AppConfigEvent {
+  const LoadAppConfig();
+}
diff --git a/lib/features/app_config/presentation/bloc/app_config_state.dart b/lib/features/app_config/presentation/bloc/app_config_state.dart
new file mode 100644
index 0000000..941b9fe
--- /dev/null
+++ b/lib/features/app_config/presentation/bloc/app_config_state.dart
@@ -0,0 +1,34 @@
+part of 'app_config_bloc.dart';
+
+sealed class AppConfigState extends Equatable {
+  const AppConfigState();
+
+  @override
+  List<Object?> get props => [];
+}
+
+final class AppConfigInitial extends AppConfigState {
+  const AppConfigInitial();
+}
+
+final class AppConfigLoading extends AppConfigState {
+  const AppConfigLoading();
+}
+
+final class AppConfigLoaded extends AppConfigState {
+  const AppConfigLoaded(this.config);
+
+  final AppConfig config;
+
+  @override
+  List<Object?> get props => [config];
+}
+
+final class AppConfigError extends AppConfigState {
+  const AppConfigError(this.failure);
+
+  final Failure failure;
+
+  @override
+  List<Object?> get props => [failure];
+}
diff --git a/test/app_test.dart b/test/app_test.dart
index 3bd90fb..73df48d 100644
--- a/test/app_test.dart
+++ b/test/app_test.dart
@@ -2,10 +2,30 @@ import 'package:flutter/material.dart';
 import 'package:flutter_test/flutter_test.dart';
 import 'package:hika_app/app.dart';
 import 'package:hika_app/core/config/flavor.dart';
+import 'package:hika_app/core/di/injection.dart';
 import 'package:hika_app/core/router/placeholder_page.dart';
+import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
+import 'package:mocktail/mocktail.dart';
+
+class _MockAppConfigBloc extends Mock implements AppConfigBloc {
+  @override
+  AppConfigState get state => const AppConfigInitial();
+
+  @override
+  Stream<AppConfigState> get stream => const Stream.empty();
+
+  @override
+  Future<void> close() async {}
+}
 
 void main() {
   group('App', () {
+    setUp(() {
+      sl.registerLazySingleton<AppConfigBloc>(_MockAppConfigBloc.new);
+    });
+
+    tearDown(() => sl.reset());
+
     testWidgets('should start on placeholder page when app starts', (
       tester,
     ) async {
diff --git a/test/features/app_config/data/repositories/app_config_repository_impl_test.dart b/test/features/app_config/data/repositories/app_config_repository_impl_test.dart
new file mode 100644
index 0000000..02d8861
--- /dev/null
+++ b/test/features/app_config/data/repositories/app_config_repository_impl_test.dart
@@ -0,0 +1,76 @@
+import 'package:firebase_core/firebase_core.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/error/failure.dart';
+import 'package:hika_app/core/result/api_result.dart';
+import 'package:hika_app/features/app_config/data/data_sources/app_config_remote_data_source.dart';
+import 'package:hika_app/features/app_config/data/repositories/app_config_repository_impl.dart';
+import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
+import 'package:mocktail/mocktail.dart';
+
+class _MockDataSource extends Mock implements AppConfigRemoteDataSource {}
+
+void main() {
+  late _MockDataSource mockDataSource;
+  late AppConfigRepositoryImpl repository;
+
+  setUp(() {
+    mockDataSource = _MockDataSource();
+    repository = AppConfigRepositoryImpl(mockDataSource);
+  });
+
+  const configJson = <String, dynamic>{
+    'minSupportedVersion': '1.0.0',
+    'latestVersion': '1.2.0',
+    'isUnderMaintenance': false,
+  };
+
+  final expectedConfig = AppConfig.fromJson(configJson);
+
+  group('getAppConfig', () {
+    test('should return AppConfig when data source succeeds', () async {
+      when(() => mockDataSource.getAppConfig())
+          .thenAnswer((_) async => configJson);
+
+      final result = await repository.getAppConfig();
+
+      expect(result, ApiSuccess(expectedConfig));
+      verify(() => mockDataSource.getAppConfig()).called(1);
+    });
+
+    test('should return ServerFailure when data source throws ServerFailure',
+        () async {
+      when(() => mockDataSource.getAppConfig())
+          .thenThrow(const ServerFailure());
+
+      final result = await repository.getAppConfig();
+
+      expect(result, isA<ApiFailure<AppConfig>>());
+      final failure = (result as ApiFailure<AppConfig>).failure;
+      expect(failure, isA<ServerFailure>());
+    });
+
+    test('should return mapped failure when data source throws FirebaseException',
+        () async {
+      when(() => mockDataSource.getAppConfig()).thenThrow(
+        FirebaseException(plugin: 'firestore', code: 'unavailable'),
+      );
+
+      final result = await repository.getAppConfig();
+
+      expect(result, isA<ApiFailure<AppConfig>>());
+      final failure = (result as ApiFailure<AppConfig>).failure;
+      expect(failure, isA<NetworkFailure>());
+    });
+
+    test('should return ServerFailure when data source throws unknown exception',
+        () async {
+      when(() => mockDataSource.getAppConfig()).thenThrow(Exception('unknown'));
+
+      final result = await repository.getAppConfig();
+
+      expect(result, isA<ApiFailure<AppConfig>>());
+      final failure = (result as ApiFailure<AppConfig>).failure;
+      expect(failure, isA<ServerFailure>());
+    });
+  });
+}
diff --git a/test/features/app_config/domain/usecases/get_app_config_test.dart b/test/features/app_config/domain/usecases/get_app_config_test.dart
new file mode 100644
index 0000000..e78eefd
--- /dev/null
+++ b/test/features/app_config/domain/usecases/get_app_config_test.dart
@@ -0,0 +1,47 @@
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/error/failure.dart';
+import 'package:hika_app/core/result/api_result.dart';
+import 'package:hika_app/core/usecase/usecase.dart';
+import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
+import 'package:hika_app/features/app_config/domain/repositories/app_config_repository.dart';
+import 'package:hika_app/features/app_config/domain/usecases/get_app_config.dart';
+import 'package:mocktail/mocktail.dart';
+
+class _MockRepository extends Mock implements AppConfigRepository {}
+
+void main() {
+  late _MockRepository mockRepository;
+  late GetAppConfig useCase;
+
+  setUp(() {
+    mockRepository = _MockRepository();
+    useCase = GetAppConfig(mockRepository);
+  });
+
+  const config = AppConfig(
+    minSupportedVersion: '1.0.0',
+    latestVersion: '1.2.0',
+    isUnderMaintenance: false,
+  );
+
+  group('call', () {
+    test('should delegate to repository', () async {
+      when(() => mockRepository.getAppConfig())
+          .thenAnswer((_) async => const ApiSuccess(config));
+
+      final result = await useCase(const NoParams());
+
+      expect(result, const ApiSuccess(config));
+      verify(() => mockRepository.getAppConfig()).called(1);
+    });
+
+    test('should return failure when repository fails', () async {
+      when(() => mockRepository.getAppConfig())
+          .thenAnswer((_) async => const ApiFailure(ServerFailure()));
+
+      final result = await useCase(const NoParams());
+
+      expect(result, isA<ApiFailure<AppConfig>>());
+    });
+  });
+}
diff --git a/test/features/app_config/presentation/bloc/app_config_bloc_test.dart b/test/features/app_config/presentation/bloc/app_config_bloc_test.dart
new file mode 100644
index 0000000..00592c0
--- /dev/null
+++ b/test/features/app_config/presentation/bloc/app_config_bloc_test.dart
@@ -0,0 +1,68 @@
+import 'package:bloc_test/bloc_test.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/error/failure.dart';
+import 'package:hika_app/core/result/api_result.dart';
+import 'package:hika_app/core/usecase/usecase.dart';
+import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
+import 'package:hika_app/features/app_config/domain/usecases/get_app_config.dart';
+import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
+import 'package:mocktail/mocktail.dart';
+
+class _MockGetAppConfig extends Mock implements GetAppConfig {}
+
+void main() {
+  late _MockGetAppConfig mockGetAppConfig;
+
+  setUp(() {
+    mockGetAppConfig = _MockGetAppConfig();
+  });
+
+  setUpAll(() {
+    registerFallbackValue(const NoParams());
+  });
+
+  const config = AppConfig(
+    minSupportedVersion: '1.0.0',
+    latestVersion: '1.2.0',
+    isUnderMaintenance: false,
+  );
+
+  group('AppConfigBloc', () {
+    test('should have AppConfigInitial as initial state', () {
+      final bloc = AppConfigBloc(mockGetAppConfig);
+      expect(bloc.state, const AppConfigInitial());
+      bloc.close();
+    });
+
+    blocTest<AppConfigBloc, AppConfigState>(
+      'should emit Loading then Loaded when LoadAppConfig succeeds',
+      build: () {
+        when(() => mockGetAppConfig(any()))
+            .thenAnswer((_) async => const ApiSuccess(config));
+        return AppConfigBloc(mockGetAppConfig);
+      },
+      act: (bloc) => bloc.add(const LoadAppConfig()),
+      expect: () => [
+        const AppConfigLoading(),
+        const AppConfigLoaded(config),
+      ],
+      verify: (_) {
+        verify(() => mockGetAppConfig(const NoParams())).called(1);
+      },
+    );
+
+    blocTest<AppConfigBloc, AppConfigState>(
+      'should emit Loading then Error when LoadAppConfig fails',
+      build: () {
+        when(() => mockGetAppConfig(any()))
+            .thenAnswer((_) async => const ApiFailure(ServerFailure()));
+        return AppConfigBloc(mockGetAppConfig);
+      },
+      act: (bloc) => bloc.add(const LoadAppConfig()),
+      expect: () => [
+        const AppConfigLoading(),
+        const AppConfigError(ServerFailure()),
+      ],
+    );
+  });
+}
````
