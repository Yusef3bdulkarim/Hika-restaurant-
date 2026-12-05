# auth-03-03 — `cloud_functions` + `FunctionsProvider`

## Problem
- Signup calls the `createAccount` callable (task 04) → the app needs `cloud_functions` and one shared, correctly configured `FirebaseFunctions` instance

## Assumptions
- `cloud_functions ^7.1.0` = latest stable (`pub outdated` shows nothing newer) and fits `firebase_core ^5.2.0`
- Callables run in `europe-west1` (plan API section) — the client region must match or every call fails with `not-found`

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Wrapper class `FunctionsProvider` in `core/firebase` | inject `FirebaseFunctions` directly | same shape as `FirestoreProvider` / `FirebaseAuthProvider`: emulator + region set in one place | one tiny extra class |
| `instanceFor(region: 'europe-west1')` | `FirebaseFunctions.instance` | default is `us-central1` → wrong region | region is hard-coded (one value, one place) |
| Emulator only `!kReleaseMode && USE_EMULATOR` | only `USE_EMULATOR` (like `FirestoreProvider`) | copy of `FirebaseAuthProvider`: a release build must never hit a plain-HTTP emulator | none |
| `registerLazySingleton` | `registerSingleton` | created on first use, not at startup | none |

## Thinking steps
1. Plan task 03 → copy the newest provider pattern (`FirebaseAuthProvider`)
2. Check the package API in the pub cache: `instanceFor({app, region})`, `useFunctionsEmulator(host, port)` is sync (no `unawaited`)
3. Find a way to test the region → `instance.delegate.region` (`@visibleForTesting` getter, meant for tests)
4. Mutation check: region → `us-central1` makes the test fail

## Files
- `pubspec.yaml` — adds `cloud_functions`
- `lib/core/firebase/functions_provider.dart` — region + emulator opt-in
- `lib/core/di/injection.dart` — lazy singleton (2 lines, file not formatted whole)
- `test/core/firebase/functions_provider_test.dart` — region test

## Principles & patterns
- **Provider wrapper over a Firebase singleton** — config lives in one place, data sources get it by DI — overkill if only one data source ever used it and it needed no config
- **Compile-time flag (`bool.fromEnvironment`)** — emulator switch without code changes — overkill for values that change at runtime

## Tests
- `should use europe-west1 region when created` — guards the one value that silently breaks every callable
- Not tested: emulator branch — `USE_EMULATOR` is a compile-time const, a unit test can't flip it (same as `FirebaseAuthProvider`)
- Not in this chat: device check (app builds and opens on the phone, dev) — user

## Quiz
1. What happens if the client uses `FirebaseFunctions.instance` while the function is deployed in `europe-west1`?
2. Why does `FirestoreProvider` lack `!kReleaseMode` while this provider has it? Which one is safer, and why?
3. Why is it OK to use a `@visibleForTesting` getter in a test but not in `lib/`?
4. Why can't a unit test cover the emulator branch? How could you cover it if you had to?
5. Why `registerLazySingleton` and not `registerFactory` for a provider?

## Diff

````diff
diff --git a/lib/core/di/injection.dart b/lib/core/di/injection.dart
index 5fd6aed..2c8c22a 100644
--- a/lib/core/di/injection.dart
+++ b/lib/core/di/injection.dart
@@ -28,6 +28,7 @@ import '../../features/connectivity/domain/usecases/observe_connectivity.dart';
 import '../../features/connectivity/presentation/bloc/connectivity_bloc.dart';
 import '../firebase/firebase_auth_provider.dart';
 import '../firebase/firestore_provider.dart';
+import '../firebase/functions_provider.dart';
 import '../launcher/url_launcher_service.dart';
 import '../storage/local_storage.dart';
 
@@ -38,6 +39,7 @@ void configureDependencies() {
     ..registerSingletonAsync<PackageInfo>(() => PackageInfo.fromPlatform())
     ..registerLazySingleton<FirestoreProvider>(FirestoreProvider.new)
     ..registerLazySingleton<FirebaseAuthProvider>(FirebaseAuthProvider.new)
+    ..registerLazySingleton<FunctionsProvider>(FunctionsProvider.new)
     ..registerLazySingleton<UrlLauncherService>(
       () => UrlLauncherService(platform: defaultTargetPlatform),
     )
diff --git a/lib/core/firebase/functions_provider.dart b/lib/core/firebase/functions_provider.dart
new file mode 100644
index 0000000..c212e5a
--- /dev/null
+++ b/lib/core/firebase/functions_provider.dart
@@ -0,0 +1,16 @@
+import 'package:cloud_functions/cloud_functions.dart';
+import 'package:flutter/foundation.dart';
+
+class FunctionsProvider {
+  FunctionsProvider() {
+    // Never in a release build: the emulator has no TLS.
+    if (!kReleaseMode && const bool.fromEnvironment('USE_EMULATOR')) {
+      instance.useFunctionsEmulator('localhost', 5001);
+    }
+  }
+
+  // Must match the region the callables are deployed to.
+  final FirebaseFunctions instance = FirebaseFunctions.instanceFor(
+    region: 'europe-west1',
+  );
+}
diff --git a/pubspec.yaml b/pubspec.yaml
index 860830b..08365b4 100644
--- a/pubspec.yaml
+++ b/pubspec.yaml
@@ -53,6 +53,7 @@ dependencies:
   connectivity_plus: ^7.3.2
   package_info_plus: ^10.2.2
   url_launcher: ^6.3.3
+  cloud_functions: ^7.1.0
 
 dev_dependencies:
   flutter_test:
diff --git a/test/core/firebase/functions_provider_test.dart b/test/core/firebase/functions_provider_test.dart
new file mode 100644
index 0000000..afcd8de
--- /dev/null
+++ b/test/core/firebase/functions_provider_test.dart
@@ -0,0 +1,21 @@
+import 'package:firebase_core/firebase_core.dart';
+import 'package:firebase_core_platform_interface/test.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/firebase/functions_provider.dart';
+
+void main() {
+  TestWidgetsFlutterBinding.ensureInitialized();
+  setupFirebaseCoreMocks();
+
+  setUpAll(() async {
+    await Firebase.initializeApp();
+  });
+
+  group('FunctionsProvider', () {
+    test('should use europe-west1 region when created', () {
+      final provider = FunctionsProvider();
+
+      expect(provider.instance.delegate.region, 'europe-west1');
+    });
+  });
+}
````
