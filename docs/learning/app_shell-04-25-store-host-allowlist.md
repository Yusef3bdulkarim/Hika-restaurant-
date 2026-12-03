# app_shell-04-25 — Store host allowlist

## Problem
- `openStore` accepted any `https` link from `config/app` → a tampered or mis-edited config could send users to any site (review R4)

## Assumptions
- Store links only ever point to `play.google.com` (Android) and `apps.apple.com` / `itunes.apple.com` (iOS)
- Checked: dev + prod `config/app` `androidStoreUrl` already use `play.google.com` → no config change needed

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Exact host match (`Set.contains(uri.host)`) | `endsWith('google.com')`, `contains('play.google')` | Look-alike hosts (`play.google.com.evil.com`) pass a suffix / substring check | A new official host (e.g. a short link) needs a code change |
| Host set per platform, picked in the same `switch` as the url (record `(raw, hosts)`) | One shared set for both stores | An Apple link on Android would be useless; per-platform is stricter | Two small constants instead of one |
| Allowlist in `core` service | Validate in `AppConfig.fromJson` | The service is the last gate before leaving the app; config stays loadable even with a bad link | A bad link is found only when the button is pressed (→ existing error line) |

## Thinking steps
1. The risk is the place where a string from the network becomes an opened URL → guard there
2. Allowlist (known good) beats denylist (known bad)
3. Compare the parsed `Uri.host` (lowercased by `Uri`) — never the raw string
4. Tests for each way around the guard: other host, look-alike host, wrong platform's store, plus the second iOS host

## Files
- `lib/core/launcher/url_launcher_service.dart` — per-platform host allowlist in `openStore`
- `test/core/launcher/url_launcher_service_test.dart` — 5 new tests

## Principles & patterns
- **Allowlist / validate external input** — config comes from the server, so it is untrusted — overkill for URLs the app builds itself
- **Records + switch expression** — return two values from one `switch` with no helper class — overkill if only one value varies
- **Defense in depth** — Firestore rules already block writes; this guards against an admin mistake or a leaked key

## Tests
- `should fail without launching when android store host is not allowed` — basic allowlist on Android
- `should fail without launching when ios store host is not allowed` — same on iOS
- `should fail without launching when the host only starts with an allowed host` — kills `startsWith` / `contains` (mutation checked)
- `should fail without launching when android gets an apple store url` — host sets are per platform
- `should open ios url when host is itunes.apple.com` — the second iOS host is really allowed
- Not tested: upper-case host (`Uri` lowercases it, that is SDK behavior), ports / userinfo (host still exact)

## Quiz
1. Why is `uri.host.endsWith('play.google.com')` not safe? Give a host that passes it
2. Why compare `uri.host` and not search the raw string?
3. What does the user see if the config holds a non-allowed store link?
4. When would you move this check into `AppConfig.fromJson` instead?
5. What does the `(raw, hosts)` record save compared with two separate `switch`es?

## Diff

````diff
diff --git a/lib/core/launcher/url_launcher_service.dart b/lib/core/launcher/url_launcher_service.dart
index 9b303dc..0184bfc 100644
--- a/lib/core/launcher/url_launcher_service.dart
+++ b/lib/core/launcher/url_launcher_service.dart
@@ -16,23 +16,28 @@ class UrlLauncherService {
   final LaunchUrl launch;
 
   /// Opens [androidUrl] on Android and [iosUrl] on iOS.
-  /// Only `https` links are accepted.
+  /// Only `https` links to the platform's official store host are accepted,
+  /// so a tampered config cannot send users to another site.
   Future<ApiResult<void>> openStore({
     required String? androidUrl,
     required String? iosUrl,
   }) {
-    final raw = switch (platform) {
-      TargetPlatform.android => androidUrl,
-      TargetPlatform.iOS => iosUrl,
-      _ => null,
+    final (raw, hosts) = switch (platform) {
+      TargetPlatform.android => (androidUrl, _androidStoreHosts),
+      TargetPlatform.iOS => (iosUrl, _iosStoreHosts),
+      _ => (null, const <String>{}),
     };
     final uri = raw == null ? null : Uri.tryParse(raw.trim());
-    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
+    if (uri == null || uri.scheme != 'https' || !hosts.contains(uri.host)) {
       return Future.value(const ApiFailure(LaunchFailure()));
     }
     return _open(uri);
   }
 
+  // Exact host match: `endsWith` / `contains` would let look-alike hosts in.
+  static const _androidStoreHosts = {'play.google.com'};
+  static const _iosStoreHosts = {'apps.apple.com', 'itunes.apple.com'};
+
   /// Opens the dialer with [phone]. Digits with an optional leading `+`.
   Future<ApiResult<void>> dial(String? phone) {
     final number = phone?.replaceAll(' ', '');
diff --git a/test/core/launcher/url_launcher_service_test.dart b/test/core/launcher/url_launcher_service_test.dart
index 58a810f..3925213 100644
--- a/test/core/launcher/url_launcher_service_test.dart
+++ b/test/core/launcher/url_launcher_service_test.dart
@@ -77,6 +77,73 @@ void main() {
       expect(launch.calls, isEmpty);
     });
 
+    test(
+      'should fail without launching when android store host is not allowed',
+      () async {
+        final launch = _FakeLaunch();
+
+        final result = await _service(launch).openStore(
+          androidUrl: 'https://evil.com/store/apps/details?id=com.hika.app',
+          iosUrl: _ios,
+        );
+
+        expect(result, const ApiFailure<void>(LaunchFailure()));
+        expect(launch.calls, isEmpty);
+      },
+    );
+
+    test(
+      'should fail without launching when ios store host is not allowed',
+      () async {
+        final launch = _FakeLaunch();
+
+        final result = await _service(
+          launch,
+          platform: TargetPlatform.iOS,
+        ).openStore(androidUrl: _android, iosUrl: 'https://evil.com/app/id1');
+
+        expect(result, const ApiFailure<void>(LaunchFailure()));
+        expect(launch.calls, isEmpty);
+      },
+    );
+
+    test('should fail without launching when the host only starts with an allowed host', () async {
+      final launch = _FakeLaunch();
+
+      final result = await _service(launch).openStore(
+        androidUrl: 'https://play.google.com.evil.com/store/apps',
+        iosUrl: null,
+      );
+
+      expect(result, const ApiFailure<void>(LaunchFailure()));
+      expect(launch.calls, isEmpty);
+    });
+
+    test(
+      'should fail without launching when android gets an apple store url',
+      () async {
+        final launch = _FakeLaunch();
+
+        final result = await _service(launch)
+            .openStore(androidUrl: _ios, iosUrl: null);
+
+        expect(result, const ApiFailure<void>(LaunchFailure()));
+        expect(launch.calls, isEmpty);
+      },
+    );
+
+    test('should open ios url when host is itunes.apple.com', () async {
+      final launch = _FakeLaunch();
+      const itunes = 'https://itunes.apple.com/app/id123';
+
+      await _service(
+        launch,
+        platform: TargetPlatform.iOS,
+      ).openStore(androidUrl: null, iosUrl: itunes);
+
+      expect(launch.calls.single.$1, Uri.parse(itunes));
+    });
+
     test('should fail without launching when platform has no store', () async {
       final launch = _FakeLaunch();
 
````
