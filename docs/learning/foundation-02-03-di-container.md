# foundation-02-03 — DI container

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Classes need their dependencies (e.g. `LocalStorage` needs prefs) without creating them inside. One place must build and hand out instances before the app starts.

## Assumptions
- `configureDependencies()` is **sync** (plan said `Future`) — nothing async to register yet; it becomes `async` when something needs it (Firebase in 03). Avoids a fake `Future`.
- Added dev dependency `shared_preferences_platform_interface` (official, already transitive) — needed for `InMemorySharedPreferencesAsync` in tests.
- Added `kotlin.incremental=false` to `android/gradle.properties` (not in the task's file list) — the dev build failed without it.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `get_it`, manual registration | `injectable` (codegen), Provider/`RepositoryProvider` | Project rules: `get_it`, no codegen | Registration written by hand |
| `registerLazySingleton` for prefs + `LocalStorage` | `registerSingleton`, `registerFactory` | One shared instance, created only when first used | — |
| Blocs will be `registerFactory` (rule) | Singleton Blocs | New Bloc per screen, no stale state | — |
| Global `sl` + one `configureDependencies()` called in `bootstrap()` | Per-feature containers | Single composition root; feature modules add `registerX()` functions later | Global service locator (used only in DI + page creation, never inside classes) |
| In-memory platform in the DI test | Mock prefs | Tests the real `configureDependencies()` wiring | Extra dev dependency |
| `kotlin.incremental=false` | Move project to `C:`; clean build each time | Known Kotlin cache bug when project and pub cache are on different drives; failure reproduced twice after clearing cache | Slightly slower Kotlin compile (plugins only) |

## Thinking steps
1. What exists to register now? Only prefs + `LocalStorage` → register only those.
2. Is anything async? No → sync function.
3. Test: real wiring with an in-memory platform (constructor throws without a platform).
4. Build dev APK → failed in `shared_preferences_android:compileDebugKotlin` ("Could not close incremental caches") → cleared that cache, failed again → root cause = cross-drive incremental cache → disabled incremental Kotlin → build OK.

## Files
- `lib/core/di/injection.dart` — `sl` + `configureDependencies()`.
- `lib/bootstrap.dart` — calls it before `runApp`.
- `test/core/di/injection_test.dart` — wiring test, `sl.reset()` in `tearDown`.
- `android/gradle.properties` — `kotlin.incremental=false`.
- `pubspec.yaml` / `.lock` — `get_it`, dev `shared_preferences_platform_interface`.

## Principles & patterns
- **Composition root** — all object creation in one place — overkill for a 2-class app.
- **Dependency inversion** — `LocalStorage` receives prefs, does not create them.
- **Service locator (limited)** — `sl` used only at the edges; classes still take constructor params so tests can inject mocks.
- **Fix root cause, not symptom** — cache clearing was tried first to prove it was not transient.

## Tests
- `should resolve LocalStorage when dependencies are configured` — fails if a registration is missing or wrong.
- `sl.reset()` in `tearDown` — keeps tests independent (deterministic).
- Not tested: `bootstrap()` — covered by the dev build/run.

## Quiz
1. Difference between `registerLazySingleton`, `registerSingleton` and `registerFactory`? Which one for a Bloc and why?
2. Why must the test reset `sl` after each test?
3. Why did the DI test need an in-memory platform but the `LocalStorage` test did not?
4. Why is calling `sl<X>()` inside a repository a bad idea even though it works?
5. Why make `configureDependencies()` sync now?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Backfilled from commit(s): 76be595 3bf663f. -->

### 76be595 — feat(core): add get_it container and wire it in bootstrap

````diff
diff --git a/android/gradle.properties b/android/gradle.properties
index e96108c..7b66ae8 100644
--- a/android/gradle.properties
+++ b/android/gradle.properties
@@ -4,3 +4,5 @@ android.useAndroidX=true
 android.newDsl=false
 # This builtInKotlin flag was added by the Flutter template
 android.builtInKotlin=false
+# Kotlin incremental cache breaks when the project (F:) and pub cache (C:) are on different drives.
+kotlin.incremental=false
diff --git a/lib/bootstrap.dart b/lib/bootstrap.dart
index d27b68a..0f31b50 100644
--- a/lib/bootstrap.dart
+++ b/lib/bootstrap.dart
@@ -2,8 +2,10 @@ import 'package:flutter/widgets.dart';
 
 import 'app.dart';
 import 'core/config/flavor.dart';
+import 'core/di/injection.dart';
 
 Future<void> bootstrap(Flavor flavor) async {
   WidgetsFlutterBinding.ensureInitialized();
+  configureDependencies();
   runApp(const App());
 }
diff --git a/lib/core/di/injection.dart b/lib/core/di/injection.dart
new file mode 100644
index 0000000..64db3d7
--- /dev/null
+++ b/lib/core/di/injection.dart
@@ -0,0 +1,12 @@
+import 'package:get_it/get_it.dart';
+import 'package:shared_preferences/shared_preferences.dart';
+
+import '../storage/local_storage.dart';
+
+final sl = GetIt.instance;
+
+void configureDependencies() {
+  sl
+    ..registerLazySingleton<SharedPreferencesAsync>(SharedPreferencesAsync.new)
+    ..registerLazySingleton<LocalStorage>(() => LocalStorage(sl()));
+}
diff --git a/pubspec.yaml b/pubspec.yaml
index 049ce99..182e0cc 100644
--- a/pubspec.yaml
+++ b/pubspec.yaml
@@ -39,6 +39,7 @@ dependencies:
   intl: ^0.20.3
   equatable: ^3.0.0
   shared_preferences: ^2.5.6
+  get_it: ^9.3.0
 
 dev_dependencies:
   flutter_test:
@@ -51,6 +52,7 @@ dev_dependencies:
   # rules and activating additional ones.
   flutter_lints: ^6.0.0
   mocktail: ^1.0.5
+  shared_preferences_platform_interface: ^2.4.2
 
 # For information on the generic Dart part of this file, see the
 # following page: https://dart.dev/tools/pub/pubspec
diff --git a/test/core/di/injection_test.dart b/test/core/di/injection_test.dart
new file mode 100644
index 0000000..b2fc0a5
--- /dev/null
+++ b/test/core/di/injection_test.dart
@@ -0,0 +1,22 @@
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/di/injection.dart';
+import 'package:hika_app/core/storage/local_storage.dart';
+import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
+import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
+
+void main() {
+  setUp(() {
+    SharedPreferencesAsyncPlatform.instance =
+        InMemorySharedPreferencesAsync.empty();
+  });
+
+  tearDown(() => sl.reset());
+
+  group('configureDependencies', () {
+    test('should resolve LocalStorage when dependencies are configured', () {
+      configureDependencies();
+
+      expect(sl<LocalStorage>(), isA<LocalStorage>());
+    });
+  });
+}
````

Generated / asset files (not shown):

```text
 pubspec.lock | 10 +++++++++-
 1 file changed, 9 insertions(+), 1 deletion(-)
```

### 3bf663f — fix(core): address core_contracts review nits (only this task's files)

````diff
diff --git a/.gitignore b/.gitignore
index 79f7eca..9a9bec5 100644
--- a/.gitignore
+++ b/.gitignore
@@ -46,3 +46,6 @@ app.*.map.json
 
 # Widget Preview related
 .widget_preview/
+
+# Personal editor settings
+.vscode/
diff --git a/test/core/di/injection_test.dart b/test/core/di/injection_test.dart
index b2fc0a5..51480a3 100644
--- a/test/core/di/injection_test.dart
+++ b/test/core/di/injection_test.dart
@@ -13,10 +13,13 @@ void main() {
   tearDown(() => sl.reset());
 
   group('configureDependencies', () {
-    test('should resolve LocalStorage when dependencies are configured', () {
-      configureDependencies();
+    test(
+      'should return the same LocalStorage instance when resolved twice',
+      () {
+        configureDependencies();
 
-      expect(sl<LocalStorage>(), isA<LocalStorage>());
-    });
+        expect(sl<LocalStorage>(), same(sl<LocalStorage>()));
+      },
+    );
   });
 }
````
