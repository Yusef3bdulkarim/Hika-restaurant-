# auth-01-02 — `firebase_auth` + `FirebaseAuthProvider`

## Problem
- Auth code (03+) needs one owner of `FirebaseAuth.instance` and of the emulator switch, injectable through `get_it`

## Assumptions
- S6: auth emulator uses the same `USE_EMULATOR` flag as Firestore, `localhost:9099` (`firebase.json`)
- `flutter pub add` picks the latest stable (`firebase_auth ^7.1.0`), compatible with `firebase_core ^5.2.0`

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Copy the `FirestoreProvider` shape | Call `FirebaseAuth.instance` inside the data source · register `FirebaseAuth` itself in `get_it` | One pattern for all Firebase SDKs; the emulator switch lives in one place | A thin class with one field |
| `registerLazySingleton` | `registerSingleton` (eager) | Created on first use, after `Firebase.initializeApp()` in bootstrap | First caller pays creation cost |
| Keep generated plugin registrants (macos, windows) in the commit | Revert them | They are produced by `pub add`; reverting breaks those platforms' builds | Extra non-code files in the diff |

## Thinking steps
1. Find the existing pattern → `FirestoreProvider`
2. Add the package with `flutter pub add` (no hand-written version)
3. Mirror the class: emulator check in the constructor, `instance` field
4. Register in DI next to `FirestoreProvider`
5. Mirror the test with `setupFirebaseCoreMocks()`
6. Run on a real phone to prove the native side builds

## Files
- `pubspec.yaml` — adds `firebase_auth`
- `lib/core/firebase/firebase_auth_provider.dart` — owns `FirebaseAuth.instance` + emulator switch
- `lib/core/di/injection.dart` — registers the provider as lazy singleton
- `test/core/firebase/firebase_auth_provider_test.dart` — provider returns a `FirebaseAuth`

## Principles & patterns
- **Wrapper / provider over a global singleton** — `FirebaseAuth.instance` hidden behind an injectable class — overkill if only one file ever used it and no emulator existed
- **Compile-time config (`bool.fromEnvironment`)** — emulator on/off via `--dart-define` — overkill for values that change at runtime
- **Consistency over novelty** — same shape as `FirestoreProvider`

## Tests
- `should return FirebaseAuth instance when accessed` — the provider builds after `Firebase.initializeApp()` with core mocks and exposes the SDK
- Not tested: the emulator branch — `bool.fromEnvironment` is a compile-time const and cannot be flipped inside one test run (same as Firestore)
- Device check: dev flavor starts on the phone (native build with `firebase_auth` works)
- Note: `dart format` on `injection.dart` reflows an unrelated line — format only the new files

## Quiz
1. Why is the provider registered with `registerLazySingleton` and not `registerFactory`?
2. What happens if `FirebaseAuthProvider()` is created before `Firebase.initializeApp()`?
3. Why can the test not cover the `USE_EMULATOR` branch, and how could you test it if needed?
4. Why keep `macos/.../GeneratedPluginRegistrant.swift` in this commit?
5. When would injecting `FirebaseAuth` directly be better than a provider class?

## Diff
````diff
diff --git a/lib/core/di/injection.dart b/lib/core/di/injection.dart
index 846640a..0be896a 100644
--- a/lib/core/di/injection.dart
+++ b/lib/core/di/injection.dart
@@ -21,6 +21,7 @@ import '../../features/connectivity/data/repositories/connectivity_repository_im
 import '../../features/connectivity/domain/repositories/connectivity_repository.dart';
 import '../../features/connectivity/domain/usecases/observe_connectivity.dart';
 import '../../features/connectivity/presentation/bloc/connectivity_bloc.dart';
+import '../firebase/firebase_auth_provider.dart';
 import '../firebase/firestore_provider.dart';
 import '../launcher/url_launcher_service.dart';
 import '../storage/local_storage.dart';
@@ -31,6 +32,7 @@ void configureDependencies() {
   sl
     ..registerSingletonAsync<PackageInfo>(() => PackageInfo.fromPlatform())
     ..registerLazySingleton<FirestoreProvider>(FirestoreProvider.new)
+    ..registerLazySingleton<FirebaseAuthProvider>(FirebaseAuthProvider.new)
     ..registerLazySingleton<UrlLauncherService>(
       () => UrlLauncherService(platform: defaultTargetPlatform),
     )
diff --git a/lib/core/firebase/firebase_auth_provider.dart b/lib/core/firebase/firebase_auth_provider.dart
new file mode 100644
index 0000000..8df2246
--- /dev/null
+++ b/lib/core/firebase/firebase_auth_provider.dart
@@ -0,0 +1,11 @@
+import 'package:firebase_auth/firebase_auth.dart';
+
+class FirebaseAuthProvider {
+  FirebaseAuthProvider() {
+    if (const bool.fromEnvironment('USE_EMULATOR')) {
+      instance.useAuthEmulator('localhost', 9099);
+    }
+  }
+
+  final FirebaseAuth instance = FirebaseAuth.instance;
+}
diff --git a/test/core/firebase/firebase_auth_provider_test.dart b/test/core/firebase/firebase_auth_provider_test.dart
new file mode 100644
index 0000000..47f5814
--- /dev/null
+++ b/test/core/firebase/firebase_auth_provider_test.dart
@@ -0,0 +1,22 @@
+import 'package:firebase_auth/firebase_auth.dart';
+import 'package:firebase_core/firebase_core.dart';
+import 'package:firebase_core_platform_interface/test.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/firebase/firebase_auth_provider.dart';
+
+void main() {
+  TestWidgetsFlutterBinding.ensureInitialized();
+  setupFirebaseCoreMocks();
+
+  setUpAll(() async {
+    await Firebase.initializeApp();
+  });
+
+  group('FirebaseAuthProvider', () {
+    test('should return FirebaseAuth instance when accessed', () {
+      final provider = FirebaseAuthProvider();
+
+      expect(provider.instance, isA<FirebaseAuth>());
+    });
+  });
+}
````
