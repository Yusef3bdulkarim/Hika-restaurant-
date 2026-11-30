# foundation-02-01 — ApiResult + Failure + UseCase

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Every repository and use case needs one way to say "here is the data" or "this went wrong, and how" — without throwing exceptions across layers and without leaking technical text to the UI.

## Assumptions
- `AuthFailure` + its reason enum come in 03 (with the Firebase mapper) — no placeholder enum now.
- Tests use `flutter_test` (already a dev dependency) even for pure-Dart code — no extra `test` package.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `sealed class ApiResult<T>` → `ApiSuccess` / `ApiFailure` | `dartz` / `fpdart` `Either`; throwing exceptions | No package; `switch` is exhaustive — compiler errors if a case is forgotten | No `map`/`fold` helpers (added only if needed) |
| Names `ApiSuccess` / `ApiFailure` | `Success` / `Error` | `Error` exists in `dart:core` → name clash | Longer names |
| `Failure` without `message` | `Failure(String message)` (flutter-feature skill) | Presentation maps type → l10n key; Firebase/English text can never reach the Arabic UI | Debug info is not carried (no logging infra yet) |
| Unknown errors → `ServerFailure` | 9th `UnexpectedFailure` | UI shows the same generic error anyway; keeps 8 types from the architecture | Cannot tell "server error" from "unexpected" later |
| `Failure extends Equatable` | Override `==` manually | Value equality needed by `bloc_test` / `expect` | Extra package (official-style, widely used) |
| `UseCase<T, P>` as `abstract interface class` with `call` | Plain functions; abstract class | One shape for all use cases, mockable, callable as `useCase(params)`; `interface` forbids inheriting implementation | One class per use case |
| `P` can be a record | One `Params` class per use case | Records are free, typed and have value equality | Big inputs may still deserve a class |

## Thinking steps
1. What does the UI need from an error? Only its **kind** (+ a few fields like `retryAfter`, `fieldErrors`) → typed classes, no strings.
2. How do we force every caller to handle both outcomes? → `sealed` + `switch`.
3. Which failures need extra data? Only `RateLimit` and `Validation` → only they override `props`.
4. Keep everything pure Dart so `domain/` can import it.

## Files
- `lib/core/result/api_result.dart` — success/failure wrapper.
- `lib/core/error/failure.dart` — 7 failure types (+ `AuthFailure` in 03).
- `lib/core/usecase/usecase.dart` — use case contract + `NoParams`.
- `test/core/error/failure_test.dart`, `test/core/result/api_result_test.dart`.
- `pubspec.yaml` / `.lock` — `equatable`, dev `mocktail`.

## Principles & patterns
- **Result type (errors as values)** — repositories never throw to the domain — overkill for scripts where a crash is fine.
- **Sealed hierarchy + exhaustive switch** — compiler checks every case — overkill when only one outcome is possible.
- **Separation of error *kind* from error *text*** — text lives in l10n.

## Tests
- Equality (same type, different type, different `fieldErrors`, different `retryAfter`) — `bloc_test` compares states containing failures; broken equality = flaky Bloc tests.
- `switch` over `ApiSuccess` / `ApiFailure` — proves the pattern consumers will use and that data/failure are reachable.
- Not tested: `UseCase` / `NoParams` — no behavior, only a contract.

## Quiz
1. What happens at compile time if a new `Failure` subtype is added and a `switch` does not handle it?
2. Why does `NetworkFailure` not override `props`, but `ValidationFailure` does?
3. Why is `Failure` without a message safer for an Arabic-only app?
4. Write the signature of a login use case using a record as `P`.
5. Why `abstract interface class` and not just `abstract class` for `UseCase`?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Backfilled from commit(s): d560e68 3bf663f. -->

### d560e68 — feat(core): add ApiResult, Failure and UseCase contracts

