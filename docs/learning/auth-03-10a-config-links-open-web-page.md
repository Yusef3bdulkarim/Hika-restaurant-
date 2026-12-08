# auth-03-10a — Terms + privacy links (data half)

## Problem
- Signup terms line needs real links, but the URLs live in `config/app` and must be opened safely
- This half adds the config fields + a safe "open web page" call; the page uses them in 10b

## Assumptions
- Task split 10a (data) / 10b (page) per the plan note, half a task per chat
- `openWebPage` uses `LaunchMode.externalApplication` (browser app) like store / dialer — not an in-app browser view
- No host allow-list for web pages (unlike the store): terms / privacy can live on any https site we own later
- Seed (`functions/seed/seed-config.ts`) gets both fields `null`; real dev / prod `config/app` docs are ops (user, before 11 device check)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Blank URL → `null` in `fromJson` | keep `''`, check in the page | callers check only `null`; same rule as the phone | entity has one more rule to test |
| Rename `_phone` → `_nonBlank` | copy it as `_url` | one helper, 3 users now, name matches what it does | touches an old line |
| `openWebPage` rejects non-https + empty host | accept any `Uri.tryParse` result | config could be tampered: `javascript:`, `tel:`, `http` must never open | a real http page would be refused (we will not have one) |
| Return `ApiResult<void>` (`LaunchFailure`) | throw / return `bool` | same shape as `openStore` / `dial`, page maps it to a snackbar in 10b | none |

## Thinking steps
1. Plan says: nullable fields, blank → null, https only, failure → `LaunchFailure`
2. Entity: reuse the existing blank rule instead of a second helper
3. Launcher: parse after trim → check scheme + host → reuse private `_open` (catches throw + `false`)
4. Tests: extend existing loops (type / props / omit) so new fields cannot be forgotten; new group for `openWebPage`
5. Mutations: remove host check, remove https check, drop `_nonBlank` on terms, drop `privacyUrl` from props → each failed a test

## Files
- `lib/features/app_config/domain/entities/app_config.dart` — `termsUrl`, `privacyUrl` + `_nonBlank`
- `lib/core/launcher/url_launcher_service.dart` — `openWebPage(String?)`
- `functions/seed/seed-config.ts` — emulator seed has both fields `null`
- `test/features/app_config/domain/entities/app_config_test.dart` — new fields in parse / omit / type / props loops + blank test
- `test/core/launcher/url_launcher_service_test.dart` — `openWebPage` group (6 tests)

## Principles & patterns
- **Validate at the boundary** — URL from remote config checked before launch — overkill for a hard-coded constant URL
- **Normalize early** (blank → null) — in `fromJson`, so UI has one check — overkill if blank meant something different from missing
- **Reuse a private seam** (`_open`) — one place catches launch errors for all 3 targets

## Tests
- `should open the trimmed url when it is https` — happy path + trim + mode
- `null` / blank / not https (`http`, `javascript:`, `tel:`) / https with no host — each fails and never calls launch
- `should fail when launch returns false` — no browser on device → failure, not silent success
- entity: parse, omit → null, wrong type throws, props include both, blank → null
- Not tested: `launch` throwing for `openWebPage` — same `_open` path already covered by the `openStore` throw test

## Quiz
1. Why is `uri.host.isEmpty` needed when the scheme is already `https`?
2. Why map blank → `null` in the entity instead of in the signup page?
3. `openStore` has a host allow-list but `openWebPage` does not — what risk does that leave, and when would you add one?
4. Which existing test would catch forgetting `privacyUrl` in `props`, and why does a loop help here?
5. Why does `openWebPage` return `ApiResult<void>` instead of throwing?

## Diff
````diff
diff --git a/functions/seed/seed-config.ts b/functions/seed/seed-config.ts
index e6e7869..ee0434a 100644
--- a/functions/seed/seed-config.ts
+++ b/functions/seed/seed-config.ts
@@ -16,6 +16,8 @@ const configData = {
   androidStoreUrl: null,
   iosStoreUrl: null,
   restaurantPhone: null,
+  termsUrl: null,
+  privacyUrl: null,
 };
 
 await db.doc('config/app').set(configData);
diff --git a/lib/core/launcher/url_launcher_service.dart b/lib/core/launcher/url_launcher_service.dart
index e2f22b3..57f0cd6 100644
--- a/lib/core/launcher/url_launcher_service.dart
+++ b/lib/core/launcher/url_launcher_service.dart
@@ -7,7 +7,8 @@ import '../result/api_result.dart';
 /// Same shape as `launchUrl` from `url_launcher`; a seam for tests.
 typedef LaunchUrl = Future<bool> Function(Uri url, {LaunchMode mode});
 
