# foundation-03-03 — Firebase exception → Failure mapper

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Every Firebase data source will catch `FirebaseException`. Without one shared mapping, each repository would translate error codes differently and some would leak raw codes.

## Assumptions
- Verified in the package sources: `FirebaseAuthException` and `FirebaseFunctionsException` both `extend FirebaseException` → one mapper covers all SDKs.
- Auth-specific codes (`wrong-password`, `user-disabled`…) → `ServerFailure` for now; E3 adds `AuthFailure` and maps them before falling back to this function.
- `unauthenticated` → `ServerFailure` for now; E3 decides (likely session-expired → `AuthFailure`).

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Map by `e.code` with a `switch` expression | Map by exception class / `e.plugin` | Codes are shared across SDKs (`unavailable`, `permission-denied`…); one table | Same code could mean slightly different things per SDK |
| Network group: `unavailable`, `network-request-failed`, `deadline-exceeded` | Only `unavailable` | Firestore/Functions use `unavailable`/`deadline-exceeded`, Auth uses `network-request-failed` | A slow server timeout shows as "offline" |
| `RateLimitFailure()` without `retryAfter` | Parse a time | Firebase codes don't carry a retry time; server-side limits (E3 callables) can return it later | UI shows a generic "try later" |
| Fallback `ServerFailure` | Throw / `UnexpectedFailure` | Decision 3 of sub-feature 02 | — |
| Top-level pure function | Class with `call` | Stateless mapping; no DI needed | — |

## Thinking steps
1. Confirm the class hierarchy before relying on it.
2. Group codes by what the **user** should see (offline / not allowed / missing / slow down / generic).
3. Default everything else to `ServerFailure` — never throw from the mapper.
4. Table-driven tests: one `test()` per code.

## Files
- `lib/core/firebase/firebase_failure_mapper.dart` — the mapping.
- `test/core/firebase/firebase_failure_mapper_test.dart` — 10 table-driven tests.

## Principles & patterns
- **Error boundary** — technical errors stop at the data layer; only `Failure` types go up.
- **Single source of truth** — one table for all repositories — overkill with one data source.
- **Total function** — every input has an output (wildcard `_`), so the mapper itself can't crash.

## Tests
- One generated `test()` per code (10 tests) from a code → expected `Failure` table — a wrong code is named in the failing test (changed after review: loops inside one test hid later failures).
- `unauthenticated` and `wrong-password` pinned to `ServerFailure` — E3 must change these tests on purpose when it adds `AuthFailure`.
- Not tested: real SDK exceptions — the mapper only reads `code`, which `FirebaseException(plugin:, code:)` reproduces exactly.

## Quiz
1. Why can one function handle Auth, Firestore and Functions errors?
2. What does the user see for `deadline-exceeded`, and is that the right message?
3. Why must the mapper never throw?
4. Where will `wrong-password` be handled in E3, and in what order relative to this mapper?
5. Why is the `_` case important in this `switch`?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Backfilled from commit(s): 946e7fa e5c1bbf. -->

### 946e7fa — feat(firebase): map Firebase exceptions to typed failures

