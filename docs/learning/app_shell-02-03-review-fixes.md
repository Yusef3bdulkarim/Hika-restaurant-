# app_shell-02-03 — Review fixes

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- `@code-reviewer` found 3 major issues + 4 minor gaps before the PR to `develop`.

## Assumptions
- None.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Add domain layer (repository + use case) | Document exception in architecture | CLAUDE.md says Blocs depend only on use cases — staying consistent avoids precedent drift | 3 small files for a pass-through layer |
| `emit.forEach` with `restartable()` | Manual `StreamSubscription` + bridge event | Idiomatic Bloc API — handles cancellation, `close()` and error in one call; removes `_ConnectionChanged`, `_subscription` and `close()` override | Less visible in event log (no private event per emission) |
| `onError` → `ConnectivityOffline` | Expose error as a separate state; keep last state | Offline is the safest default: the app shows `OfflineBar`, prompting the user to check their connection — a stream error is likely a real connectivity problem | True platform errors are hidden behind offline |
| `StartListening` in `initState` | In DI registration; in `late final` | `initState` runs exactly once per State; keeps DI registration free of side effects | Requires the bloc singleton to be ready at `initState` time (guaranteed by DI) |

## Thinking steps
1. Finding 1: `sl<ConnectivityBloc>()..add(const StartListening())` inside `build()` — `build` can run many times. Move to `initState`.
2. Finding 2: Bloc imports from `data/` — add `ConnectivityRepository` (abstract in domain), `ConnectivityRepositoryImpl` (data), `ObserveConnectivity` (use case). Bloc now depends on use case only.
3. Finding 3: no `onError` on the stream — `emit.forEach` has `onError` built in. Treat errors as offline.
4. Finding 4: manual subscription complexity — `emit.forEach` replaces `_subscription`, `_ConnectionChanged`, `_onConnectionChanged`, and `close()`. `restartable()` transformer handles re-subscription.
5. Findings 5-7: test gaps — added 3 data source tests (mixed results, ethernet, sequence) + 3 bloc tests (error, duplicate, restart) + 1 app test (`verify StartListening dispatched`).
6. Finding 8 (DI Connectivity not registered separately) — skipped, low priority and no second consumer.

## Files
- `lib/features/connectivity/domain/repositories/connectivity_repository.dart` — abstract interface
- `lib/features/connectivity/domain/usecases/observe_connectivity.dart` — returns `Stream<bool>` from repository
- `lib/features/connectivity/data/repositories/connectivity_repository_impl.dart` — delegates to data source
- `lib/features/connectivity/presentation/bloc/connectivity_bloc.dart` — depends on use case, uses `emit.forEach` + `restartable()`
- `lib/features/connectivity/presentation/bloc/connectivity_event.dart` — removed `_ConnectionChanged`
- `lib/app.dart` — `StartListening` moved to `initState`
- `lib/core/di/injection.dart` — registers repository + use case
- `test/features/connectivity/data/data_sources/connectivity_data_source_test.dart` — 3 new tests
- `test/features/connectivity/presentation/bloc/connectivity_bloc_test.dart` — mocks use case, 3 new tests
- `test/app_test.dart` — verifies `StartListening` dispatched once

## Principles & patterns
- **emit.forEach** — the idiomatic Bloc way to consume a stream: the Bloc subscribes, maps each emission to a state, and auto-cancels on close or when the transformer cancels the handler — overkill when the stream is a one-shot or when you need to dispatch other events from the subscription
- **restartable() transformer** — if the same event fires again, the previous handler is cancelled and restarted — overkill for events that only fire once, but a safety net for `StartListening` being re-dispatched
- **Domain layer for stream features** — even a pure pass-through repository + use case enforces the dependency direction (presentation → domain ← data) — overkill when the feature is truly throwaway or the team has explicitly waived the rule

