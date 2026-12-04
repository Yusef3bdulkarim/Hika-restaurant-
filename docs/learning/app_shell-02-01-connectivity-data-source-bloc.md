# app_shell-02-01 — Connectivity data source + ConnectivityBloc

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- The shell needs to know if the device is online/offline to show/hide `OfflineBar`. No global connectivity signal exists yet.

## Assumptions
- `connectivity_plus` `onConnectivityChanged` fires immediately on subscribe with the current state — no separate initial check needed.
- We map `List<ConnectivityResult>` to a simple `bool`: `true` when any result is not `ConnectivityResult.none`.
- No domain layer (repository / use case) — the data source is thin enough to inject directly into the Bloc.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Thin concrete `ConnectivityDataSource` (not abstract) | Abstract repository + impl | Only one implementation ever planned; a concrete class is still mockable with `mocktail` | If a second impl appears we extract an interface then |
| Private `_ConnectionChanged` event to bridge stream → Bloc | `emit.forEach` / `StreamSubscription` emitting directly | Events keep the Bloc's event log honest and avoid the `emit after close` pitfall of raw subscriptions; `_ConnectionChanged` is private so callers can only fire `StartListening` | One extra event class |
| `ConnectivityBloc` as `registerLazySingleton` | `registerFactory` | Global singleton — one stream subscription, shared across all screens | Must cancel subscription in `close` |
| `connectivity_plus ^7.3.2` | `internet_connection_checker_plus` | Official Flutter Community plugin, 160/160 pub points, no actual ping needed (plan says reachability check out of scope) | Does not verify real internet reachability |

## Thinking steps
1. Read `connectivity_plus` API — `onConnectivityChanged` returns `Stream<List<ConnectivityResult>>`.
2. Data source: map `List<ConnectivityResult>` → `bool` via `.any(r => r != none)`.
3. Bloc: `StartListening` subscribes to the data source stream. Each emission dispatches a private `_ConnectionChanged` event that the handler maps to `ConnectivityOnline` / `ConnectivityOffline`.
4. DI: register data source and Bloc as lazy singletons; `Connectivity()` is a factory singleton from the package itself.
5. App wiring: add `BlocProvider<ConnectivityBloc>` to `MultiBlocProvider`, fire `StartListening` on create.
6. Verify: `dart analyze` clean, 530 tests pass.

## Files
- `lib/features/connectivity/data/data_sources/connectivity_data_source.dart` — wraps `Connectivity` stream, exposes `Stream<bool>`
- `lib/features/connectivity/presentation/bloc/connectivity_bloc.dart` — sealed events/states, subscribes to data source
- `lib/features/connectivity/presentation/bloc/connectivity_event.dart` — `StartListening` (public), `_ConnectionChanged` (private)
- `lib/features/connectivity/presentation/bloc/connectivity_state.dart` — `ConnectivityInitial`, `ConnectivityOnline`, `ConnectivityOffline`
- `lib/core/di/injection.dart` — registers `ConnectivityDataSource` + `ConnectivityBloc`
- `lib/app.dart` — adds `ConnectivityBloc` to `MultiBlocProvider`
- `pubspec.yaml` — adds `connectivity_plus ^7.3.2`

## Principles & patterns
- **Stream-to-Bloc bridge via private events** — the Bloc listens to a stream and re-dispatches as events, keeping the event log complete and avoiding emitting after close — overkill for a one-shot Future-based Bloc (like `AppConfigBloc`)
- **Thin data source** — isolates the third-party package behind a testable seam without adding a full repository/use case layer — overkill when the package's API is already clean and stable (but we still wrap it for mock injection in tests)

## Tests
- `should emit true when connectivity has wifi` — proves wifi maps to online
- `should emit false when connectivity has none` — proves `ConnectivityResult.none` maps to offline
- `should emit true when connectivity has mobile` — proves mobile data maps to online
- `should have ConnectivityInitial as initial state` — Bloc starts idle
- `should emit Online when stream says connected` — Bloc reacts to `true`
- `should emit Offline when stream says disconnected` — Bloc reacts to `false`
- `should follow stream changes in order` — proves Bloc handles a sequence of state changes

