# app_shell-04-17 — URL launcher service (F7)

## Problem
- Force update «تحديث», optional «تحديث» and maintenance «الاتصال بالمطعم» did nothing (F7). The app needs one place that opens the store page and the dialer

## Assumptions
- Store links must be `https` with a host; anything else (`intent:`, `javascript:`, empty) is a failure, not a launch — the values come from remote config
- Phone = digits with an optional leading `+`; spaces are removed before dialing
- Platforms other than Android / iOS have no store → failure
- iOS `LSApplicationQueriesSchemes` + Android `<queries>` added as the plan says (url_launcher README); they matter for `canLaunchUrl`, which we do not call today

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| New `LaunchFailure` in the sealed `Failure` | reuse `ServerFailure` / `NotFoundFailure` | Presentation can show «تعذر فتح ...» instead of a server error | One more case; existing switches use `_` so nothing broke |
| Inject `launch` function (typedef same shape as `launchUrl`) | mock `UrlLauncherPlatform` (needs `url_launcher_platform_interface` + `plugin_platform_interface` dev deps) | No new package, plain fake, deterministic | Tests do not cover the real plugin call (device check in 18 / 20) |
| Inject `TargetPlatform` (DI passes `defaultTargetPlatform`) | `dart:io Platform` / `debugDefaultTargetPlatformOverride` in tests | Pure input, no global state in tests | One more constructor arg |
| Service in `core/launcher`, no repository / use case | full feature with domain layer | Used by 3 pages in 2 flows, no business rules, plan says small `core/` service | Pages call a data-ish service directly; if rules grow, wrap in a use case |
| `LaunchMode.externalApplication` | `platformDefault` | Store link must open the Play Store / App Store app, not an in-app browser | none for these targets |
| Return `ApiResult<void>`, catch `Exception` | let `PlatformException` bubble | Same error flow as the rest of the app | Error detail is dropped (no logging of config values) |

## Thinking steps
1. What fails: null link, bad link, no app to handle it (`false`), plugin throws
2. All four → one `LaunchFailure`; the page only needs «opened or not»
3. Validate before launching (input comes from Firestore)
4. Make the two outside things (platform, plugin call) constructor inputs → easy fakes
5. Register as lazy singleton; pages in 18 / 19 / 20 get it from `sl`

## Files
- `lib/core/launcher/url_launcher_service.dart` — `openStore` + `dial`, validation, launch
- `lib/core/error/failure.dart` — `LaunchFailure`
- `lib/core/di/injection.dart` — registers the service with `defaultTargetPlatform`
- `pubspec.yaml` — `url_launcher ^6.3.3`
- `android/.../AndroidManifest.xml` — `<queries>` for `https` VIEW + `tel` DIAL
- `ios/Runner/Info.plist` — `LSApplicationQueriesSchemes` `https`, `tel`
- `test/core/launcher/url_launcher_service_test.dart` — 11 tests

## Principles & patterns
- **Dependency injection via function seam** — `launch` param — overkill when the dependency is already an injectable class
- **Validate at the boundary** — https / phone pattern before launch — overkill for constants written in code
- **Typed failures** — `LaunchFailure` — overkill if no caller ever reacts differently to it

## Tests
- `should open android url when platform is android` — right link + `externalApplication` mode
- `should open ios url when platform is iOS` — platform switch
- `should fail without launching when url is null` / `not https` / `platform has no store` — validation stops the launch
- `should fail when launch returns false` / `throws` — no silent success
- `dial`: valid phone → `tel:` without spaces · null · non digits · launch false
- Mutation: removing the `https` check fails `not https` test ✓
- Not tested: the real plugin (device check in 18 / 20); DI registration (covered when pages use it)

## Quiz
1. Why is the `launch` parameter typed with a typedef instead of `url_launcher`'s class?
2. What could happen if we launched any string from `config/app` without the `https` check?
3. Why `externalApplication` and not the default mode for a store link?
4. When would this service deserve a repository + use case?
5. Why does a `switch` with `_` in `splash_bloc.dart` keep compiling after adding `LaunchFailure`, and is that good or bad?