## Tests
- `should emit true when results contain none and wifi` — proves `.any()` logic: online wins when mixed with none
- `should emit true when connectivity has ethernet` — proves ethernet is treated as online
- `should follow connectivity changes in order` — proves data source passes sequence faithfully
- `should emit Offline when stream errors` — proves `onError` handles platform errors gracefully
- `should not emit duplicate state when value repeats` — proves Equatable deduplication
- `should restart subscription when StartListening sent again` — proves `restartable()` replaces the old stream
- `should dispatch StartListening to ConnectivityBloc on start` — proves `initState` fires the event exactly once

## Quiz
1. Why does `emit.forEach` remove the need for a `close()` override and a `_subscription` field?
2. What would happen if we used `droppable()` instead of `restartable()` on `StartListening`? When would that be a problem?
3. The `onError` callback returns `ConnectivityOffline`. What would happen if we returned `ConnectivityOnline` instead? Why is offline the safer default?
4. The old Bloc used a private `_ConnectionChanged` event to bridge stream values. What advantage did that give in the event log? Why did we trade it away?
5. `ObserveConnectivity` does not implement the `UseCase<T, P>` interface. Why not, and when would you create a `StreamUseCase` interface?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Same as the task commit. -->

````diff
diff --git a/lib/app.dart b/lib/app.dart
--- a/lib/app.dart
+++ b/lib/app.dart
@@ -23,6 +23,12 @@
   late final GoRouter _router = createRouter(flavor: widget.flavor);
   final ThemeData _theme = HikaTheme.light();
 
