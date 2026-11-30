# app_shell-01-02 — ApiResult Equatable

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- `ApiSuccess` and `ApiFailure` have no value equality — `expect(result, ApiSuccess(x))` fails in Bloc tests because Dart uses identity equality by default
- Known issue from E0 review 02, deferred until the first repository test needs it

## Assumptions
- None — requirement is clear from the known issue

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Extend `Equatable` on `sealed class ApiResult` | Override `==` and `hashCode` manually | `Failure` already uses `Equatable`; consistent pattern, less boilerplate | Adds `equatable` as an import (already a dependency) |
| `props => [data]` on `ApiSuccess` | Include `T` type in props | `Equatable` already checks `runtimeType`; `ApiSuccess<int>(1) != ApiSuccess<String>('1')` without extra work | None |

## Thinking steps
1. Read `api_result.dart` — sealed class with two final subtypes, no equality override
2. `Failure` already extends `Equatable` → same pattern for `ApiResult`
3. `ApiSuccess.props => [data]` — the data is the identity; `ApiFailure.props => [failure]` — the failure type + its own props decide equality
4. Added 4 tests covering same-data equal, different-data not-equal, same-failure equal, cross-type not-equal
5. Ran 507 tests — all pass, no regressions from the `Equatable` change

## Files
- `lib/core/result/api_result.dart` — `ApiResult extends Equatable`, `props` on both subtypes
- `test/core/result/api_result_test.dart` — 4 new equality tests added to existing file

## Principles & patterns
- **Value equality (Equatable)** — two `ApiSuccess(42)` are considered equal, which is what Bloc tests and state comparisons need — would be overkill on a class that is only compared by identity (e.g. a controller)
- **Sealed class hierarchy** — `Equatable` on the sealed parent so every subtype gets it; each subtype defines its own `props`

## Tests
- `should be equal when two ApiSuccess have the same data` — proves value equality works for the happy path
- `should not be equal when ApiSuccess data differs` — proves different data produces different results
- `should be equal when two ApiFailure have the same failure` — same logic for the error path
- `should not be equal when ApiSuccess and ApiFailure compared` — proves cross-type comparison is not equal (success != failure)

## Quiz
1. What would happen if `ApiSuccess` did NOT override `props`? (Hint: `Equatable` base class returns `[]` for props by default)
2. Why is `List<Object?>` used for `props` instead of `List<Object>`? When would a `null` value end up in props?
3. `ApiFailure.props` returns `[failure]`. Since `Failure` itself extends `Equatable`, how does nested equality work — does Equatable compare the inner `Failure` by value or identity?

## Diff

````diff
diff --git a/lib/core/result/api_result.dart b/lib/core/result/api_result.dart
index 023d8c6..5311235 100644
--- a/lib/core/result/api_result.dart
+++ b/lib/core/result/api_result.dart
@@ -1,6 +1,8 @@
+import 'package:equatable/equatable.dart';
+
 import '../error/failure.dart';
 
-sealed class ApiResult<T> {
+sealed class ApiResult<T> extends Equatable {
   const ApiResult();
 }
 
@@ -8,10 +10,16 @@ final class ApiSuccess<T> extends ApiResult<T> {
   const ApiSuccess(this.data);
 
   final T data;
+
+  @override
+  List<Object?> get props => [data];
 }
 
 final class ApiFailure<T> extends ApiResult<T> {
   const ApiFailure(this.failure);
 
   final Failure failure;
+
+  @override
+  List<Object?> get props => [failure];
 }
diff --git a/test/core/result/api_result_test.dart b/test/core/result/api_result_test.dart
index 90aad67..f1b0145 100644
--- a/test/core/result/api_result_test.dart
+++ b/test/core/result/api_result_test.dart
@@ -20,4 +20,36 @@ void main() {
       );
     });
   });
+
+  group('ApiSuccess equality', () {
+    test('should be equal when two ApiSuccess have the same data', () {
+      const a = ApiSuccess(42);
+      const b = ApiSuccess(42);
+
+      expect(a, b);
+    });
+
+    test('should not be equal when ApiSuccess data differs', () {
+      const a = ApiSuccess(1);
+      const b = ApiSuccess(2);
+
+      expect(a, isNot(b));
+    });
+  });
+
+  group('ApiFailure equality', () {
+    test('should be equal when two ApiFailure have the same failure', () {
+      const a = ApiFailure<int>(NetworkFailure());
+      const b = ApiFailure<int>(NetworkFailure());
+
+      expect(a, b);
+    });
+
+    test('should not be equal when ApiSuccess and ApiFailure compared', () {
+      const success = ApiSuccess(1);
+      const failure = ApiFailure<int>(ServerFailure());
+
+      expect(success, isNot(failure));
+    });
+  });
 }
````