## Diff
````diff
diff --git a/android/app/src/main/AndroidManifest.xml b/android/app/src/main/AndroidManifest.xml
index ae0ed90..f964c95 100644
--- a/android/app/src/main/AndroidManifest.xml
+++ b/android/app/src/main/AndroidManifest.xml
@@ -41,5 +41,14 @@
             <action android:name="android.intent.action.PROCESS_TEXT"/>
             <data android:mimeType="text/plain"/>
         </intent>
+        <!-- url_launcher: store page and restaurant phone -->
+        <intent>
+            <action android:name="android.intent.action.VIEW"/>
+            <data android:scheme="https"/>
+        </intent>
+        <intent>
+            <action android:name="android.intent.action.DIAL"/>
+            <data android:scheme="tel"/>
+        </intent>
     </queries>
 </manifest>
diff --git a/ios/Runner/Info.plist b/ios/Runner/Info.plist
index e4f6514..0060fcb 100644
--- a/ios/Runner/Info.plist
+++ b/ios/Runner/Info.plist
@@ -66,5 +66,10 @@
 		<string>UIInterfaceOrientationLandscapeLeft</string>
 		<string>UIInterfaceOrientationLandscapeRight</string>
 	</array>
+	<key>LSApplicationQueriesSchemes</key>
+	<array>
+		<string>https</string>
+		<string>tel</string>
+	</array>
 </dict>
 </plist>
diff --git a/lib/core/di/injection.dart b/lib/core/di/injection.dart
index fe5f1db..846640a 100644
--- a/lib/core/di/injection.dart
+++ b/lib/core/di/injection.dart
@@ -1,4 +1,5 @@
 import 'package:connectivity_plus/connectivity_plus.dart';
+import 'package:flutter/foundation.dart';
 import 'package:get_it/get_it.dart';
 import 'package:package_info_plus/package_info_plus.dart';
 import 'package:shared_preferences/shared_preferences.dart';
@@ -21,6 +22,7 @@ import '../../features/connectivity/domain/repositories/connectivity_repository.
 import '../../features/connectivity/domain/usecases/observe_connectivity.dart';
 import '../../features/connectivity/presentation/bloc/connectivity_bloc.dart';
 import '../firebase/firestore_provider.dart';
+import '../launcher/url_launcher_service.dart';
 import '../storage/local_storage.dart';
 
 final sl = GetIt.instance;