## Quiz
1. Why is `_ConnectionChanged` a private event instead of having the Bloc emit directly from the `StreamSubscription` callback?
2. The data source calls `.any(r => r != ConnectivityResult.none)`. What would happen if the list were empty? Does `connectivity_plus` ever emit an empty list?
3. Why is `ConnectivityBloc` registered as `registerLazySingleton` instead of `registerFactory`?
4. If the user turns airplane mode on and off quickly, what sequence of states does the Bloc emit? Could any be skipped?
5. Why does the Bloc cancel `_subscription` both in `_onStartListening` and in `close`?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Same as the task commit. -->

````diff
diff --git a/pubspec.yaml b/pubspec.yaml
--- a/pubspec.yaml
+++ b/pubspec.yaml
@@ -50,6 +50,7 @@ dependencies:
   cached_network_image: ^4.0.7
   flutter_cache_manager: ^3.5.0
+  connectivity_plus: ^7.3.2

diff --git a/lib/features/connectivity/data/data_sources/connectivity_data_source.dart b/lib/features/connectivity/data/data_sources/connectivity_data_source.dart
new file mode 100644
--- /dev/null
+++ b/lib/features/connectivity/data/data_sources/connectivity_data_source.dart
@@ -0,0 +1,11 @@
+import 'package:connectivity_plus/connectivity_plus.dart';
+
+class ConnectivityDataSource {
+  ConnectivityDataSource(this._connectivity);
+
+  final Connectivity _connectivity;
+
+  Stream<bool> get onlineStream => _connectivity.onConnectivityChanged.map(
+        (results) => results.any((r) => r != ConnectivityResult.none),
+      );
+}

diff --git a/lib/features/connectivity/presentation/bloc/connectivity_bloc.dart b/lib/features/connectivity/presentation/bloc/connectivity_bloc.dart
new file mode 100644
--- /dev/null
+++ b/lib/features/connectivity/presentation/bloc/connectivity_bloc.dart
@@ -0,0 +1,46 @@
+import 'dart:async';
+
+import 'package:equatable/equatable.dart';
+import 'package:flutter_bloc/flutter_bloc.dart';
+
+import '../../data/data_sources/connectivity_data_source.dart';
+
+part 'connectivity_event.dart';
+part 'connectivity_state.dart';
+
+class ConnectivityBloc extends Bloc<ConnectivityEvent, ConnectivityState> {
+  ConnectivityBloc(this._dataSource) : super(const ConnectivityInitial()) {
+    on<StartListening>(_onStartListening);
+    on<_ConnectionChanged>(_onConnectionChanged);
+  }
+
+  final ConnectivityDataSource _dataSource;
+  StreamSubscription<bool>? _subscription;
+
+  void _onStartListening(
+    StartListening event,
+    Emitter<ConnectivityState> emit,
+  ) {
+    _subscription?.cancel();
+    _subscription = _dataSource.onlineStream.listen(
+      (online) => add(_ConnectionChanged(online: online)),
+    );
+  }
+
+  void _onConnectionChanged(
+    _ConnectionChanged event,
+    Emitter<ConnectivityState> emit,
+  ) {
+    if (event.online) {
+      emit(const ConnectivityOnline());
+    } else {
+      emit(const ConnectivityOffline());
+    }
+  }
+
+  @override
+  Future<void> close() {
+    _subscription?.cancel();
+    return super.close();
+  }
+}

diff --git a/lib/features/connectivity/presentation/bloc/connectivity_event.dart b/lib/features/connectivity/presentation/bloc/connectivity_event.dart
new file mode 100644
--- /dev/null
+++ b/lib/features/connectivity/presentation/bloc/connectivity_event.dart
@@ -0,0 +1,21 @@
+part of 'connectivity_bloc.dart';
+
+sealed class ConnectivityEvent extends Equatable {
+  const ConnectivityEvent();
+
+  @override
+  List<Object?> get props => [];
+}
+
+final class StartListening extends ConnectivityEvent {
+  const StartListening();
+}
+
+final class _ConnectionChanged extends ConnectivityEvent {
+  const _ConnectionChanged({required this.online});
+
+  final bool online;
+
+  @override
+  List<Object?> get props => [online];
+}

