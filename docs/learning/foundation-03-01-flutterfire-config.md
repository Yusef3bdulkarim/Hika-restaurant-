# foundation-03-01 — FlutterFire config per flavor

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- The app must talk to `hika-dev-3fb2e` when built as `dev` and to `hika-279b8` when built as `prod`. Each Firebase project needs its own registered Android app and config files.

## Assumptions
- Android only (iOS needs a Mac).
- `firebase_core` added here instead of 02 — the generated options files import it; without it `dart analyze` fails and the commit would be broken.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Two `flutterfire configure` runs with `--out` + `--android-out` per flavor | One config + switch project at runtime only | Gradle picks `src/dev/` or `src/prod/google-services.json` automatically by flavor; Dart side picks options by `Flavor` | Two generated Dart files |
| Files under `lib/core/firebase/` | Default `lib/firebase_options.dart` | Architecture: shared infra lives in `core/` | Longer paths in commands |
| Commit options + `google-services.json` | gitignore them | Breakdown decision 2: client keys are not secrets; security = Rules | Keys visible in repo (expected for Firebase) |
| Google Services Gradle plugin `4.6.0` | `4.3.15` written by the CLI | Project rule: latest stable (checked Google Maven `release` = 4.6.0) | — |
| User ran the CLI | Claude runs it | It creates apps in the user's Firebase projects — outward-facing action | — |

## Thinking steps
1. One Android app per Firebase project, ids match flavors (`com.hika.app.dev` / `com.hika.app`).
2. Generate per-flavor files to flavor source sets (`android/app/src/{flavor}/`).
3. Check generated `projectId` / `package_name` values match.
4. Analyze failed (missing `firebase_core`) → added it now.
5. CLI pinned an old plugin → bumped to latest.
6. Built both flavors.

## Files
- `lib/core/firebase/firebase_options_dev.dart` / `_prod.dart` — generated `FirebaseOptions` (do not edit; rerun CLI).
- `android/app/src/dev/google-services.json` / `src/prod/…` — Android config per flavor.
- `android/settings.gradle.kts` / `android/app/build.gradle.kts` — Google Services plugin.
- `firebase.json` — FlutterFire CLI record of what was generated (used when re-running).
- `pubspec.yaml` / `.lock` + `linux/ macos/ windows/` generated registrants — `firebase_core`.

## Principles & patterns
- **Environment isolation** — test data never touches the real restaurant project — overkill for a solo hobby app.
- **Flavor source sets** — Android merges `src/main` + `src/{flavor}` automatically.

## Tests
- None — generated config. Verified by `dart analyze`, building both flavors, and checking ids in the generated files.

## Quiz
1. How does Gradle know which `google-services.json` to use?
2. Why are Firebase Android API keys safe to commit, and what actually protects the data?
3. What breaks if `--android-package-name` does not match the flavor's `applicationId`?
4. Why was `firebase_core` added in this task and not in 02?
5. What is `firebase.json` used for here?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Backfilled from commit(s): b05de9f. -->

````diff
diff --git a/android/app/build.gradle.kts b/android/app/build.gradle.kts
index 813084e..37b92e2 100644
--- a/android/app/build.gradle.kts
+++ b/android/app/build.gradle.kts
@@ -1,5 +1,8 @@
 plugins {
     id("com.android.application")
+    // START: FlutterFire Configuration
+    id("com.google.gms.google-services")
+    // END: FlutterFire Configuration
     // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
     id("dev.flutter.flutter-gradle-plugin")
 }
diff --git a/android/settings.gradle.kts b/android/settings.gradle.kts
index b28021a..afd832e 100644
--- a/android/settings.gradle.kts
+++ b/android/settings.gradle.kts
@@ -20,6 +20,9 @@ pluginManagement {
 plugins {
     id("dev.flutter.flutter-plugin-loader") version "1.0.0"
     id("com.android.application") version "9.1.0" apply false
+    // START: FlutterFire Configuration
+    id("com.google.gms.google-services") version("4.6.0") apply false
+    // END: FlutterFire Configuration
     id("org.jetbrains.kotlin.android") version "2.4.0" apply false
 }
 
diff --git a/firebase.json b/firebase.json
new file mode 100644
index 0000000..8abaa95
--- /dev/null
+++ b/firebase.json
@@ -0,0 +1 @@
+{"flutter":{"platforms":{"android":{"buildConfigurations":{"src\\dev":{"projectId":"hika-dev-3fb2e","appId":"1:168960226009:android:0df62f0054a1ce230704c8","fileOutput":"android/app/src/dev/google-services.json"},"src\\prod":{"projectId":"hika-279b8","appId":"1:425827701928:android:dab5d1eea1292d06d41e9d","fileOutput":"android/app/src/prod/google-services.json"}}},"dart":{"lib/core/firebase/firebase_options_dev.dart":{"projectId":"hika-dev-3fb2e","configurations":{"android":"1:168960226009:android:0df62f0054a1ce230704c8"}},"lib/core/firebase/firebase_options_prod.dart":{"projectId":"hika-279b8","configurations":{"android":"1:425827701928:android:dab5d1eea1292d06d41e9d"}}}}}}
\ No newline at end of file
diff --git a/pubspec.yaml b/pubspec.yaml
index 182e0cc..4537c5c 100644
--- a/pubspec.yaml
+++ b/pubspec.yaml
@@ -40,6 +40,7 @@ dependencies:
   equatable: ^3.0.0
   shared_preferences: ^2.5.6
   get_it: ^9.3.0
+  firebase_core: ^5.2.0
 
 dev_dependencies:
   flutter_test:
````

Generated / asset files (not shown):

```text
 android/app/src/dev/google-services.json       | 29 +++++++++++++++++++++++++++++
 android/app/src/prod/google-services.json      | 29 +++++++++++++++++++++++++++++
 lib/core/firebase/firebase_options_dev.dart    | 62 ++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
 lib/core/firebase/firebase_options_prod.dart   | 62 ++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
 macos/Flutter/GeneratedPluginRegistrant.swift  |  2 ++
 pubspec.lock                                   | 24 ++++++++++++++++++++++++
 windows/flutter/generated_plugin_registrant.cc |  3 +++
 windows/flutter/generated_plugins.cmake        |  1 +
 8 files changed, 212 insertions(+)
```
