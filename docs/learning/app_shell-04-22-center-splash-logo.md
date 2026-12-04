# app_shell-04-22 — Center the splash logo (F10)

## Problem
- On device the logo jumps 20 dp up when the Flutter splash replaces the native launch screen: native centers it, Flutter lifted it with `Padding(bottom: 40)`

## Assumptions
- none (decision made by the user before the task, plan 22)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Flutter follows native: logo exactly centered, `_logoLift` removed | Bake the 20 dp offset into the native PNG / `launch_background.xml` | Android 12+ splash API always centers and masks the icon; a baked offset also shifts with system bar layout | Logo is 20 dp off the `M2-01-Splash` frame |
| Keep the slow line at `Alignment(0, 0.39)` | Move it relative to the new logo position | It was placed from the screen, not from the logo | none |

## Thinking steps
1. Find where the two screens differ: native `gravity="center"` vs Flutter `Center` + bottom padding 40 → center shifted 40 / 2 = 20 up
2. The native side cannot move reliably (Android 12 icon rules) → change the Flutter side
3. Write a test that compares the logo center with the screen center → fails with the lift
4. Remove the padding + constant → test passes

## Files
- `lib/features/app_config/presentation/pages/splash_page.dart` — `_SplashBrand` centers the logo, comment explains why
- `test/features/app_config/presentation/pages/splash_page_test.dart` — position test

## Principles & patterns
- **Test first (red → green)** — the test failed before the fix, so it doubles as the mutation check — overkill for pure color / copy tweaks a golden or a value test already covers
- **Comment the why, not the what** — the comment tells the next dev not to re-add the design offset

## Tests
- `should center the logo on the screen when brand look is shown` — logo center == Scaffold center; breaks if any offset comes back
- Not tested: the native launch screen itself (platform resources, no widget test) → device check

## Quiz
1. Why did `Padding(bottom: 40)` inside `Center` move the logo only 20 dp, not 40?
2. Why not fix the jump by moving the logo in `launch_background.xml` instead?
3. Why use `tester.getCenter` instead of checking the `Padding` widget is gone?
4. What would break this test, and what would not (e.g. changing logo width)?

## Diff

````diff
diff --git a/lib/features/app_config/presentation/pages/splash_page.dart b/lib/features/app_config/presentation/pages/splash_page.dart
index b057cbd..3e540f2 100644
--- a/lib/features/app_config/presentation/pages/splash_page.dart
+++ b/lib/features/app_config/presentation/pages/splash_page.dart
@@ -171,9 +171,6 @@ class _SplashBrand extends StatelessWidget {
 
   static const _logoWidth = 148.0;
 
-  /// Design: the logo sits 40 above the center.
-  static const _logoLift = 40.0;
-
   /// Design: the slow line starts at 520 of 812.
   static const _slowAlignment = Alignment(0, 0.39);
 
@@ -186,14 +183,13 @@ class _SplashBrand extends StatelessWidget {
         backgroundColor: colors.primary,
         body: Stack(
           children: [
+            // Exactly centered to match the native launch screen, so the
+            // logo does not jump when this page replaces it.
             Center(
-              child: Padding(
-                padding: const EdgeInsets.only(bottom: _logoLift),
-                child: HikaLogo(
-                  width: _logoWidth,
-                  color: colors.onPrimary,
-                  semanticLabel: AppLocalizations.of(context).appTitle,
-                ),
+              child: HikaLogo(
+                width: _logoWidth,
+                color: colors.onPrimary,
+                semanticLabel: AppLocalizations.of(context).appTitle,
               ),
             ),
             if (isSlow)
diff --git a/test/features/app_config/presentation/pages/splash_page_test.dart b/test/features/app_config/presentation/pages/splash_page_test.dart
index 70cc8c4..26f4c89 100644
--- a/test/features/app_config/presentation/pages/splash_page_test.dart
+++ b/test/features/app_config/presentation/pages/splash_page_test.dart
@@ -190,6 +190,16 @@ void main() {
         expect(logo.semanticLabel, l10n.appTitle);
       });
 
+      testWidgets(
+        'should center the logo on the screen when brand look is shown',
+        (tester) async {
+          await _pump(tester, _MockSplashBloc(const SplashLoading()));
+
+          final screenCenter = tester.getCenter(find.byType(Scaffold));
+          expect(tester.getCenter(find.byType(HikaLogo)), screenCenter);
+        },
+      );
+
       testWidgets('should hide slow line when loading is not slow', (
         tester,
       ) async {
````