````diff
diff --git a/lib/core/error/failure.dart b/lib/core/error/failure.dart
new file mode 100644
index 0000000..3251f14
--- /dev/null
+++ b/lib/core/error/failure.dart
@@ -0,0 +1,50 @@
+import 'package:equatable/equatable.dart';
+
+/// Typed error passed from the data layer up to presentation.
+/// Carries no message: presentation maps each type to an l10n key.
+/// Unknown errors are mapped to [ServerFailure].
+sealed class Failure extends Equatable {
+  const Failure();
+
+  @override
+  List<Object?> get props => [];
+}
+
+final class ServerFailure extends Failure {
+  const ServerFailure();
+}
+
+final class NetworkFailure extends Failure {
+  const NetworkFailure();
+}
+
+final class CacheFailure extends Failure {
+  const CacheFailure();
+}
+
+final class PermissionFailure extends Failure {
+  const PermissionFailure();
+}
+
+final class NotFoundFailure extends Failure {
+  const NotFoundFailure();
+}
+
+final class RateLimitFailure extends Failure {
+  const RateLimitFailure({this.retryAfter});
+
+  final Duration? retryAfter;
+
+  @override
+  List<Object?> get props => [retryAfter];
+}
+
+/// [fieldErrors] maps a field key to an error code, e.g. `'email': 'invalid'`.
+final class ValidationFailure extends Failure {
+  const ValidationFailure(this.fieldErrors);
+
+  final Map<String, String> fieldErrors;
+
+  @override
+  List<Object?> get props => [fieldErrors];
+}
diff --git a/lib/core/result/api_result.dart b/lib/core/result/api_result.dart
new file mode 100644
index 0000000..023d8c6
--- /dev/null
+++ b/lib/core/result/api_result.dart
@@ -0,0 +1,17 @@
+import '../error/failure.dart';
+
+sealed class ApiResult<T> {
+  const ApiResult();
+}
+
+final class ApiSuccess<T> extends ApiResult<T> {
+  const ApiSuccess(this.data);
+
+  final T data;
+}
+
+final class ApiFailure<T> extends ApiResult<T> {
+  const ApiFailure(this.failure);
+
+  final Failure failure;
+}
diff --git a/lib/core/usecase/usecase.dart b/lib/core/usecase/usecase.dart
new file mode 100644
index 0000000..ef2f531
--- /dev/null
+++ b/lib/core/usecase/usecase.dart
@@ -0,0 +1,11 @@
+import '../result/api_result.dart';
+
+/// [P] can be a record, e.g. `({String email, String password})`,
+/// or [NoParams] when the use case takes no input.
+abstract interface class UseCase<T, P> {
+  Future<ApiResult<T>> call(P params);
+}
+
+final class NoParams {
+  const NoParams();
+}
diff --git a/pubspec.yaml b/pubspec.yaml
index 53752d6..73f8b49 100644
--- a/pubspec.yaml
+++ b/pubspec.yaml
@@ -37,6 +37,7 @@ dependencies:
   flutter_localizations:
     sdk: flutter
   intl: ^0.20.3
+  equatable: ^3.0.0
 
 dev_dependencies:
   flutter_test:
@@ -48,6 +49,7 @@ dev_dependencies:
   # package. See that file for information about deactivating specific lint
   # rules and activating additional ones.
   flutter_lints: ^6.0.0
+  mocktail: ^1.0.5
 
 # For information on the generic Dart part of this file, see the
 # following page: https://dart.dev/tools/pub/pubspec
diff --git a/test/core/error/failure_test.dart b/test/core/error/failure_test.dart
new file mode 100644
index 0000000..9f5f204
--- /dev/null
+++ b/test/core/error/failure_test.dart
@@ -0,0 +1,32 @@
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/error/failure.dart';
+
+void main() {
+  group('Failure', () {
+    test('should be equal when two failures have same type and fields', () {
+      expect(const NetworkFailure(), const NetworkFailure());
+      expect(
+        const RateLimitFailure(retryAfter: Duration(seconds: 60)),
+        const RateLimitFailure(retryAfter: Duration(seconds: 60)),
+      );
+    });
+
+    test('should not be equal when failures have different types', () {
+      expect(const ServerFailure(), isNot(const NetworkFailure()));
+    });
+
+    test('should not be equal when ValidationFailure field errors differ', () {
+      expect(
+        const ValidationFailure({'email': 'invalid'}),
+        isNot(const ValidationFailure({'email': 'required'})),
+      );
+    });
+
+    test('should not be equal when RateLimitFailure retryAfter differs', () {
+      expect(
+        const RateLimitFailure(retryAfter: Duration(seconds: 60)),
+        isNot(const RateLimitFailure(retryAfter: Duration(seconds: 30))),
+      );
+    });
+  });
+}
diff --git a/test/core/result/api_result_test.dart b/test/core/result/api_result_test.dart
new file mode 100644
index 0000000..90aad67
--- /dev/null
+++ b/test/core/result/api_result_test.dart
@@ -0,0 +1,23 @@
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/error/failure.dart';
+import 'package:hika_app/core/result/api_result.dart';
+
+String describe(ApiResult<int> result) => switch (result) {
+  ApiSuccess(:final data) => 'data:$data',
+  ApiFailure(:final failure) => 'failure:${failure.runtimeType}',
+};
+
+void main() {
+  group('ApiResult', () {
+    test('should expose data when result is ApiSuccess', () {
+      expect(describe(const ApiSuccess(220)), 'data:220');
+    });
+
+    test('should expose failure when result is ApiFailure', () {
+      expect(
+        describe(const ApiFailure(CacheFailure())),
+        'failure:CacheFailure',
+      );
+    });
+  });
+}
````

Generated / asset files (not shown):

```text
 pubspec.lock | 16 ++++++++++++++++
 1 file changed, 16 insertions(+)
```

### 3bf663f — fix(core): address core_contracts review nits (only this task's files)

````diff
diff --git a/test/core/error/failure_test.dart b/test/core/error/failure_test.dart
index 9f5f204..584f89e 100644
--- a/test/core/error/failure_test.dart
+++ b/test/core/error/failure_test.dart
@@ -3,8 +3,11 @@ import 'package:hika_app/core/error/failure.dart';
 
 void main() {
   group('Failure', () {
-    test('should be equal when two failures have same type and fields', () {
+    test('should be equal when two failures have same type', () {
       expect(const NetworkFailure(), const NetworkFailure());
+    });
+
+    test('should be equal when two failures have same type and fields', () {
       expect(
         const RateLimitFailure(retryAfter: Duration(seconds: 60)),
         const RateLimitFailure(retryAfter: Duration(seconds: 60)),
````
