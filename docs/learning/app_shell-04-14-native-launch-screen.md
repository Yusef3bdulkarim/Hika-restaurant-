# app_shell-04-14 — Native launch screen (F5)

## Problem
- Before Flutter draws its first frame, Android shows the native launch theme: white background + black status bar → white flash, then the red Flutter splash (finding F5)

## Assumptions
- Same look in light and dark mode (the app has no dark theme), so no `*_dark` settings
- Android 12+ cannot show a 148 dp logo on its own: the system splash icon sits in a 288 dp canvas, masked to a 192 dp circle. The logo is round, so 148 dp centered fits inside the mask and matches the Flutter splash size exactly
- iOS: launch screen generated but not checked on a device (iOS build is blocked by the Firebase options known issue). iOS launch status bar icons stay default (dark) — not changed
- Navigation bar left as the OS draws it (same as 04-13)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `flutter_native_splash` 2.4.8 as dev_dependency (user decision) | Edit `launch_background.xml`, `styles.xml`, storyboard, xcassets by hand | One config file writes Android ≤ 11, Android 12 API and iOS; no runtime code, nothing in the app bundle | Generator output must be checked (it re-indented `Info.plist` and reset the status bar) |
| PNGs rendered from `logo_full.svg` with a throwaway Flutter test (`flutter_svg` → `toImage` → PNG) | Export from the design · install ImageMagick / Inkscape | Same vector the Flutter splash draws → same shape; no new tool on the machine | 2 binary files to keep in sync if the logo changes |
| Two images: 592 px logo (148 dp at 4x) + 1152 px Android 12 canvas | One image for both | Android 12 scales the icon to the 288 dp canvas; the plain logo would grow | Two files |
| Hand-set `statusBarColor` + `windowDrawsSystemBarBackgrounds=true` + `windowLightStatusBar=false` in the 4 `LaunchTheme`s | `fullscreen: true` (hide the bar) | The tool writes `windowDrawsSystemBarBackgrounds=false` when not fullscreen → the system draws a black bar (the F5 bug). Fullscreen hides the bar, then it pops in when Flutter starts | Regenerating resets it → note at the top of `flutter_native_splash.yaml` |
| Reverted the generator's `Info.plist` change | Keep it | Only change was `UIStatusBarHidden=false` (already the default) + re-indenting the whole file | none |

## Thinking steps
1. Why white? → default `launch_background.xml` = `@android:color/white`; status bar black = old theme with system bar drawing off
2. Package config: `color` = `primary`, `image` = white logo at 4x; Android 12 needs its own image sized for the mask
3. No image tools → render the SVG to PNG inside `flutter test` (real raster), preview over red + mask circle to check the fit
4. Generate → read every changed file → fix what the tool got wrong (status bar, `Info.plist`) → `flutter gen-l10n` (pub get deleted the generated l10n again, known issue)
5. `dart analyze`, `flutter test`, `flutter build apk --flavor dev` to prove the resources compile

## Files
- `pubspec.yaml` / `pubspec.lock` — `flutter_native_splash: ^2.4.8` (dev)
- `flutter_native_splash.yaml` — splash config + how to regenerate
- `assets/splash/splash_logo.png`, `splash_logo_android12.png` — white logo sources (not in the Flutter bundle)
- `android/app/src/main/res/drawable*/` — `launch_background.xml` (color + centered logo), `background.png`, `splash.png`, `android12splash.png` per density (generated)
- `android/app/src/main/res/values{,-night,-v31,-night-v31}/styles.xml` — `LaunchTheme` (generated + 3 status bar lines by hand)
- `ios/Runner/Base.lproj/LaunchScreen.storyboard`, `Assets.xcassets/LaunchImage.imageset`, `LaunchBackground.imageset` — iOS launch (generated)
- Not in this commit: `lib/core/firebase/firestore_provider.dart` (line endings only, modified before this task)

## Principles & patterns
- **Visual continuity across process start** — native launch = first Flutter frame, so the switch is invisible — overkill when the Flutter splash is plain white too
- **Generators are inputs, not truth** — read and correct generated native files before committing
- **Single source for brand art** — PNGs come from the same SVG as `HikaLogo`

## Tests
- No Dart code changed → no new tests; 620 existing pass
- `flutter build apk --debug --flavor dev` passes (resources and `v31` attributes compile)
- Not tested: what the device shows (red → red, red status bar) — user checks on the phone (Android 12+ and, if possible, an Android ≤ 11 emulator)

## Quiz
1. Why does Android 12+ ignore `launch_background.xml`, and what replaces it?
2. Why is the Android 12 image 1152 px while the logo inside is only 592 px?
3. What does `windowDrawsSystemBarBackgrounds=false` do to `statusBarColor`?
4. Why was `Info.plist` reverted even though the tool "succeeded"?
5. Why are the splash PNGs not listed under `flutter: assets:` in `pubspec.yaml`?

## Diff
<!-- Config + hand-edited native files. Generated binaries (PNGs per density, iOS imagesets) and the
     night / night-v31 styles (same 3 lines) are left out. -->