@@ -29,6 +31,9 @@ void configureDependencies() {
   sl
     ..registerSingletonAsync<PackageInfo>(() => PackageInfo.fromPlatform())
     ..registerLazySingleton<FirestoreProvider>(FirestoreProvider.new)
+    ..registerLazySingleton<UrlLauncherService>(
+      () => UrlLauncherService(platform: defaultTargetPlatform),
+    )
     ..registerLazySingleton<SharedPreferencesAsync>(SharedPreferencesAsync.new)
     ..registerLazySingleton<LocalStorage>(() => LocalStorage(sl()))
     ..registerLazySingleton<FirstLaunchLocalDataSource>(
diff --git a/lib/core/error/failure.dart b/lib/core/error/failure.dart
index 3251f14..cffee62 100644
--- a/lib/core/error/failure.dart
+++ b/lib/core/error/failure.dart
@@ -30,6 +30,12 @@ final class NotFoundFailure extends Failure {
   const NotFoundFailure();
 }
 
+/// An external app (store, dialer) could not be opened, or there was no
+/// valid target to open.
+final class LaunchFailure extends Failure {
+  const LaunchFailure();
+}
+
 final class RateLimitFailure extends Failure {
   const RateLimitFailure({this.retryAfter});
 
diff --git a/lib/core/launcher/url_launcher_service.dart b/lib/core/launcher/url_launcher_service.dart
new file mode 100644
index 0000000..9b303dc
--- /dev/null
+++ b/lib/core/launcher/url_launcher_service.dart
@@ -0,0 +1,57 @@
+import 'package:flutter/foundation.dart';
+import 'package:url_launcher/url_launcher.dart';
+
+import '../error/failure.dart';
+import '../result/api_result.dart';
+
+/// Same shape as `launchUrl` from `url_launcher`; a seam for tests.
+typedef LaunchUrl = Future<bool> Function(Uri url, {LaunchMode mode});
+
+/// Opens external apps: the store page for this platform and the dialer.
+/// Targets come from remote config, so they are validated before launch.
+class UrlLauncherService {
+  const UrlLauncherService({required this.platform, this.launch = launchUrl});
+
+  final TargetPlatform platform;
+  final LaunchUrl launch;
+
+  /// Opens [androidUrl] on Android and [iosUrl] on iOS.
+  /// Only `https` links are accepted.
+  Future<ApiResult<void>> openStore({
+    required String? androidUrl,
+    required String? iosUrl,
+  }) {
+    final raw = switch (platform) {
+      TargetPlatform.android => androidUrl,
+      TargetPlatform.iOS => iosUrl,
+      _ => null,
+    };
+    final uri = raw == null ? null : Uri.tryParse(raw.trim());
+    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
+      return Future.value(const ApiFailure(LaunchFailure()));
+    }
+    return _open(uri);
+  }
+
+  /// Opens the dialer with [phone]. Digits with an optional leading `+`.
+  Future<ApiResult<void>> dial(String? phone) {
+    final number = phone?.replaceAll(' ', '');
+    if (number == null || !_phonePattern.hasMatch(number)) {
+      return Future.value(const ApiFailure(LaunchFailure()));
+    }
+    return _open(Uri(scheme: 'tel', path: number));
+  }
+
+  static final _phonePattern = RegExp(r'^\+?\d+$');
+
+  Future<ApiResult<void>> _open(Uri uri) async {
+    try {
+      final opened = await launch(uri, mode: LaunchMode.externalApplication);
+      return opened
+          ? const ApiSuccess(null)
+          : const ApiFailure(LaunchFailure());
+    } on Exception {
+      return const ApiFailure(LaunchFailure());
+    }
+  }
+}
diff --git a/pubspec.yaml b/pubspec.yaml
index 91e203e..3cd4796 100644
--- a/pubspec.yaml
+++ b/pubspec.yaml
@@ -51,6 +51,7 @@ dependencies:
   flutter_cache_manager: ^3.5.0
   connectivity_plus: ^7.3.2
   package_info_plus: ^10.2.2
+  url_launcher: ^6.3.3
 
 dev_dependencies:
   flutter_test:
diff --git a/test/core/launcher/url_launcher_service_test.dart b/test/core/launcher/url_launcher_service_test.dart
new file mode 100644
index 0000000..58a810f
--- /dev/null
+++ b/test/core/launcher/url_launcher_service_test.dart
@@ -0,0 +1,144 @@
+import 'package:flutter/services.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/error/failure.dart';
+import 'package:hika_app/core/launcher/url_launcher_service.dart';
+import 'package:hika_app/core/result/api_result.dart';
+import 'package:url_launcher/url_launcher.dart';
+
+const _android = 'https://play.google.com/store/apps/details?id=com.hika.app';
+const _ios = 'https://apps.apple.com/app/id123';
+
+/// Records each launch and answers with [result] (or throws [error]).
+class _FakeLaunch {
+  _FakeLaunch({this.result = true, this.error});
+
+  final bool result;
+  final Exception? error;
+  final calls = <(Uri, LaunchMode)>[];
+
+  Future<bool> call(Uri url, {LaunchMode mode = LaunchMode.platformDefault}) {
+    calls.add((url, mode));
+    final e = error;
+    if (e != null) return Future.error(e);
+    return Future.value(result);
+  }
+}
+
+UrlLauncherService _service(
+  _FakeLaunch launch, {
+  TargetPlatform platform = TargetPlatform.android,
+}) => UrlLauncherService(platform: platform, launch: launch.call);
+
+void main() {
+  group('UrlLauncherService.openStore', () {
+    test('should open android url when platform is android', () async {
+      // Arrange
+      final launch = _FakeLaunch();
+
+      // Act
+      final result = await _service(launch)
+          .openStore(androidUrl: _android, iosUrl: _ios);
+
+      // Assert
+      expect(result, const ApiSuccess<void>(null));
+      expect(launch.calls, [
+        (Uri.parse(_android), LaunchMode.externalApplication),
+      ]);
+    });
+
+    test('should open ios url when platform is iOS', () async {
+      final launch = _FakeLaunch();
+
+      await _service(
+        launch,
+        platform: TargetPlatform.iOS,
+      ).openStore(androidUrl: _android, iosUrl: _ios);
+
+      expect(launch.calls.single.$1, Uri.parse(_ios));
+    });
+
+    test('should fail without launching when url is null', () async {
+      final launch = _FakeLaunch();
+
+      final result = await _service(launch)
+          .openStore(androidUrl: null, iosUrl: _ios);
+
+      expect(result, const ApiFailure<void>(LaunchFailure()));
+      expect(launch.calls, isEmpty);
+    });
+
+    test('should fail without launching when url is not https', () async {
+      final launch = _FakeLaunch();
+
+      final result = await _service(launch)
+          .openStore(androidUrl: 'intent://evil', iosUrl: null);
+
+      expect(result, const ApiFailure<void>(LaunchFailure()));
+      expect(launch.calls, isEmpty);
+    });
+
+    test('should fail without launching when platform has no store', () async {
+      final launch = _FakeLaunch();
+
+      final result = await _service(
+        launch,
+        platform: TargetPlatform.windows,
+      ).openStore(androidUrl: _android, iosUrl: _ios);
+
+      expect(result, const ApiFailure<void>(LaunchFailure()));
+      expect(launch.calls, isEmpty);
+    });
+
+    test('should fail when launch returns false', () async {
+      final result = await _service(_FakeLaunch(result: false))
+          .openStore(androidUrl: _android, iosUrl: null);
+
+      expect(result, const ApiFailure<void>(LaunchFailure()));
+    });
+
+    test('should fail when launch throws', () async {
+      final result = await _service(
+        _FakeLaunch(error: PlatformException(code: 'ACTIVITY_NOT_FOUND')),
+      ).openStore(androidUrl: _android, iosUrl: null);
+
+      expect(result, const ApiFailure<void>(LaunchFailure()));
+    });
+  });
+
+  group('UrlLauncherService.dial', () {
+    test('should open tel uri without spaces when phone is valid', () async {
+      final launch = _FakeLaunch();
+
+      final result = await _service(launch).dial('+20 100 123 4567');
+
+      expect(result, const ApiSuccess<void>(null));
+      expect(launch.calls, [
+        (Uri.parse('tel:+201001234567'), LaunchMode.externalApplication),
+      ]);
+    });
+
+    test('should fail without launching when phone is null', () async {
+      final launch = _FakeLaunch();
+
+      final result = await _service(launch).dial(null);
+
+      expect(result, const ApiFailure<void>(LaunchFailure()));
+      expect(launch.calls, isEmpty);
+    });
+
+    test('should fail without launching when phone has non digits', () async {
+      final launch = _FakeLaunch();
+
+      final result = await _service(launch).dial('123;abc');
+
+      expect(result, const ApiFailure<void>(LaunchFailure()));
+      expect(launch.calls, isEmpty);
+    });
+
+    test('should fail when launch returns false', () async {
+      final result = await _service(_FakeLaunch(result: false)).dial('0100');
+
+      expect(result, const ApiFailure<void>(LaunchFailure()));
+    });
+  });
+}
````
