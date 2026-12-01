# app_shell-01-01 — Packages + FirestoreProvider

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- E2 needs Bloc state management and Firestore reads — no packages or provider exist yet
- Emulator opt-in needed so local dev hits the local Firestore, not production

## Assumptions
- `FirestoreProvider` holds the singleton `FirebaseFirestore.instance` and is the single place that decides emulator vs production — no other code calls `useFirestoreEmulator`
- Emulator connection is compile-time (`--dart-define=USE_EMULATOR=true`), not runtime, because it must happen before the first Firestore call

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `final` field instead of a getter | `get instance => FirebaseFirestore.instance` | The singleton never changes; a field is simpler and avoids a repeated property access | None meaningful |
| `firebase_core_platform_interface` as explicit dev dep | Rely on transitive resolution | `depend_on_referenced_packages` lint fires because the test imports from it directly | One more line in pubspec, cleaner dependency graph |
| `registerLazySingleton` for `FirestoreProvider` | `registerFactory` | Provider should be created once — it calls `useFirestoreEmulator` in its constructor, and calling that twice would throw | Cannot swap the instance at runtime (not needed) |

## Thinking steps
1. Identified the four packages needed: `flutter_bloc`, `bloc_concurrency`, `cloud_firestore` (main) + `bloc_test` (dev)
2. Checked latest stable versions on pub.dev — all compatible with the existing `firebase_core ^5.2.0`
3. Created `FirestoreProvider` with compile-time emulator opt-in via `bool.fromEnvironment`
4. Registered it first in DI — before `SharedPreferencesAsync` — because later registrations (data sources) will depend on it
5. Wrote a test using `setupFirebaseCoreMocks` from `firebase_core_platform_interface/test.dart` to initialise Firebase in the test environment
6. Ran all 503 tests + `dart analyze` — clean

## Files
- `pubspec.yaml` — added `flutter_bloc`, `bloc_concurrency`, `cloud_firestore`, `bloc_test`, `firebase_core_platform_interface`
- `lib/core/firebase/firestore_provider.dart` — thin wrapper: holds `FirebaseFirestore.instance`, connects emulator in constructor
- `lib/core/di/injection.dart` — registers `FirestoreProvider` as lazy singleton
- `test/core/firebase/firestore_provider_test.dart` — verifies the provider returns a Firestore instance

## Principles & patterns
- **Service Locator (get_it)** — `FirestoreProvider` registered as a singleton so every consumer gets the same configured instance — overkill if the app only had one Firestore consumer, but we already use get_it for everything
- **Compile-time configuration** — `bool.fromEnvironment` bakes the emulator flag into the binary at build time, zero runtime cost — would be overkill if the flag needed to change without rebuilding (e.g. a remote toggle)

## Tests
- `should return FirebaseFirestore instance when accessed` — proves the provider resolves a real Firestore instance after Firebase init; catches constructor crashes or wrong setup
- Emulator connection not tested — `bool.fromEnvironment` is compile-time false in tests; testing it would need a running emulator (integration test territory)

## Quiz
1. Why is `useFirestoreEmulator` called in the constructor instead of a separate `init()` method? What would go wrong if it ran after the first Firestore read?
2. `bool.fromEnvironment('USE_EMULATOR')` returns `false` by default. How would you pass `true` during `flutter run`? And during `flutter test`?
3. Why `registerLazySingleton` and not `registerFactory` for `FirestoreProvider`? What would happen if two instances tried to call `useFirestoreEmulator`?
4. The test uses `setupFirebaseCoreMocks()` from `firebase_core_platform_interface`. Why can't we just call `Firebase.initializeApp()` directly in a test without it?
5. We added `firebase_core_platform_interface` as an explicit dev dependency even though it is already a transitive dependency. What lint rule requires this, and why does it exist?

## Diff

````diff
diff --git a/lib/core/di/injection.dart b/lib/core/di/injection.dart
index 64db3d7..b7dcf6c 100644
--- a/lib/core/di/injection.dart
+++ b/lib/core/di/injection.dart
@@ -1,12 +1,14 @@
 import 'package:get_it/get_it.dart';
 import 'package:shared_preferences/shared_preferences.dart';
 
+import '../firebase/firestore_provider.dart';
 import '../storage/local_storage.dart';
 
 final sl = GetIt.instance;
 
 void configureDependencies() {
   sl
+    ..registerLazySingleton<FirestoreProvider>(FirestoreProvider.new)
     ..registerLazySingleton<SharedPreferencesAsync>(SharedPreferencesAsync.new)
     ..registerLazySingleton<LocalStorage>(() => LocalStorage(sl()));
 }
diff --git a/lib/core/firebase/firestore_provider.dart b/lib/core/firebase/firestore_provider.dart
new file mode 100644
index 0000000..5a28b58
--- /dev/null
+++ b/lib/core/firebase/firestore_provider.dart
@@ -0,0 +1,11 @@
+import 'package:cloud_firestore/cloud_firestore.dart';
+
+class FirestoreProvider {
+  FirestoreProvider() {
+    if (const bool.fromEnvironment('USE_EMULATOR')) {
+      instance.useFirestoreEmulator('localhost', 8080);
+    }
+  }
+
+  final FirebaseFirestore instance = FirebaseFirestore.instance;
+}
diff --git a/test/core/firebase/firestore_provider_test.dart b/test/core/firebase/firestore_provider_test.dart
new file mode 100644
index 0000000..335b989
--- /dev/null
+++ b/test/core/firebase/firestore_provider_test.dart
@@ -0,0 +1,22 @@
+import 'package:cloud_firestore/cloud_firestore.dart';
+import 'package:firebase_core/firebase_core.dart';
+import 'package:firebase_core_platform_interface/test.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/firebase/firestore_provider.dart';
+
+void main() {
+  TestWidgetsFlutterBinding.ensureInitialized();
+  setupFirebaseCoreMocks();
+
+  setUpAll(() async {
+    await Firebase.initializeApp();
+  });
+
+  group('FirestoreProvider', () {
+    test('should return FirebaseFirestore instance when accessed', () {
+      final provider = FirestoreProvider();
+
+      expect(provider.instance, isA<FirebaseFirestore>());
+    });
+  });
+}
````
