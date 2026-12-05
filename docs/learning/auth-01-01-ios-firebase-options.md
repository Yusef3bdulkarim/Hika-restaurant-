# auth-01-01 — iOS Firebase options

## Problem
- `firebaseOptionsFor(flavor)` threw `UnsupportedError` on iOS — the app could not start on an iPhone
- The Xcode project still had the template bundle ID `com.example.hikaApp`

## Assumptions
- iOS bundle IDs mirror Android: `com.hika.app` (prod) and `com.hika.app.dev` (dev)
- Only Firebase is set up for iOS now; schemes / flavors / signing wait for a Mac and the Apple Developer account
- `pbxproj` holds `com.hika.app` for every build config; the `.dev` bundle ID needs the dev scheme (Mac)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Run `flutterfire configure` with `--platforms=android,ios` | only `ios` | one platform rewrites the Dart file and drops the Android options | must re-pass Android flags every time |
| No `GoogleService-Info.plist` | `--ios-out` to write one | flutterfire on Windows wrote none; `firebase_core` gets options from Dart | native-only iOS SDK features that read the plist will need it later |
| Edit `pbxproj` by text replace | open in Xcode | no Mac; bundle ID is a plain build setting, 6 lines | not verified by an Xcode build yet |
| Revert the 2 `google-services.json` changes | commit them | flutterfire only changed line endings — noise in the diff | none |
| Re-indent `firebase.json` | keep flutterfire's one-line JSON | readable diff, only the 2 new `ios` lines change | must re-indent after every flutterfire run |

## Thinking steps
1. Write iOS tests first → red (`UnsupportedError`) — proves the tests catch the gap
2. Fix `pbxproj` bundle IDs so flutterfire and later Xcode builds agree with Firebase
3. User runs flutterfire per flavor (creates the iOS apps in Firebase + writes options)
4. Check the diff: Android options unchanged, drop EOL-only noise, re-indent JSON
5. Tests green, analyze clean, full suite 683 passing

## Files
- `lib/core/firebase/firebase_options_dev.dart` / `_prod.dart` — generated; iOS case now returns `ios` options
- `firebase.json` — flutterfire records the iOS app IDs per options file
- `ios/Runner.xcodeproj/project.pbxproj` — real bundle IDs for Runner + RunnerTests
- `test/core/firebase/firebase_options_test.dart` — iOS cases per flavor

## Principles & patterns
- **Test first (red → green)** — iOS tests failed before the options existed — overkill for pure generated code with no selection logic
- **Platform override in tests** — `debugDefaultTargetPlatformOverride` + reset in `tearDown` — not needed when the code does not branch on platform
- **Minimal generated-file diff** — revert noise so review sees only real change

## Tests
- `should return dev ios options when platform is iOS` — dev flavor on iOS picks the dev project, an iOS app and `com.hika.app.dev`
- `should return prod ios options when platform is iOS` — same for prod with `com.hika.app`; catches a swapped flavor
- Not tested: real Firebase init on an iPhone (needs a Mac to build)

## Quiz
1. Why would `flutterfire configure --platforms=ios` alone break the Android app?
2. Why must `debugDefaultTargetPlatformOverride` be reset in `tearDown`?
3. Why does the test check `iosBundleId` and not only `projectId`?
4. When would the app need `GoogleService-Info.plist` even though options are passed in Dart?
5. Firebase `apiKey` values are committed in the repo — why is that not a secret leak, and what does protect the project?

## Diff
````diff
diff --git a/firebase.json b/firebase.json
index 177c8d2..f78f11a 100644
--- a/firebase.json
+++ b/firebase.json
@@ -19,13 +19,15 @@
         "lib/core/firebase/firebase_options_dev.dart": {
           "projectId": "hika-dev-3fb2e",
           "configurations": {
-            "android": "1:168960226009:android:0df62f0054a1ce230704c8"
+            "android": "1:168960226009:android:0df62f0054a1ce230704c8",
+            "ios": "1:168960226009:ios:7cdbba74295913000704c8"
           }
         },
         "lib/core/firebase/firebase_options_prod.dart": {
           "projectId": "hika-279b8",
           "configurations": {
-            "android": "1:425827701928:android:dab5d1eea1292d06d41e9d"
+            "android": "1:425827701928:android:dab5d1eea1292d06d41e9d",
+            "ios": "1:425827701928:ios:7a7cdd00abe24d8dd41e9d"
           }
         }
       }