diff --git a/lib/features/connectivity/presentation/bloc/connectivity_state.dart b/lib/features/connectivity/presentation/bloc/connectivity_state.dart
new file mode 100644
--- /dev/null
+++ b/lib/features/connectivity/presentation/bloc/connectivity_state.dart
@@ -0,0 +1,20 @@
+part of 'connectivity_bloc.dart';
+
+sealed class ConnectivityState extends Equatable {
+  const ConnectivityState();
+
+  @override
+  List<Object?> get props => [];
+}
+
+final class ConnectivityInitial extends ConnectivityState {
+  const ConnectivityInitial();
+}
+
+final class ConnectivityOnline extends ConnectivityState {
+  const ConnectivityOnline();
+}
+
+final class ConnectivityOffline extends ConnectivityState {
+  const ConnectivityOffline();
+}

diff --git a/lib/core/di/injection.dart b/lib/core/di/injection.dart
--- a/lib/core/di/injection.dart
+++ b/lib/core/di/injection.dart
@@ -1,3 +1,4 @@
+import 'package:connectivity_plus/connectivity_plus.dart';
 import 'package:get_it/get_it.dart';
 import 'package:shared_preferences/shared_preferences.dart';
 
@@ -6,6 +7,8 @@
 import '../../features/app_config/domain/repositories/app_config_repository.dart';
 import '../../features/app_config/domain/usecases/get_app_config.dart';
 import '../../features/app_config/presentation/bloc/app_config_bloc.dart';
+import '../../features/connectivity/data/data_sources/connectivity_data_source.dart';
+import '../../features/connectivity/presentation/bloc/connectivity_bloc.dart';
 import '../firebase/firestore_provider.dart';
 import '../storage/local_storage.dart';
 
@@ -23,5 +26,11 @@
       () => AppConfigRepositoryImpl(sl()),
     )
     ..registerLazySingleton<GetAppConfig>(() => GetAppConfig(sl()))
-    ..registerLazySingleton<AppConfigBloc>(() => AppConfigBloc(sl()));
+    ..registerLazySingleton<AppConfigBloc>(() => AppConfigBloc(sl()))
+    ..registerLazySingleton<ConnectivityDataSource>(
+      () => ConnectivityDataSource(Connectivity()),
+    )
+    ..registerLazySingleton<ConnectivityBloc>(
+      () => ConnectivityBloc(sl()),
+    );
 }

diff --git a/lib/app.dart b/lib/app.dart
--- a/lib/app.dart
+++ b/lib/app.dart
@@ -8,6 +8,7 @@
 import 'core/router/app_router.dart';
 import 'core/theme/hika_theme.dart';
 import 'features/app_config/presentation/bloc/app_config_bloc.dart';
+import 'features/connectivity/presentation/bloc/connectivity_bloc.dart';
 
@@ -33,6 +34,9 @@
       providers: [
         BlocProvider<AppConfigBloc>.value(value: sl<AppConfigBloc>()),
+        BlocProvider<ConnectivityBloc>.value(
+          value: sl<ConnectivityBloc>()..add(const StartListening()),
+        ),
       ],