+  @override
+  void initState() {
+    super.initState();
+    sl<ConnectivityBloc>().add(const StartListening());
+  }
+
   @override
   void dispose() {
     _router.dispose();
@@ -35,7 +41,7 @@
       providers: [
         BlocProvider<AppConfigBloc>.value(value: sl<AppConfigBloc>()),
         BlocProvider<ConnectivityBloc>.value(
-          value: sl<ConnectivityBloc>()..add(const StartListening()),
+          value: sl<ConnectivityBloc>(),
         ),
       ],

diff --git a/lib/core/di/injection.dart b/lib/core/di/injection.dart
--- a/lib/core/di/injection.dart
+++ b/lib/core/di/injection.dart
@@ -8,6 +8,9 @@
 import '../../features/app_config/presentation/bloc/app_config_bloc.dart';
 import '../../features/connectivity/data/data_sources/connectivity_data_source.dart';
+import '../../features/connectivity/data/repositories/connectivity_repository_impl.dart';
+import '../../features/connectivity/domain/repositories/connectivity_repository.dart';
+import '../../features/connectivity/domain/usecases/observe_connectivity.dart';
 import '../../features/connectivity/presentation/bloc/connectivity_bloc.dart';
@@ -30,6 +33,12 @@
     ..registerLazySingleton<ConnectivityDataSource>(
       () => ConnectivityDataSource(Connectivity()),
     )
+    ..registerLazySingleton<ConnectivityRepository>(
+      () => ConnectivityRepositoryImpl(sl()),
+    )
+    ..registerLazySingleton<ObserveConnectivity>(
+      () => ObserveConnectivity(sl()),
+    )
     ..registerLazySingleton<ConnectivityBloc>(

diff --git a/lib/features/connectivity/data/repositories/connectivity_repository_impl.dart b/lib/features/connectivity/data/repositories/connectivity_repository_impl.dart
new file mode 100644
--- /dev/null
+++ b/lib/features/connectivity/data/repositories/connectivity_repository_impl.dart
@@ -0,0 +1,11 @@
+import '../../domain/repositories/connectivity_repository.dart';
+import '../data_sources/connectivity_data_source.dart';
+
+class ConnectivityRepositoryImpl implements ConnectivityRepository {
+  ConnectivityRepositoryImpl(this._dataSource);
+
+  final ConnectivityDataSource _dataSource;
+
+  @override
+  Stream<bool> get onlineStream => _dataSource.onlineStream;
+}

diff --git a/lib/features/connectivity/domain/repositories/connectivity_repository.dart b/lib/features/connectivity/domain/repositories/connectivity_repository.dart
new file mode 100644
--- /dev/null
+++ b/lib/features/connectivity/domain/repositories/connectivity_repository.dart
@@ -0,0 +1,3 @@
+abstract interface class ConnectivityRepository {
+  Stream<bool> get onlineStream;
+}

diff --git a/lib/features/connectivity/domain/usecases/observe_connectivity.dart b/lib/features/connectivity/domain/usecases/observe_connectivity.dart
new file mode 100644
--- /dev/null
+++ b/lib/features/connectivity/domain/usecases/observe_connectivity.dart
@@ -0,0 +1,9 @@
+import '../repositories/connectivity_repository.dart';
+
+class ObserveConnectivity {
+  ObserveConnectivity(this._repository);
+
+  final ConnectivityRepository _repository;
+
+  Stream<bool> call() => _repository.onlineStream;
+}

diff --git a/lib/features/connectivity/presentation/bloc/connectivity_bloc.dart b/lib/features/connectivity/presentation/bloc/connectivity_bloc.dart
--- a/lib/features/connectivity/presentation/bloc/connectivity_bloc.dart
+++ b/lib/features/connectivity/presentation/bloc/connectivity_bloc.dart
@@ -1,46 +1,29 @@
-import 'dart:async';
-
+import 'package:bloc_concurrency/bloc_concurrency.dart';
 import 'package:equatable/equatable.dart';
 import 'package:flutter_bloc/flutter_bloc.dart';
 
-import '../../data/data_sources/connectivity_data_source.dart';
+import '../../domain/usecases/observe_connectivity.dart';
 
 part 'connectivity_event.dart';
 part 'connectivity_state.dart';
 
 class ConnectivityBloc extends Bloc<ConnectivityEvent, ConnectivityState> {
-  ConnectivityBloc(this._dataSource) : super(const ConnectivityInitial()) {
-    on<StartListening>(_onStartListening);
-    on<_ConnectionChanged>(_onConnectionChanged);
+  ConnectivityBloc(this._observeConnectivity)
+      : super(const ConnectivityInitial()) {
+    on<StartListening>(_onStartListening, transformer: restartable());
   }
 
-  final ConnectivityDataSource _dataSource;
-  StreamSubscription<bool>? _subscription;
+  final ObserveConnectivity _observeConnectivity;
 
-  void _onStartListening(
+  Future<void> _onStartListening(
     StartListening event,
     Emitter<ConnectivityState> emit,
-  ) {
-    _subscription?.cancel();
-    _subscription = _dataSource.onlineStream.listen(
-      (online) => add(_ConnectionChanged(online: online)),
+  ) async {
+    await emit.forEach<bool>(
+      _observeConnectivity(),
+      onData: (online) =>
+          online ? const ConnectivityOnline() : const ConnectivityOffline(),
+      onError: (_, _) => const ConnectivityOffline(),
     );
   }
-
-  void _onConnectionChanged(
-    _ConnectionChanged event,
-    Emitter<ConnectivityState> emit,
-  ) {
-    if (event.online) {
-      emit(const ConnectivityOnline());
-    } else {
-      emit(const ConnectivityOffline());
-    }
-  }
-
-  @override
-  Future<void> close() {
-    _subscription?.cancel();
-    return super.close();
-  }
 }

diff --git a/lib/features/connectivity/presentation/bloc/connectivity_event.dart b/lib/features/connectivity/presentation/bloc/connectivity_event.dart
--- a/lib/features/connectivity/presentation/bloc/connectivity_event.dart
+++ b/lib/features/connectivity/presentation/bloc/connectivity_event.dart
@@ -10,12 +10,3 @@
 final class StartListening extends ConnectivityEvent {
   const StartListening();
 }
-
-final class _ConnectionChanged extends ConnectivityEvent {
-  const _ConnectionChanged({required this.online});
-
-  final bool online;
-
-  @override
-  List<Object?> get props => [online];
-}

diff --git a/test/app_test.dart b/test/app_test.dart
--- a/test/app_test.dart
+++ b/test/app_test.dart
@@ -33,10 +33,13 @@
 void main() {
   group('App', () {
+    late _MockConnectivityBloc mockConnectivityBloc;
+
     setUp(() {
+      mockConnectivityBloc = _MockConnectivityBloc();
       sl
         ..registerLazySingleton<AppConfigBloc>(_MockAppConfigBloc.new)
-        ..registerLazySingleton<ConnectivityBloc>(_MockConnectivityBloc.new);
+        ..registerLazySingleton<ConnectivityBloc>(() => mockConnectivityBloc);
     });
@@ -78,5 +81,16 @@
       },
     );
+
+    testWidgets(
+      'should dispatch StartListening to ConnectivityBloc on start',
+      (tester) async {
+        await tester.pumpWidget(const App(flavor: Flavor.prod));
+        await tester.pumpAndSettle();
+
+        verify(() => mockConnectivityBloc.add(const StartListening()))
+            .called(1);
+      },
+    );
   });
 }

diff --git a/test/features/connectivity/data/data_sources/connectivity_data_source_test.dart b/test/features/connectivity/data/data_sources/connectivity_data_source_test.dart
--- a/test/features/connectivity/data/data_sources/connectivity_data_source_test.dart
+++ b/test/features/connectivity/data/data_sources/connectivity_data_source_test.dart
@@ -49,5 +49,44 @@
       controller.close();
     });
+
+    test('should emit true when results contain none and wifi', () {
+      final controller = StreamController<List<ConnectivityResult>>();
+      when(() => mockConnectivity.onConnectivityChanged)
+          .thenAnswer((_) => controller.stream);
+      expect(dataSource.onlineStream, emits(true));
+      controller.add([ConnectivityResult.none, ConnectivityResult.wifi]);
+      controller.close();
+    });
+
+    test('should emit true when connectivity has ethernet', () {
+      final controller = StreamController<List<ConnectivityResult>>();
+      when(() => mockConnectivity.onConnectivityChanged)
+          .thenAnswer((_) => controller.stream);
+      expect(dataSource.onlineStream, emits(true));
+      controller.add([ConnectivityResult.ethernet]);
+      controller.close();
+    });
+
+    test('should follow connectivity changes in order', () {
+      final controller = StreamController<List<ConnectivityResult>>();
+      when(() => mockConnectivity.onConnectivityChanged)
+          .thenAnswer((_) => controller.stream);
+      expect(dataSource.onlineStream, emitsInOrder([true, false, true]));
+      controller
+        ..add([ConnectivityResult.wifi])
+        ..add([ConnectivityResult.none])
+        ..add([ConnectivityResult.mobile]);
+      controller.close();
+    });
   });
 }