diff --git a/ios/Runner.xcodeproj/project.pbxproj b/ios/Runner.xcodeproj/project.pbxproj
index 7b3a04b..3ee8b58 100644
--- a/ios/Runner.xcodeproj/project.pbxproj
+++ b/ios/Runner.xcodeproj/project.pbxproj
@@ -383,7 +383,7 @@
 					"$(inherited)",
 					"@executable_path/Frameworks",
 				);
-				PRODUCT_BUNDLE_IDENTIFIER = com.example.hikaApp;
+				PRODUCT_BUNDLE_IDENTIFIER = com.hika.app;
 				PRODUCT_NAME = "$(TARGET_NAME)";
 				SWIFT_OBJC_BRIDGING_HEADER = "Runner/Runner-Bridging-Header.h";
 				SWIFT_VERSION = 5.0;
@@ -399,7 +399,7 @@
 				CURRENT_PROJECT_VERSION = 1;
 				GENERATE_INFOPLIST_FILE = YES;
 				MARKETING_VERSION = 1.0;
-				PRODUCT_BUNDLE_IDENTIFIER = com.example.hikaApp.RunnerTests;
+				PRODUCT_BUNDLE_IDENTIFIER = com.hika.app.RunnerTests;
 				PRODUCT_NAME = "$(TARGET_NAME)";
 				SWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;
 				SWIFT_OPTIMIZATION_LEVEL = "-Onone";
@@ -416,7 +416,7 @@
 				CURRENT_PROJECT_VERSION = 1;
 				GENERATE_INFOPLIST_FILE = YES;
 				MARKETING_VERSION = 1.0;
-				PRODUCT_BUNDLE_IDENTIFIER = com.example.hikaApp.RunnerTests;
+				PRODUCT_BUNDLE_IDENTIFIER = com.hika.app.RunnerTests;
 				PRODUCT_NAME = "$(TARGET_NAME)";
 				SWIFT_VERSION = 5.0;
 				TEST_HOST = "$(BUILT_PRODUCTS_DIR)/Runner.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/Runner";
@@ -431,7 +431,7 @@
 				CURRENT_PROJECT_VERSION = 1;
 				GENERATE_INFOPLIST_FILE = YES;
 				MARKETING_VERSION = 1.0;
-				PRODUCT_BUNDLE_IDENTIFIER = com.example.hikaApp.RunnerTests;
+				PRODUCT_BUNDLE_IDENTIFIER = com.hika.app.RunnerTests;
 				PRODUCT_NAME = "$(TARGET_NAME)";
 				SWIFT_VERSION = 5.0;
 				TEST_HOST = "$(BUILT_PRODUCTS_DIR)/Runner.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/Runner";
@@ -564,7 +564,7 @@
 					"$(inherited)",
 					"@executable_path/Frameworks",
 				);
-				PRODUCT_BUNDLE_IDENTIFIER = com.example.hikaApp;
+				PRODUCT_BUNDLE_IDENTIFIER = com.hika.app;
 				PRODUCT_NAME = "$(TARGET_NAME)";
 				SWIFT_OBJC_BRIDGING_HEADER = "Runner/Runner-Bridging-Header.h";
 				SWIFT_OPTIMIZATION_LEVEL = "-Onone";
@@ -586,7 +586,7 @@
 					"$(inherited)",
 					"@executable_path/Frameworks",
 				);
-				PRODUCT_BUNDLE_IDENTIFIER = com.example.hikaApp;
+				PRODUCT_BUNDLE_IDENTIFIER = com.hika.app;
 				PRODUCT_NAME = "$(TARGET_NAME)";
 				SWIFT_OBJC_BRIDGING_HEADER = "Runner/Runner-Bridging-Header.h";
 				SWIFT_VERSION = 5.0;