diff --git a/test/features/connectivity/data/data_sources/connectivity_data_source_test.dart b/test/features/connectivity/data/data_sources/connectivity_data_source_test.dart
new file mode 100644
--- /dev/null
+++ b/test/features/connectivity/data/data_sources/connectivity_data_source_test.dart
@@ -0,0 +1,53 @@
+import 'dart:async';
+
+import 'package:connectivity_plus/connectivity_plus.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/features/connectivity/data/data_sources/connectivity_data_source.dart';
+import 'package:mocktail/mocktail.dart';
+
+class _MockConnectivity extends Mock implements Connectivity {}
+
+void main() {
+  late _MockConnectivity mockConnectivity;
+  late ConnectivityDataSource dataSource;
+
+  setUp(() {
+    mockConnectivity = _MockConnectivity();
+    dataSource = ConnectivityDataSource(mockConnectivity);
+  });
+
+  group('ConnectivityDataSource', () {
+    test('should emit true when connectivity has wifi', () {
+      final controller = StreamController<List<ConnectivityResult>>();
+      when(() => mockConnectivity.onConnectivityChanged)
+          .thenAnswer((_) => controller.stream);
+
+      expect(dataSource.onlineStream, emits(true));
+
+      controller.add([ConnectivityResult.wifi]);
+      controller.close();
+    });
+
+    test('should emit false when connectivity has none', () {
+      final controller = StreamController<List<ConnectivityResult>>();
+      when(() => mockConnectivity.onConnectivityChanged)
+          .thenAnswer((_) => controller.stream);
+
+      expect(dataSource.onlineStream, emits(false));
+
+      controller.add([ConnectivityResult.none]);
+      controller.close();
+    });
+
+    test('should emit true when connectivity has mobile', () {
+      final controller = StreamController<List<ConnectivityResult>>();
+      when(() => mockConnectivity.onConnectivityChanged)
+          .thenAnswer((_) => controller.stream);
+
+      expect(dataSource.onlineStream, emits(true));
+
+      controller.add([ConnectivityResult.mobile]);
+      controller.close();
+    });
+  });
+}

diff --git a/test/features/connectivity/presentation/bloc/connectivity_bloc_test.dart b/test/features/connectivity/presentation/bloc/connectivity_bloc_test.dart
new file mode 100644
--- /dev/null
+++ b/test/features/connectivity/presentation/bloc/connectivity_bloc_test.dart
@@ -0,0 +1,71 @@
+import 'dart:async';
+
+import 'package:bloc_test/bloc_test.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/features/connectivity/data/data_sources/connectivity_data_source.dart';
+import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
+import 'package:mocktail/mocktail.dart';
+
+class _MockConnectivityDataSource extends Mock
+    implements ConnectivityDataSource {}
+
+void main() {
+  late _MockConnectivityDataSource mockDataSource;
+  late StreamController<bool> streamController;
+
+  setUp(() {
+    mockDataSource = _MockConnectivityDataSource();
+    streamController = StreamController<bool>();
+    when(() => mockDataSource.onlineStream)
+        .thenAnswer((_) => streamController.stream);
+  });
+
+  tearDown(() {
+    streamController.close();
+  });
+
+  group('ConnectivityBloc', () {
+    test('should have ConnectivityInitial as initial state', () {
+      final bloc = ConnectivityBloc(mockDataSource);
+      expect(bloc.state, const ConnectivityInitial());
+      bloc.close();
+    });ي
+
+    blocTest<ConnectivityBloc, ConnectivityState>(
+      'should emit Online when stream says connected',
+      build: () => ConnectivityBloc(mockDataSource),
+      act: (bloc) {
+        bloc.add(const StartListening());
+        streamController.add(true);
+      },
+      expect: () => [const ConnectivityOnline()],
+    );
+
+    blocTest<ConnectivityBloc, ConnectivityState>(
+      'should emit Offline when stream says disconnected',
+      build: () => ConnectivityBloc(mockDataSource),
+      act: (bloc) {
+        bloc.add(const StartListening());
+        streamController.add(false);
+      },
+      expect: () => [const ConnectivityOffline()],
+    );
+
+    blocTest<ConnectivityBloc, ConnectivityState>(
+      'should follow stream changes in order',
+      build: () => ConnectivityBloc(mockDataSource),
+      act: (bloc) {
+        bloc.add(const StartListening());
+        streamController
+          ..add(true)
+          ..add(false)
+          ..add(true);
+      },
+      expect: () => [
+        const ConnectivityOnline(),
+        const ConnectivityOffline(),
+        const ConnectivityOnline(),
+      ],
+    );
+  });
+}
````