-/// Opens external apps: the store page for this platform and the dialer.
+/// Opens external apps: the store page for this platform, the dialer and
+/// web pages.
 /// Targets come from remote config, so they are validated before launch.
 class UrlLauncherService {
   const UrlLauncherService({required this.platform, this.launch = launchUrl});
@@ -48,6 +49,16 @@ class UrlLauncherService {
     return _open(Uri(scheme: 'tel', path: number));
   }
 
+  /// Opens [url] in the browser. Only `https` links with a host are
+  /// accepted, so a tampered config cannot open other schemes.
+  Future<ApiResult<void>> openWebPage(String? url) {
+    final uri = url == null ? null : Uri.tryParse(url.trim());
+    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
+      return Future.value(const ApiFailure(LaunchFailure()));
+    }
+    return _open(uri);
+  }
+
   static final _phoneSeparators = RegExp(r'[ ()-]');
   static final _phonePattern = RegExp(r'^\+?\d+$');
 
diff --git a/lib/features/app_config/domain/entities/app_config.dart b/lib/features/app_config/domain/entities/app_config.dart
index 2fad17a..bb0d357 100644
--- a/lib/features/app_config/domain/entities/app_config.dart
+++ b/lib/features/app_config/domain/entities/app_config.dart
@@ -10,6 +10,8 @@ final class AppConfig extends Equatable {
     this.androidStoreUrl,
     this.iosStoreUrl,
     this.restaurantPhone,
+    this.termsUrl,
+    this.privacyUrl,
   });
 
   factory AppConfig.fromJson(Map<String, dynamic> json) {
@@ -21,12 +23,14 @@ final class AppConfig extends Equatable {
       maintenanceReturnTime: json['maintenanceReturnTime'] as DateTime?,
       androidStoreUrl: json['androidStoreUrl'] as String?,
       iosStoreUrl: json['iosStoreUrl'] as String?,
-      restaurantPhone: _phone(json['restaurantPhone'] as String?),
+      restaurantPhone: _nonBlank(json['restaurantPhone'] as String?),
+      termsUrl: _nonBlank(json['termsUrl'] as String?),
+      privacyUrl: _nonBlank(json['privacyUrl'] as String?),
     );
   }
 
-  /// A blank phone means "no phone", so callers only check for `null`.
-  static String? _phone(String? value) =>
+  /// A blank value means "not set", so callers only check for `null`.
+  static String? _nonBlank(String? value) =>
       value == null || value.trim().isEmpty ? null : value;
 
   /// Numeric parts only (`1`, `1.2`, `1.2.3`), so `compareVersions` can
@@ -50,6 +54,8 @@ final class AppConfig extends Equatable {
   final String? androidStoreUrl;
   final String? iosStoreUrl;
   final String? restaurantPhone;
+  final String? termsUrl;
+  final String? privacyUrl;
 
   @override
   List<Object?> get props => [
@@ -61,5 +67,7 @@ final class AppConfig extends Equatable {
     androidStoreUrl,
     iosStoreUrl,
     restaurantPhone,
+    termsUrl,
+    privacyUrl,
   ];
 }
diff --git a/test/core/launcher/url_launcher_service_test.dart b/test/core/launcher/url_launcher_service_test.dart
index 9da9e07..4c2efe8 100644
--- a/test/core/launcher/url_launcher_service_test.dart
+++ b/test/core/launcher/url_launcher_service_test.dart
@@ -217,4 +217,68 @@ void main() {
       expect(result, const ApiFailure<void>(LaunchFailure()));
     });
   });