diff --git a/test/features/connectivity/presentation/bloc/connectivity_bloc_test.dart b/test/features/connectivity/presentation/bloc/connectivity_bloc_test.dart
--- a/test/features/connectivity/presentation/bloc/connectivity_bloc_test.dart
+++ b/test/features/connectivity/presentation/bloc/connectivity_bloc_test.dart
@@ -2,21 +2,20 @@
 import 'package:bloc_test/bloc_test.dart';
 import 'package:flutter_test/flutter_test.dart';
-import 'package:hika_app/features/connectivity/data/data_sources/connectivity_data_source.dart';
+import 'package:hika_app/features/connectivity/domain/usecases/observe_connectivity.dart';
 import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
 import 'package:mocktail/mocktail.dart';
 
-class _MockConnectivityDataSource extends Mock
-    implements ConnectivityDataSource {}
+class _MockObserveConnectivity extends Mock implements ObserveConnectivity {}
 
-  late _MockConnectivityDataSource mockDataSource;
+  late _MockObserveConnectivity mockObserveConnectivity;
   ...
-    when(() => mockDataSource.onlineStream)
+    when(() => mockObserveConnectivity())
         .thenAnswer((_) => streamController.stream);
   ...
+    blocTest('should emit Offline when stream errors', ...);
+    blocTest('should not emit duplicate state when value repeats', ...);
+    blocTest('should restart subscription when StartListening sent again', ...);
````