````diff
diff --git a/lib/core/firebase/firebase_failure_mapper.dart b/lib/core/firebase/firebase_failure_mapper.dart
new file mode 100644
index 0000000..ea1280f
--- /dev/null
+++ b/lib/core/firebase/firebase_failure_mapper.dart
@@ -0,0 +1,16 @@
+import 'package:firebase_core/firebase_core.dart';
+
+import '../error/failure.dart';
+
+/// Maps any Firebase SDK error (Firestore, Auth, Functions, Storage — all
+/// extend [FirebaseException]) to a typed [Failure]. Unknown codes →
+/// [ServerFailure].
+Failure mapFirebaseException(FirebaseException e) => switch (e.code) {
+  'unavailable' ||
+  'network-request-failed' ||
+  'deadline-exceeded' => const NetworkFailure(),
+  'permission-denied' => const PermissionFailure(),
+  'not-found' => const NotFoundFailure(),
+  'resource-exhausted' || 'too-many-requests' => const RateLimitFailure(),
+  _ => const ServerFailure(),
+};
diff --git a/test/core/firebase/firebase_failure_mapper_test.dart b/test/core/firebase/firebase_failure_mapper_test.dart
new file mode 100644
index 0000000..b55e296
--- /dev/null
+++ b/test/core/firebase/firebase_failure_mapper_test.dart
@@ -0,0 +1,56 @@
+import 'package:firebase_core/firebase_core.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/error/failure.dart';
+import 'package:hika_app/core/firebase/firebase_failure_mapper.dart';
+
+FirebaseException exceptionWith(String code) =>
+    FirebaseException(plugin: 'test', code: code);
+
+void main() {
+  group('mapFirebaseException', () {
+    test('should return NetworkFailure when code is a network error', () {
+      for (final code in [
+        'unavailable',
+        'network-request-failed',
+        'deadline-exceeded',
+      ]) {
+        expect(
+          mapFirebaseException(exceptionWith(code)),
+          const NetworkFailure(),
+          reason: code,
+        );
+      }
+    });
+
+    test('should return PermissionFailure when code is permission-denied', () {
+      expect(
+        mapFirebaseException(exceptionWith('permission-denied')),
+        const PermissionFailure(),
+      );
+    });
+
+    test('should return NotFoundFailure when code is not-found', () {
+      expect(
+        mapFirebaseException(exceptionWith('not-found')),
+        const NotFoundFailure(),
+      );
+    });
+
+    test('should return RateLimitFailure when code is a rate-limit error', () {
+      for (final code in ['resource-exhausted', 'too-many-requests']) {
+        expect(
+          mapFirebaseException(exceptionWith(code)),
+          const RateLimitFailure(),
+          reason: code,
+        );
+      }
+    });
+
+    test('should return ServerFailure when code is unknown', () {
+      expect(
+        mapFirebaseException(exceptionWith('internal')),
+        const ServerFailure(),
+      );
+    });
+  });
+}
````

### e5c1bbf — test(firebase): one test per mapped code and sync progress (only this task's files)

````diff
diff --git a/test/core/firebase/firebase_failure_mapper_test.dart b/test/core/firebase/firebase_failure_mapper_test.dart
index b55e296..0188c70 100644
--- a/test/core/firebase/firebase_failure_mapper_test.dart
+++ b/test/core/firebase/firebase_failure_mapper_test.dart
@@ -8,49 +8,24 @@ FirebaseException exceptionWith(String code) =>
 
 void main() {
   group('mapFirebaseException', () {
-    test('should return NetworkFailure when code is a network error', () {
-      for (final code in [
-        'unavailable',
-        'network-request-failed',
-        'deadline-exceeded',
-      ]) {
-        expect(
-          mapFirebaseException(exceptionWith(code)),
-          const NetworkFailure(),
-          reason: code,
-        );
-      }
-    });
+    const expected = <String, Failure>{
+      'unavailable': NetworkFailure(),
+      'network-request-failed': NetworkFailure(),
+      'deadline-exceeded': NetworkFailure(),
+      'permission-denied': PermissionFailure(),
+      'not-found': NotFoundFailure(),
+      'resource-exhausted': RateLimitFailure(),
+      'too-many-requests': RateLimitFailure(),
+      // Until E3 adds AuthFailure, these fall back to ServerFailure on purpose.
+      'unauthenticated': ServerFailure(),
+      'wrong-password': ServerFailure(),
+      'internal': ServerFailure(),
+    };
 
-    test('should return PermissionFailure when code is permission-denied', () {
-      expect(
-        mapFirebaseException(exceptionWith('permission-denied')),
-        const PermissionFailure(),
-      );
-    });
-
-    test('should return NotFoundFailure when code is not-found', () {
-      expect(
-        mapFirebaseException(exceptionWith('not-found')),
-        const NotFoundFailure(),
-      );
-    });
-
-    test('should return RateLimitFailure when code is a rate-limit error', () {
-      for (final code in ['resource-exhausted', 'too-many-requests']) {
-        expect(
-          mapFirebaseException(exceptionWith(code)),
-          const RateLimitFailure(),
-          reason: code,
-        );
-      }
-    });
-
-    test('should return ServerFailure when code is unknown', () {
-      expect(
-        mapFirebaseException(exceptionWith('internal')),
-        const ServerFailure(),
-      );
-    });
+    for (final MapEntry(key: code, value: failure) in expected.entries) {
+      test('should return ${failure.runtimeType} when code is $code', () {
+        expect(mapFirebaseException(exceptionWith(code)), failure);
+      });
+    }
   });
 }
````