+
+  group('UrlLauncherService.openWebPage', () {
+    const terms = 'https://hika.app/terms';
+
+    test('should open the trimmed url when it is https', () async {
+      final launch = _FakeLaunch();
+
+      final result = await _service(launch).openWebPage(' $terms ');
+
+      expect(result, const ApiSuccess<void>(null));
+      expect(launch.calls, [
+        (Uri.parse(terms), LaunchMode.externalApplication),
+      ]);
+    });
+
+    test('should fail without launching when url is null', () async {
+      final launch = _FakeLaunch();
+
+      final result = await _service(launch).openWebPage(null);
+
+      expect(result, const ApiFailure<void>(LaunchFailure()));
+      expect(launch.calls, isEmpty);
+    });
+
+    test('should fail without launching when url is blank', () async {
+      final launch = _FakeLaunch();
+
+      final result = await _service(launch).openWebPage('   ');
+
+      expect(result, const ApiFailure<void>(LaunchFailure()));
+      expect(launch.calls, isEmpty);
+    });
+
+    test('should fail without launching when url is not https', () async {
+      for (final url in [
+        'http://hika.app/terms',
+        'javascript:alert(1)',
+        'tel:0100',
+      ]) {
+        final launch = _FakeLaunch();
+
+        final result = await _service(launch).openWebPage(url);
+
+        expect(result, const ApiFailure<void>(LaunchFailure()), reason: url);
+        expect(launch.calls, isEmpty, reason: url);
+      }
+    });
+
+    test('should fail without launching when https url has no host', () async {
+      final launch = _FakeLaunch();
+
+      final result = await _service(launch).openWebPage('https:///terms');
+
+      expect(result, const ApiFailure<void>(LaunchFailure()));
+      expect(launch.calls, isEmpty);
+    });
+
+    test('should fail when launch returns false', () async {
+      final result = await _service(_FakeLaunch(result: false))
+          .openWebPage(terms);
+
+      expect(result, const ApiFailure<void>(LaunchFailure()));
+    });
+  });
 }
diff --git a/test/features/app_config/domain/entities/app_config_test.dart b/test/features/app_config/domain/entities/app_config_test.dart
index 37efe59..caeca5f 100644
--- a/test/features/app_config/domain/entities/app_config_test.dart
+++ b/test/features/app_config/domain/entities/app_config_test.dart
@@ -12,6 +12,8 @@ void main() {
         'https://play.google.com/store/apps/details?id=com.hika.app',
     'iosStoreUrl': 'https://apps.apple.com/app/id123456789',
     'restaurantPhone': '+201000000000',
+    'termsUrl': 'https://hika.app/terms',
+    'privacyUrl': 'https://hika.app/privacy',
   };
 
   group('AppConfig.fromJson', () {
@@ -29,6 +31,8 @@ void main() {
       );
       expect(config.iosStoreUrl, 'https://apps.apple.com/app/id123456789');
       expect(config.restaurantPhone, '+201000000000');
+      expect(config.termsUrl, 'https://hika.app/terms');
+      expect(config.privacyUrl, 'https://hika.app/privacy');
     });
 
     test('should default optional fields to null when fromJson omits them', () {
@@ -37,7 +41,9 @@ void main() {
         ..remove('maintenanceReturnTime')
         ..remove('androidStoreUrl')
         ..remove('iosStoreUrl')
-        ..remove('restaurantPhone');
+        ..remove('restaurantPhone')
+        ..remove('termsUrl')
+        ..remove('privacyUrl');
 
       final config = AppConfig.fromJson(json);
 
@@ -46,15 +52,19 @@ void main() {
       expect(config.androidStoreUrl, isNull);
       expect(config.iosStoreUrl, isNull);
       expect(config.restaurantPhone, isNull);
+      expect(config.termsUrl, isNull);
+      expect(config.privacyUrl, isNull);
     });
 
     test(
-      'should throw when fromJson has a store or phone field of wrong type',
+      'should throw when fromJson has an optional link or phone of wrong type',
       () {
         for (final field in [
           'androidStoreUrl',
           'iosStoreUrl',
           'restaurantPhone',
+          'termsUrl',
+          'privacyUrl',
         ]) {
           final json = Map<String, dynamic>.of(completeJson)..[field] = 201000;
 
@@ -84,13 +94,15 @@ void main() {
       expect(AppConfig.fromJson(json), isNot(AppConfig.fromJson(completeJson)));
     });
 
-    test('should not be equal when only the store or phone fields differ', () {
+    test('should not be equal when only a link or phone field differs', () {
       final config = AppConfig.fromJson(completeJson);
 
       for (final field in [
         'androidStoreUrl',
         'iosStoreUrl',
         'restaurantPhone',
+        'termsUrl',
+        'privacyUrl',
       ]) {
         final json = Map<String, dynamic>.of(completeJson)..remove(field);
 
@@ -145,6 +157,22 @@ void main() {
       }
     });
 
+    test(
+      'should map a blank terms or privacy url to null when fromJson has one',
+      () {
+        for (final url in ['', '   ']) {
+          final json = Map<String, dynamic>.of(completeJson)
+            ..['termsUrl'] = url
+            ..['privacyUrl'] = url;
+
+          final config = AppConfig.fromJson(json);
+
+          expect(config.termsUrl, isNull, reason: '"$url" should be null');
+          expect(config.privacyUrl, isNull, reason: '"$url" should be null');
+        }
+      },
+    );
+
     test('should accept versions with one to many numeric parts', () {
       for (final version in [
         '1',
````