````diff
diff --git a/android/app/src/main/res/drawable/launch_background.xml b/android/app/src/main/res/drawable/launch_background.xml
index 304732f..3cc4948 100644
--- a/android/app/src/main/res/drawable/launch_background.xml
+++ b/android/app/src/main/res/drawable/launch_background.xml
@@ -1,12 +1,9 @@
 <?xml version="1.0" encoding="utf-8"?>
-<!-- Modify this file to customize your launch splash screen -->
 <layer-list xmlns:android="http://schemas.android.com/apk/res/android">
-    <item android:drawable="@android:color/white" />
-
-    <!-- You can insert your own image assets here -->
-    <!-- <item>
-        <bitmap
-            android:gravity="center"
-            android:src="@mipmap/launch_image" />
-    </item> -->
+    <item>
+        <bitmap android:gravity="fill" android:src="@drawable/background"/>
+    </item>
+    <item>
+        <bitmap android:gravity="center" android:src="@drawable/splash"/>
+    </item>
 </layer-list>
diff --git a/android/app/src/main/res/values-v31/styles.xml b/android/app/src/main/res/values-v31/styles.xml
new file mode 100644
index 0000000..e5b86f4
--- /dev/null
+++ b/android/app/src/main/res/values-v31/styles.xml
@@ -0,0 +1,24 @@
+<?xml version="1.0" encoding="utf-8"?>
+<resources>
+    <!-- Theme applied to the Android Window while the process is starting when the OS's Dark Mode setting is off -->
+    <style name="LaunchTheme" parent="@android:style/Theme.Light.NoTitleBar">
+        <item name="android:forceDarkAllowed">false</item>
+        <item name="android:windowFullscreen">false</item>
+        <item name="android:windowDrawsSystemBarBackgrounds">true</item>
+        <!-- Set by hand (F5): primary status bar with light icons, like the Flutter splash. -->
+        <item name="android:statusBarColor">#8E1B25</item>
+        <item name="android:windowLightStatusBar">false</item>
+        <item name="android:windowLayoutInDisplayCutoutMode">shortEdges</item>
+        <item name="android:windowSplashScreenBackground">#8E1B25</item>
+        <item name="android:windowSplashScreenAnimatedIcon">@drawable/android12splash</item>
+    </style>
+    <!-- Theme applied to the Android Window as soon as the process has started.
+         This theme determines the color of the Android Window while your
+         Flutter UI initializes, as well as behind your Flutter UI while its
+         running.
+         
+         This Theme is only used starting with V2 of Flutter's Android embedding. -->
+    <style name="NormalTheme" parent="@android:style/Theme.Light.NoTitleBar">
+        <item name="android:windowBackground">?android:colorBackground</item>
+    </style>
+</resources>
diff --git a/android/app/src/main/res/values/styles.xml b/android/app/src/main/res/values/styles.xml
index cb1ef88..ecc2c7a 100644
--- a/android/app/src/main/res/values/styles.xml
+++ b/android/app/src/main/res/values/styles.xml
@@ -5,6 +5,13 @@
         <!-- Show a splash screen on the activity. Automatically removed when
              the Flutter engine draws its first frame -->
         <item name="android:windowBackground">@drawable/launch_background</item>
+        <item name="android:forceDarkAllowed">false</item>
+        <item name="android:windowFullscreen">false</item>
+        <item name="android:windowDrawsSystemBarBackgrounds">true</item>
+        <!-- Set by hand (F5): primary status bar with light icons, like the Flutter splash. -->
+        <item name="android:statusBarColor">#8E1B25</item>
+        <item name="android:windowLightStatusBar">false</item>
+        <item name="android:windowLayoutInDisplayCutoutMode">shortEdges</item>
     </style>
     <!-- Theme applied to the Android Window as soon as the process has started.
          This theme determines the color of the Android Window while your
diff --git a/flutter_native_splash.yaml b/flutter_native_splash.yaml
new file mode 100644
index 0000000..ceb42f3
--- /dev/null
+++ b/flutter_native_splash.yaml
@@ -0,0 +1,17 @@
+# Native launch screen = the Flutter splash brand look (`primary` + white logo
+# 148 dp), so there is no white flash before Flutter draws (finding F5).
+# Regenerate: dart run flutter_native_splash:create
+# After regenerating, set the LaunchTheme status bar again in
+# android/app/src/main/res/values*/styles.xml (the tool resets
+# windowDrawsSystemBarBackgrounds to false, which draws a black bar).
+flutter_native_splash:
+  color: "#8E1B25" # HikaColors.primary
+  # 148 dp logo at 4x.
+  image: assets/splash/splash_logo.png
+
+  android_12:
+    color: "#8E1B25"
+    # 288 dp canvas at 4x, logo 148 dp in the middle (inside the 192 dp mask).
+    image: assets/splash/splash_logo_android12.png
+
+  web: false
diff --git a/pubspec.yaml b/pubspec.yaml
index 61a8823..91e203e 100644
--- a/pubspec.yaml
+++ b/pubspec.yaml
@@ -68,6 +68,7 @@ dev_dependencies:
   shared_preferences_platform_interface: ^2.4.2
   file: ^7.0.1
   fake_async: ^1.3.3
+  flutter_native_splash: ^2.4.8
 
 # For information on the generic Dart part of this file, see the
 # following page: https://dart.dev/tools/pub/pubspec
````