diff --git a/lib/core/firebase/firebase_options_dev.dart b/lib/core/firebase/firebase_options_dev.dart
index 346ea67..289c48a 100644
--- a/lib/core/firebase/firebase_options_dev.dart
+++ b/lib/core/firebase/firebase_options_dev.dart
@@ -26,10 +26,7 @@ class DefaultFirebaseOptions {
       case TargetPlatform.android:
         return android;
       case TargetPlatform.iOS:
-        throw UnsupportedError(
-          'DefaultFirebaseOptions have not been configured for ios - '
-          'you can reconfigure this by running the FlutterFire CLI again.',
-        );
+        return ios;
       case TargetPlatform.macOS:
         throw UnsupportedError(
           'DefaultFirebaseOptions have not been configured for macos - '
@@ -59,4 +56,12 @@ class DefaultFirebaseOptions {
     projectId: 'hika-dev-3fb2e',
     storageBucket: 'hika-dev-3fb2e.firebasestorage.app',
   );
+  static const FirebaseOptions ios = FirebaseOptions(
+    apiKey: 'AIzaSyCKTR9zGDLI4l4nd84T941S-c1gKaWLi-4',
+    appId: '1:168960226009:ios:7cdbba74295913000704c8',
+    messagingSenderId: '168960226009',
+    projectId: 'hika-dev-3fb2e',
+    storageBucket: 'hika-dev-3fb2e.firebasestorage.app',
+    iosBundleId: 'com.hika.app.dev',
+  );
 }
diff --git a/lib/core/firebase/firebase_options_prod.dart b/lib/core/firebase/firebase_options_prod.dart
index da4392f..f7d882e 100644
--- a/lib/core/firebase/firebase_options_prod.dart
+++ b/lib/core/firebase/firebase_options_prod.dart
@@ -26,10 +26,7 @@ class DefaultFirebaseOptions {
       case TargetPlatform.android:
         return android;
       case TargetPlatform.iOS:
-        throw UnsupportedError(
-          'DefaultFirebaseOptions have not been configured for ios - '
-          'you can reconfigure this by running the FlutterFire CLI again.',
-        );
+        return ios;
       case TargetPlatform.macOS:
         throw UnsupportedError(
           'DefaultFirebaseOptions have not been configured for macos - '
@@ -59,4 +56,12 @@ class DefaultFirebaseOptions {
     projectId: 'hika-279b8',
     storageBucket: 'hika-279b8.firebasestorage.app',
   );
+  static const FirebaseOptions ios = FirebaseOptions(
+    apiKey: 'AIzaSyAaZMEZ686zmlQfx0yuYYySqkaLlXBBH_8',
+    appId: '1:425827701928:ios:7a7cdd00abe24d8dd41e9d',
+    messagingSenderId: '425827701928',
+    projectId: 'hika-279b8',
+    storageBucket: 'hika-279b8.firebasestorage.app',
+    iosBundleId: 'com.hika.app',
+  );
 }
diff --git a/test/core/firebase/firebase_options_test.dart b/test/core/firebase/firebase_options_test.dart
index b825150..0eb2ad1 100644
--- a/test/core/firebase/firebase_options_test.dart
+++ b/test/core/firebase/firebase_options_test.dart
@@ -1,3 +1,4 @@
+import 'package:flutter/foundation.dart';
 import 'package:flutter_test/flutter_test.dart';
 import 'package:hika_app/core/config/flavor.dart';
 import 'package:hika_app/core/firebase/firebase_options.dart';
@@ -11,5 +12,26 @@ void main() {
     test('should return prod project options when flavor is prod', () {
       expect(firebaseOptionsFor(Flavor.prod).projectId, 'hika-279b8');
     });
+
+    group('on iOS', () {
+      setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.iOS);
+      tearDown(() => debugDefaultTargetPlatformOverride = null);
+
+      test('should return dev ios options when platform is iOS', () {
+        final options = firebaseOptionsFor(Flavor.dev);
+
+        expect(options.projectId, 'hika-dev-3fb2e');
+        expect(options.appId, contains(':ios:'));
+        expect(options.iosBundleId, 'com.hika.app.dev');
+      });
+
+      test('should return prod ios options when platform is iOS', () {
+        final options = firebaseOptionsFor(Flavor.prod);
+
+        expect(options.projectId, 'hika-279b8');
+        expect(options.appId, contains(':ios:'));
+        expect(options.iosBundleId, 'com.hika.app');
+      });
+    });
   });
 }
````
