# app_shell-04-26 — Phone normalize + blank phone → null

## Problem
- `restaurantPhone: ""` (or spaces) in `config/app` showed the call button on the maintenance page, and pressing it failed (review R5)
- `dial` only stripped spaces → a normal looking number like `(+20) 100-123-4567` failed the digit check

## Assumptions
- A blank phone means "the restaurant has no phone to show", not a broken config → the config still loads
- Allowed separators are only space, `-`, `(`, `)` — what people really type. Dots, slashes and letters still fail (→ existing snackbar)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Blank → `null` in `AppConfig.fromJson` (user, 2026-12-03) | Blank check in `maintenance_page.dart` · throw `FormatException` | Clean the value once at the boundary; every user of the phone only checks `null`; no logic in UI; a blank phone is not worth failing the whole config | `fromJson` now does a tiny normalization, not only parsing |
| Keep a non-blank value as is (no `trim()` of the result) | Store the trimmed value | `dial` strips spaces anyway; the smallest change | A display of the phone later may need its own formatting |
| Strip separators in `dial` with one `RegExp(r'[ ()-]')` | Normalize the phone in `fromJson` too | Dialing format is the launcher's concern; the config keeps the human-readable form | Two places know about "phone" rules (blank in domain, format in core) |
| A phone with letters still shows the button | Hide the button when the phone is invalid | Plan decision: no validation in the entity; failure is visible (snackbar), not silent | User may tap a button that fails |

## Thinking steps
1. Find where the bad value enters: `fromJson` (blank) and `dial` (format)
2. Split "missing" (blank → `null`) from "badly formatted" (separators → strip, letters → fail)
3. Put `-` last inside `[...]` so it is a literal, not a range
4. Mutation check: separators → space only, no blank mapping, no `trim()` → each test fails

## Files
- `lib/features/app_config/domain/entities/app_config.dart` — `_phone()` maps blank to `null`
- `lib/core/launcher/url_launcher_service.dart` — `_phoneSeparators` stripped before the digit check
- `test/features/app_config/domain/entities/app_config_test.dart` — 1 new test (`''`, `'   '`)
- `test/core/launcher/url_launcher_service_test.dart` — 1 new test

## Principles & patterns
- **Normalize at the boundary** — clean external data once when it enters, so the rest of the app trusts it — overkill when the value is used in one place only and the UI already guards it
- **Null as the one "absent" value** — avoid two meanings of "no phone" (`null` and `""`) — overkill if `""` meant something different from missing
- **Fail visibly** — a bad phone ends in the snackbar, not a hidden button with no reason

## Tests
- `should map a blank phone to null when fromJson has one` — `''` and spaces only (kills a missing `trim()`)
- `should dial when the phone has dashes and brackets` — `(+20) 100-123-4567` → `tel:+201001234567`
- Already covered: letters fail, `null` fails, leading `+` kept

## Quiz
1. Why map a blank phone to `null` instead of throwing like the version check in 04-23?
2. In `RegExp(r'[ ()-]')`, why must `-` be at the end?
3. Why not strip the separators in `fromJson` too?
4. What does the user see if `restaurantPhone` is `"call us"`?
5. Which input in the blank-phone test catches a `_phone` that forgets `trim()`?

## Diff

````diff
diff --git a/lib/core/launcher/url_launcher_service.dart b/lib/core/launcher/url_launcher_service.dart
index 0184bfc..e2f22b3 100644
--- a/lib/core/launcher/url_launcher_service.dart
+++ b/lib/core/launcher/url_launcher_service.dart
@@ -38,15 +38,17 @@ class UrlLauncherService {
   static const _androidStoreHosts = {'play.google.com'};
   static const _iosStoreHosts = {'apps.apple.com', 'itunes.apple.com'};
 
-  /// Opens the dialer with [phone]. Digits with an optional leading `+`.
+  /// Opens the dialer with [phone]. Digits with an optional leading `+`;
+  /// spaces, `-`, `(` and `)` are stripped first.
   Future<ApiResult<void>> dial(String? phone) {
-    final number = phone?.replaceAll(' ', '');
+    final number = phone?.replaceAll(_phoneSeparators, '');
     if (number == null || !_phonePattern.hasMatch(number)) {
       return Future.value(const ApiFailure(LaunchFailure()));
     }
     return _open(Uri(scheme: 'tel', path: number));
   }
 
+  static final _phoneSeparators = RegExp(r'[ ()-]');
   static final _phonePattern = RegExp(r'^\+?\d+$');
 
   Future<ApiResult<void>> _open(Uri uri) async {
diff --git a/lib/features/app_config/domain/entities/app_config.dart b/lib/features/app_config/domain/entities/app_config.dart
index 5017435..d4402c5 100644
--- a/lib/features/app_config/domain/entities/app_config.dart
+++ b/lib/features/app_config/domain/entities/app_config.dart
@@ -21,10 +21,14 @@ final class AppConfig extends Equatable {
       maintenanceReturnTime: json['maintenanceReturnTime'] as DateTime?,
       androidStoreUrl: json['androidStoreUrl'] as String?,
       iosStoreUrl: json['iosStoreUrl'] as String?,
-      restaurantPhone: json['restaurantPhone'] as String?,
+      restaurantPhone: _phone(json['restaurantPhone'] as String?),
     );
   }
 
+  /// A blank phone means "no phone", so callers only check for `null`.
+  static String? _phone(String? value) =>
+      value == null || value.trim().isEmpty ? null : value;
+
   /// Numeric parts only (`1`, `1.2`, `1.2.3`), so `compareVersions` can
   /// trust its input. Anything else fails the whole config loudly.
   static String _version(Map<String, dynamic> json, String key) {
diff --git a/test/core/launcher/url_launcher_service_test.dart b/test/core/launcher/url_launcher_service_test.dart
index 3925213..9da9e07 100644
--- a/test/core/launcher/url_launcher_service_test.dart
+++ b/test/core/launcher/url_launcher_service_test.dart
@@ -184,6 +184,15 @@ void main() {
       ]);
     });
 
+    test('should dial when the phone has dashes and brackets', () async {
+      final launch = _FakeLaunch();
+
+      final result = await _service(launch).dial('(+20) 100-123-4567');
+
+      expect(result, const ApiSuccess<void>(null));
+      expect(launch.calls.single.$1, Uri.parse('tel:+201001234567'));
+    });
+
     test('should fail without launching when phone is null', () async {
       final launch = _FakeLaunch();
 
diff --git a/test/features/app_config/domain/entities/app_config_test.dart b/test/features/app_config/domain/entities/app_config_test.dart
index 8227aaf..b0d517f 100644
--- a/test/features/app_config/domain/entities/app_config_test.dart
+++ b/test/features/app_config/domain/entities/app_config_test.dart
@@ -116,6 +116,19 @@ void main() {
       });
     }
 
+    test('should map a blank phone to null when fromJson has one', () {
+      for (final phone in ['', '   ']) {
+        final json = Map<String, dynamic>.of(completeJson)
+          ..['restaurantPhone'] = phone;
+
+        expect(
+          AppConfig.fromJson(json).restaurantPhone,
+          isNull,
+          reason: '"$phone" should be null',
+        );
+      }
+    });
+
     test('should accept versions with one to many numeric parts', () {
       for (final version in ['1', '1.0', '1.0.0', '10.20.30.4']) {
         final json = Map<String, dynamic>.of(completeJson)
````
