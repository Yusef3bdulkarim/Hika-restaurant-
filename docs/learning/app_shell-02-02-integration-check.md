# app_shell-02-02 — Integration check

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Need to verify that both global Blocs (`AppConfigBloc` + `ConnectivityBloc`) coexist in `MultiBlocProvider` without conflicts.

## Assumptions
- None — test-only task.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `context.read<T>()` to verify accessibility | `BlocProvider.of<T>()` | Same thing under the hood; `context.read` is the idiomatic Bloc API | — |
| Mock both Blocs in `setUp` with cascade `..` | Separate `sl.register` calls | Follows the DI pattern already in `app_test.dart` | — |

## Thinking steps
1. Existing `app_test.dart` only registers `AppConfigBloc` — add `ConnectivityBloc` mock.
2. Register both in `setUp` so all existing tests keep working (they already pump `App` which now needs both Blocs).
3. Add one `testWidgets` that pumps `App` and reads both Blocs from the widget tree.

## Files
- `test/app_test.dart` — `_MockConnectivityBloc`, updated `setUp`, new integration test.

## Principles & patterns
- **Integration smoke test** — verifies wiring at the app level without testing business logic — overkill for a single Bloc, but it catches DI miswiring early when multiple Blocs coexist.

## Tests
- `should provide AppConfigBloc and ConnectivityBloc when app starts` — pumps `App`, reads both Blocs via `context.read`, confirms they are accessible (not null, right type).

## Quiz
1. Why do we mock `ConnectivityBloc` in `app_test.dart` instead of using the real one?
2. What would happen if we forgot to register `ConnectivityBloc` in `setUp`?
3. `context.read<T>()` throws if the Bloc is not found. How is that different from `context.watch<T>()`?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Same as the task commit. -->

````diff
diff --git a/test/app_test.dart b/test/app_test.dart
--- a/test/app_test.dart
+++ b/test/app_test.dart
@@ -1,10 +1,12 @@
 import 'package:flutter/material.dart';
+import 'package:flutter_bloc/flutter_bloc.dart';
 import 'package:flutter_test/flutter_test.dart';
 import 'package:hika_app/app.dart';
 import 'package:hika_app/core/config/flavor.dart';
 import 'package:hika_app/core/di/injection.dart';
 import 'package:hika_app/core/router/placeholder_page.dart';
 import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
+import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
 import 'package:mocktail/mocktail.dart';
 
 class _MockAppConfigBloc extends Mock implements AppConfigBloc {
@@ -18,10 +20,23 @@
   Future<void> close() async {}
 }
 
+class _MockConnectivityBloc extends Mock implements ConnectivityBloc {
+  @override
+  ConnectivityState get state => const ConnectivityInitial();
+
+  @override
+  Stream<ConnectivityState> get stream => const Stream.empty();
+
+  @override
+  Future<void> close() async {}
+}
+
 void main() {
   group('App', () {
     setUp(() {
-      sl.registerLazySingleton<AppConfigBloc>(_MockAppConfigBloc.new);
+      sl
+        ..registerLazySingleton<AppConfigBloc>(_MockAppConfigBloc.new)
+        ..registerLazySingleton<ConnectivityBloc>(_MockConnectivityBloc.new);
     });
 
     tearDown(() => sl.reset());
@@ -51,5 +66,17 @@
       expect(Directionality.of(context), TextDirection.rtl);
     });
+
+    testWidgets(
+      'should provide AppConfigBloc and ConnectivityBloc when app starts',
+      (tester) async {
+        await tester.pumpWidget(const App(flavor: Flavor.prod));
+        await tester.pumpAndSettle();
+
+        final context = tester.element(find.byType(Scaffold));
+        expect(context.read<AppConfigBloc>(), isA<AppConfigBloc>());
+        expect(context.read<ConnectivityBloc>(), isA<ConnectivityBloc>());
+      },
+    );
   });
 }
````
