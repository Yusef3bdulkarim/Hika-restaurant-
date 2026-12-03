# app_shell-04-28 — Re-review nits N1 + N3

## Problem
- N1: version regex `^\d+(\.\d+)*$` accepted any digit run → a part above 2^63 makes `int.parse` throw inside `compareVersions` → `SplashBloc` handler errors → splash stays on loading forever
- N3: the welcome failure test checked only the navigation, not that `markFirstLaunchDone` was really called

## Assumptions
- No real version part needs more than 9 digits (9 digits still fit in a 32-bit int → safe on every platform, web included)
- N2 (tab / nbsp in phone) skipped by the user: very unlikely, and the failure is visible (snackbar)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Cap each part at 9 digits in the `fromJson` regex | `int.tryParse` + fallback in `compareVersions` · `try/catch` in `SplashBloc` | Same gate as R1: bad config fails loudly at the boundary → existing error / home flow; no silent default | A legit 10-digit part (never seen) would be rejected |
| `verify(...).called(1)` in the failure test | Leave it (decision is already pinned by `expect`) | The test now proves the write was tried, not only the outcome | — |

## Thinking steps
1. Follow the bad value: Firestore → `fromJson` (passes) → `compareVersions` → `int.parse` throws → uncaught in the handler
2. Fix the root cause at the boundary that already validates versions, not where it crashes
3. Test both sides of the limit: 10 digits rejected, 9 digits accepted
4. Mutation check: old regex back → the new test fails (2 cases) ✓

## Files
- `lib/features/app_config/domain/entities/app_config.dart` — regex `\d{1,9}` + doc line
- `test/features/app_config/domain/entities/app_config_test.dart` — new reject test per field, `123456789.0` in the accept list
- `test/features/app_config/presentation/bloc/welcome_bloc_test.dart` — `verify` in the failure test

## Principles & patterns
- **Boundary tests** — test just inside and just outside a limit (9 / 10 digits) — overkill when the limit is not a rule of its own
- **Fix at the source, not the symptom** — one validation point instead of `try/catch` everywhere versions are compared
- **Verify interactions that are the point of the code** — overkill for calls that do not matter to the behavior

## Tests
- `should throw FormatException when a $field part has more than 9 digits` (×2 fields) — `1234567890`, `1.9999999999999999999`
- `should accept versions with one to many numeric parts` — `123456789.0` added (upper bound)
- `should navigate home when marking first launch fails` — now verifies the call
- analyze clean · 681 tests pass

## Quiz
1. Why did a huge version number leave the splash on loading and not on the error page?
2. Why fix it in `fromJson` and not with `int.tryParse` in `compareVersions`?
3. Why 9 digits and not 18?
4. Which two inputs test the limit, and why both?
5. What bug could the old N3 test miss that the new one catches?

## Diff

````diff
diff --git a/lib/features/app_config/domain/entities/app_config.dart b/lib/features/app_config/domain/entities/app_config.dart
index d4402c5..2fad17a 100644
--- a/lib/features/app_config/domain/entities/app_config.dart
+++ b/lib/features/app_config/domain/entities/app_config.dart
@@ -30,7 +30,8 @@ final class AppConfig extends Equatable {
       value == null || value.trim().isEmpty ? null : value;
 
   /// Numeric parts only (`1`, `1.2`, `1.2.3`), so `compareVersions` can
-  /// trust its input. Anything else fails the whole config loudly.
+  /// trust its input. Up to 9 digits per part, so `int.parse` never
+  /// overflows. Anything else fails the whole config loudly.
   static String _version(Map<String, dynamic> json, String key) {
     final value = json[key] as String;
     if (!_versionPattern.hasMatch(value)) {
@@ -39,7 +40,7 @@ final class AppConfig extends Equatable {
     return value;
   }
 
-  static final _versionPattern = RegExp(r'^\d+(\.\d+)*$');
+  static final _versionPattern = RegExp(r'^\d{1,9}(\.\d{1,9})*$');
 
   final String minSupportedVersion;
   final String latestVersion;
diff --git a/test/features/app_config/domain/entities/app_config_test.dart b/test/features/app_config/domain/entities/app_config_test.dart
index b0d517f..37efe59 100644
--- a/test/features/app_config/domain/entities/app_config_test.dart
+++ b/test/features/app_config/domain/entities/app_config_test.dart
@@ -114,6 +114,22 @@ void main() {
           );
         }
       });
+
+      test(
+        'should throw FormatException when a $field part has more than 9 digits',
+        () {
+          for (final version in ['1234567890', '1.9999999999999999999']) {
+            final json = Map<String, dynamic>.of(completeJson)
+              ..[field] = version;
+
+            expect(
+              () => AppConfig.fromJson(json),
+              throwsA(isA<FormatException>()),
+              reason: '"$version" should be rejected',
+            );
+          }
+        },
+      );
     }
 
     test('should map a blank phone to null when fromJson has one', () {
@@ -130,7 +146,13 @@ void main() {
     });
 
     test('should accept versions with one to many numeric parts', () {
-      for (final version in ['1', '1.0', '1.0.0', '10.20.30.4']) {
+      for (final version in [
+        '1',
+        '1.0',
+        '1.0.0',
+        '10.20.30.4',
+        '123456789.0',
+      ]) {
         final json = Map<String, dynamic>.of(completeJson)
           ..['minSupportedVersion'] = version
           ..['latestVersion'] = version;
diff --git a/test/features/app_config/presentation/bloc/welcome_bloc_test.dart b/test/features/app_config/presentation/bloc/welcome_bloc_test.dart
index 0dd944c..19b6711 100644
--- a/test/features/app_config/presentation/bloc/welcome_bloc_test.dart
+++ b/test/features/app_config/presentation/bloc/welcome_bloc_test.dart
@@ -50,6 +50,9 @@ void main() {
       },
       act: (bloc) => bloc.add(const StartApp()),
       expect: () => [const WelcomeNavigateHome()],
+      verify: (_) {
+        verify(() => mockMarkFirstLaunchDone(const NoParams())).called(1);
+      },
     );
   });
 }
````
