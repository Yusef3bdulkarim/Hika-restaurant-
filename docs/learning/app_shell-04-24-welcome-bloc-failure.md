# app_shell-04-24 — WelcomeBloc tests + explicit failure behavior

## Problem
- `WelcomeBloc` ignored the `MarkFirstLaunchDone` result (review finding R2), so the failure behavior was implicit and untested
- The bloc had no test file

## Assumptions
- None. The failure behavior was decided by the user on 2026-12-03: still go home

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Failure → still emit `WelcomeNavigateHome` | Show an error on the welcome page · retry the write | The flag is local and only controls whether welcome shows. A failed write means welcome shows once more, which is harmless | The user may see welcome again after a storage failure |
| Exhaustive `switch` on `ApiResult` with both cases sharing one body | Keep `await` and ignore the result · `if (result is ApiFailure)` | The `switch` shows a reader that both cases were considered, and the compiler flags a new `ApiResult` subtype | Two cases with the same body look odd without the comment |
| One comment explaining why | No comment | The comment records a product decision that the code cannot show | None |
| Test uses `CacheFailure` | `ServerFailure` | A local storage write fails with a cache failure | None, the bloc treats every failure the same |

## Thinking steps
1. Read the use case: it returns `ApiResult<void>`, so failure is a value, not an exception
2. Apply the decision: both results go home
3. Make the decision visible with an exhaustive `switch` + comment
4. Add bloc tests for the initial state, the success path and the failure path
5. Mutation: failure branch without `emit` → the failure test failed → restored

## Files
- `lib/features/app_config/presentation/bloc/welcome_bloc.dart` — handles the use case result explicitly
- `test/features/app_config/presentation/bloc/welcome_bloc_test.dart` — new bloc tests

## Principles & patterns
- **Explicit error handling** — failure is matched in a `switch`, not dropped. It would be overkill to add a new state for a failure the UI does not show
- **Exhaustive `switch` on a sealed class** — a new `ApiResult` subtype is a compile error here, not a silent bug

## Tests
- `should have WelcomeInitial as initial state` — the bloc starts idle
- `should mark first launch done and navigate home when start is pressed` — success emits home and calls the use case once with `NoParams`
- `should navigate home when marking first launch fails` — records the decision. It fails if someone drops the emit on failure (checked by mutation)
- Not tested: `droppable` on double tap. That is `bloc_concurrency` behavior, not our logic

## Quiz
1. Why did the old code (`await` then `emit`) already behave like the new code? What did the change add?
2. What happens at compile time if a third `ApiResult` subtype is added?
3. Why is showing an error on welcome worse for the user than showing welcome again?
4. The failure test would pass on the old code. Is it still useful? Why?
5. When would a separate `WelcomeFailure` state be the right choice?

## Diff
````diff
diff --git a/lib/features/app_config/presentation/bloc/welcome_bloc.dart b/lib/features/app_config/presentation/bloc/welcome_bloc.dart
index 2a3fb24..4fef4f4 100644
--- a/lib/features/app_config/presentation/bloc/welcome_bloc.dart
+++ b/lib/features/app_config/presentation/bloc/welcome_bloc.dart
@@ -2,6 +2,7 @@ import 'package:bloc_concurrency/bloc_concurrency.dart';
 import 'package:equatable/equatable.dart';
 import 'package:flutter_bloc/flutter_bloc.dart';
 
+import '../../../../core/result/api_result.dart';
 import '../../../../core/usecase/usecase.dart';
 import '../../domain/usecases/mark_first_launch_done.dart';
 
@@ -16,7 +17,13 @@ class WelcomeBloc extends Bloc<WelcomeEvent, WelcomeState> {
   final MarkFirstLaunchDone _markFirstLaunchDone;
 
   Future<void> _onStartApp(StartApp event, Emitter<WelcomeState> emit) async {
-    await _markFirstLaunchDone(const NoParams());
-    emit(const WelcomeNavigateHome());
+    final result = await _markFirstLaunchDone(const NoParams());
+    // A failed write only means welcome shows again on the next launch,
+    // so the user still goes home instead of being blocked by a local flag.
+    switch (result) {
+      case ApiSuccess():
+      case ApiFailure():
+        emit(const WelcomeNavigateHome());
+    }
   }
 }
diff --git a/test/features/app_config/presentation/bloc/welcome_bloc_test.dart b/test/features/app_config/presentation/bloc/welcome_bloc_test.dart
new file mode 100644
index 0000000..0dd944c
--- /dev/null
+++ b/test/features/app_config/presentation/bloc/welcome_bloc_test.dart
@@ -0,0 +1,55 @@
+import 'package:bloc_test/bloc_test.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/error/failure.dart';
+import 'package:hika_app/core/result/api_result.dart';
+import 'package:hika_app/core/usecase/usecase.dart';
+import 'package:hika_app/features/app_config/domain/usecases/mark_first_launch_done.dart';
+import 'package:hika_app/features/app_config/presentation/bloc/welcome_bloc.dart';
+import 'package:mocktail/mocktail.dart';
+
+class _MockMarkFirstLaunchDone extends Mock implements MarkFirstLaunchDone {}
+
+void main() {
+  late _MockMarkFirstLaunchDone mockMarkFirstLaunchDone;
+
+  setUp(() {
+    mockMarkFirstLaunchDone = _MockMarkFirstLaunchDone();
+  });
+
+  setUpAll(() {
+    registerFallbackValue(const NoParams());
+  });
+
+  group('WelcomeBloc', () {
+    test('should have WelcomeInitial as initial state', () {
+      final bloc = WelcomeBloc(mockMarkFirstLaunchDone);
+      expect(bloc.state, const WelcomeInitial());
+      bloc.close();
+    });
+
+    blocTest<WelcomeBloc, WelcomeState>(
+      'should mark first launch done and navigate home when start is pressed',
+      build: () {
+        when(() => mockMarkFirstLaunchDone(any()))
+            .thenAnswer((_) async => const ApiSuccess<void>(null));
+        return WelcomeBloc(mockMarkFirstLaunchDone);
+      },
+      act: (bloc) => bloc.add(const StartApp()),
+      expect: () => [const WelcomeNavigateHome()],
+      verify: (_) {
+        verify(() => mockMarkFirstLaunchDone(const NoParams())).called(1);
+      },
+    );
+
+    blocTest<WelcomeBloc, WelcomeState>(
+      'should navigate home when marking first launch fails',
+      build: () {
+        when(() => mockMarkFirstLaunchDone(any()))
+            .thenAnswer((_) async => const ApiFailure<void>(CacheFailure()));
+        return WelcomeBloc(mockMarkFirstLaunchDone);
+      },
+      act: (bloc) => bloc.add(const StartApp()),
+      expect: () => [const WelcomeNavigateHome()],
+    );
+  });
+}
````
