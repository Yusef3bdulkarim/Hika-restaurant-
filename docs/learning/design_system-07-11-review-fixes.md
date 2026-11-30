# design_system-07-11 — Review fixes

## Problem
- `@code-reviewer` (`sonnet`) on `git diff origin/develop...HEAD` → FAIL (narrow): 2 real bugs + nits. Recheck after fixes → PASS

## Assumptions
- Deferred (logged in `docs/progress.md`, no code now): empty url → `null` belongs in the E3 DTO; text scale clamp (the nav overflows at ≥ 150 %) is an E2 decision; `go_router` pages opened with `context.go` have nothing below them → no back (E2)
- `windows/flutter/*` diff is line endings only → not committed

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `IgnorePointer` around the photo in `CategoryCircle` | a `retryEnabled` flag on `HikaNetworkImage` | the circle owns the tap; no new API on the image | a failed category photo can't be retried by tap (it retries on the next screen build) |
| `cacheManager` pass-through on `CategoryCircle`, and `HikaNetworkImage.cacheManager` loses `@visibleForTesting` | test via the default cache (no plugins in tests) · `// ignore:` the lint | the lint forbids forwarding a visible-for-testing member from another file; a real injection param is honest | the image param is now public API |
| `ModalRoute.of(context)?.canPop` | `Navigator.of(context).canPop()` | asks "can **this** page go back", and subscribes to route changes | none |
| `assert(cartCount >= 0)` | clamp to 0 silently | a negative count is a caller bug: fail loudly in debug (no silent defaults) | nothing in release |
| Stamp: doc line only for clipping | add a `ClipRect`-proof wrapper | the overflow is wanted (the 130 % frame); callers just need to know | relies on callers reading docs |

## Thinking steps
1. Check every finding in the code before fixing (all real; windows diff = CRLF only)
2. For each fix, write the test first and see it fail on the old code (app bar), or mutate the fix away (circle, assert)
3. Lint blocked the pass-through → smallest honest change: drop the annotation on the inner widget
4. Fill the plan's "Changes from the plan" for 07-11; send fixes back to the reviewer → PASS

## Files
- `lib/core/widgets/category_circle.dart` — `IgnorePointer`, `cacheManager`
- `lib/core/widgets/hika_network_image.dart` — `cacheManager` no longer `@visibleForTesting`
- `lib/core/widgets/hika_app_bar.dart` — `ModalRoute.canPop`
- `lib/core/widgets/hika_bottom_nav.dart` — `assert(cartCount >= 0)`
- `lib/core/widgets/hika_stamp.dart` — doc line
- `test/core/widgets/category_circle_test.dart`, `hika_app_bar_test.dart`, `hika_bottom_nav_test.dart` — 1 test each

## Principles & patterns
- **One owner per gesture** — a composite that owns the tap makes its children non-interactive; overkill when the child's tap is the only one
- **Ask the right scope** — route-level (`ModalRoute`) vs navigator-level (`Navigator`) questions
- **Test the state that breaks** — the 07-08 tests only pumped "no photo", so the failed case was never exercised
- **Assert caller contracts** — debug-only guard for impossible inputs

## Tests
- `should call onTap and not reload when the photo failed and the circle is tapped` — 1 tap, 1 request (fails without `IgnorePointer`)
- `should hide back when a first page rebuilds under an open sheet` — fails with `Navigator.canPop`
- `should throw an assertion error when cartCount is negative` — fails without the assert
- Not tested: the stamp doc line (docs)

## Quiz
1. Why does the inner retry tile win the tap over the outer `CategoryCircle`?
2. When do `Navigator.canPop()` and `ModalRoute.canPop` give different answers?
3. Why an `assert` and not `cartCount.clamp(0, …)`?
4. Why was dropping `@visibleForTesting` better than `// ignore:`?
5. Which of the deferred items would hurt first, and in which epic?

## Diff
````diff
diff --git a/lib/core/widgets/category_circle.dart b/lib/core/widgets/category_circle.dart
index 30e4f3e..a7bacfd 100644
--- a/lib/core/widgets/category_circle.dart
+++ b/lib/core/widgets/category_circle.dart
@@ -1,4 +1,5 @@
 import 'package:flutter/material.dart';
+import 'package:flutter_cache_manager/flutter_cache_manager.dart';
 
 import '../theme/hika_spacing.dart';
 import '../theme/theme_context.dart';
@@ -10,12 +11,14 @@ import 'hika_pressable.dart';
 /// that screen readers hear as [name].
 ///
 /// No photo: the circle is `surfaceMuted` with the name inside (from
-/// [HikaNetworkImage]).
+/// [HikaNetworkImage]). A failed photo is not its own retry button here: a
+/// tap anywhere opens the category.
 class CategoryCircle extends StatelessWidget {
   const CategoryCircle({
     required this.name,
     required this.imageUrl,
     required this.onTap,
+    @visibleForTesting this.cacheManager,
     super.key,
   });
 
@@ -27,6 +30,9 @@ class CategoryCircle extends StatelessWidget {
   final String? imageUrl;
   final VoidCallback onTap;
 
+  /// Null = the package's default disk cache.
+  final BaseCacheManager? cacheManager;
+
   @override
   Widget build(BuildContext context) {
     return HikaPressable(
@@ -40,11 +46,15 @@ class CategoryCircle extends StatelessWidget {
           children: [
             SizedBox.square(
               dimension: size,
-              child: HikaNetworkImage(
-                url: imageUrl,
-                name: name,
-                shape: const HikaImageCircle(),
-                inset: 3,
+              // The block owns the tap, so the failed photo's retry stays off.
+              child: IgnorePointer(
+                child: HikaNetworkImage(
+                  url: imageUrl,
+                  name: name,
+                  shape: const HikaImageCircle(),
+                  inset: 3,
+                  cacheManager: cacheManager,
+                ),
               ),
             ),
             Text(
diff --git a/lib/core/widgets/hika_app_bar.dart b/lib/core/widgets/hika_app_bar.dart
index 816e890..5737ca7 100644
--- a/lib/core/widgets/hika_app_bar.dart
+++ b/lib/core/widgets/hika_app_bar.dart
@@ -26,7 +26,9 @@ class HikaAppBar extends StatelessWidget implements PreferredSizeWidget {
   @override
   Widget build(BuildContext context) {
     final c = context.colors;
-    final canPop = Navigator.of(context).canPop();
+    // This route, not the navigator: a sheet above a first page must not
+    // add a back button to it.
+    final canPop = ModalRoute.of(context)?.canPop ?? false;
     return AppBar(
       toolbarHeight: height,
       backgroundColor: c.background,
diff --git a/lib/core/widgets/hika_bottom_nav.dart b/lib/core/widgets/hika_bottom_nav.dart
index 25056a2..1732649 100644
--- a/lib/core/widgets/hika_bottom_nav.dart
+++ b/lib/core/widgets/hika_bottom_nav.dart
@@ -46,7 +46,7 @@ class HikaBottomNav extends StatelessWidget {
     this.cartCount = 0,
     this.hasActiveOrder = false,
     super.key,
-  });
+  }) : assert(cartCount >= 0, 'cartCount is an item count');
 
   final HikaNavTab? currentTab;
   final ValueChanged<HikaNavTab> onTap;
diff --git a/lib/core/widgets/hika_network_image.dart b/lib/core/widgets/hika_network_image.dart
index 84e7350..36225cc 100644
--- a/lib/core/widgets/hika_network_image.dart
+++ b/lib/core/widgets/hika_network_image.dart
@@ -46,7 +46,7 @@ class HikaNetworkImage extends StatefulWidget {
     required this.name,
     this.shape = const HikaImageRounded(),
     this.inset = 0,
-    @visibleForTesting this.cacheManager,
+    this.cacheManager,
     super.key,
   });
 
@@ -60,7 +60,8 @@ class HikaNetworkImage extends StatefulWidget {
   /// Space between the box edge and the photo (card 10, category 3).
   final double inset;
 
-  /// Null = the package's default disk cache.
+  /// Null = the package's default disk cache. Tests pass a fake; widgets
+  /// built on this one (`CategoryCircle`) pass theirs through.
   final BaseCacheManager? cacheManager;
 
   @override
diff --git a/lib/core/widgets/hika_stamp.dart b/lib/core/widgets/hika_stamp.dart
index c83fe8e..a8f92b2 100644
--- a/lib/core/widgets/hika_stamp.dart
+++ b/lib/core/widgets/hika_stamp.dart
@@ -21,6 +21,9 @@ enum _StampKind { order, delivered }
 /// [delay], 130 % turned −14° → 110 % → 96 % (the hit, one haptic) → 100 %
 /// turned −8°, over `moment`. With reduced motion it only fades in over
 /// `base`; the haptic still fires.
+///
+/// The turn and the 130 % frame paint outside the 168 box: keep the stamp
+/// out of a clipping parent, or give it room around it.
 class HikaStamp extends StatefulWidget {
   /// Order confirmed: `primary` rings, the word logo and [number].
   const HikaStamp.order({required int number, this.animate = true, super.key})
diff --git a/test/core/widgets/category_circle_test.dart b/test/core/widgets/category_circle_test.dart
index df705bf..a4d7b36 100644
--- a/test/core/widgets/category_circle_test.dart
+++ b/test/core/widgets/category_circle_test.dart
@@ -7,25 +7,32 @@ import 'package:hika_app/core/theme/hika_theme.dart';
 import 'package:hika_app/core/widgets/category_circle.dart';
 import 'package:hika_app/core/widgets/hika_network_image.dart';
 
+import '../../helpers/fake_cache_manager.dart';
+
 void main() {
   const name = 'بيتزا';
 
-  Future<void> pump(WidgetTester tester, {VoidCallback? onTap}) =>
-      tester.pumpWidget(
-        MaterialApp(
-          theme: HikaTheme.light(),
-          locale: const Locale('ar'),
-          localizationsDelegates: AppLocalizations.localizationsDelegates,
-          supportedLocales: AppLocalizations.supportedLocales,
-          home: Center(
-            child: CategoryCircle(
-              name: name,
-              imageUrl: null,
-              onTap: onTap ?? () {},
-            ),
-          ),
+  Future<void> pump(
+    WidgetTester tester, {
+    VoidCallback? onTap,
+    String? imageUrl,
+    FakeCacheManager? cache,
+  }) => tester.pumpWidget(
+    MaterialApp(
+      theme: HikaTheme.light(),
+      locale: const Locale('ar'),
+      localizationsDelegates: AppLocalizations.localizationsDelegates,
+      supportedLocales: AppLocalizations.supportedLocales,
+      home: Center(
+        child: CategoryCircle(
+          name: name,
+          imageUrl: imageUrl,
+          onTap: onTap ?? () {},
+          cacheManager: cache,
         ),
-      );
+      ),
+    ),
+  );
 
   /// The name under the circle. With no photo the circle shows the name too,
   /// and it comes first in the tree, so the label is the last match.
@@ -105,5 +112,30 @@ void main() {
         );
       },
     );
+
+    testWidgets(
+      'should call onTap and not reload when the photo failed and the circle '
+      'is tapped',
+      (tester) async {
+        // Arrange
+        var taps = 0;
+        final cache = FakeCacheManager.failing();
+        await pump(
+          tester,
+          onTap: () => taps++,
+          imageUrl: 'https://example.com/pizza.png',
+          cache: cache,
+        );
+        await tester.pump();
+
+        // Act
+        await tester.tap(find.byType(HikaNetworkImage));
+        await tester.pump();
+
+        // Assert
+        expect(taps, 1);
+        expect(cache.requests, 1);
+      },
+    );
   });
 }
diff --git a/test/core/widgets/hika_app_bar_test.dart b/test/core/widgets/hika_app_bar_test.dart
index e7219a2..14c2b78 100644
--- a/test/core/widgets/hika_app_bar_test.dart
+++ b/test/core/widgets/hika_app_bar_test.dart
@@ -1,3 +1,5 @@
+import 'dart:async';
+
 import 'package:flutter/material.dart';
 import 'package:flutter_test/flutter_test.dart';
 import 'package:hika_app/core/l10n/generated/app_localizations.dart';
@@ -84,6 +86,47 @@ void main() {
       expect(find.byType(HikaIconButton), findsNothing);
     });
 
+    testWidgets(
+      'should hide back when a first page rebuilds under an open sheet',
+      (tester) async {
+        // Arrange
+        final barTitle = ValueNotifier(title);
+        addTearDown(barTitle.dispose);
+        await tester.pumpWidget(
+          MaterialApp(
+            theme: HikaTheme.light(),
+            locale: const Locale('ar'),
+            localizationsDelegates: AppLocalizations.localizationsDelegates,
+            supportedLocales: AppLocalizations.supportedLocales,
+            home: Scaffold(
+              appBar: PreferredSize(
+                preferredSize: const Size.fromHeight(HikaAppBar.height),
+                child: ValueListenableBuilder(
+                  valueListenable: barTitle,
+                  builder: (_, value, _) => HikaAppBar(title: value),
+                ),
+              ),
+            ),
+          ),
+        );
+        unawaited(
+          showModalBottomSheet<void>(
+            context: tester.element(find.byType(HikaAppBar)),
+            builder: (_) => const SizedBox(height: 100),
+          ),
+        );
+        await tester.pumpAndSettle();
+
+        // Act: the page under the sheet rebuilds (a bloc emits)
+        barTitle.value = 'طلب رقم 1043';
+        await tester.pump();
+
+        // Assert
+        expect(find.text('طلب رقم 1043'), findsOneWidget);
+        expect(find.byType(HikaIconButton), findsNothing);
+      },
+    );
+
     testWidgets('should pop when back is tapped', (tester) async {
       // Arrange
       final semantics = tester.ensureSemantics();
diff --git a/test/core/widgets/hika_bottom_nav_test.dart b/test/core/widgets/hika_bottom_nav_test.dart
index 467131f..521114e 100644
--- a/test/core/widgets/hika_bottom_nav_test.dart
+++ b/test/core/widgets/hika_bottom_nav_test.dart
@@ -428,5 +428,13 @@ void main() {
       );
       semantics.dispose();
     });
+
+    test('should throw an assertion error when cartCount is negative', () {
+      // Arrange + Act + Assert
+      expect(
+        () => HikaBottomNav(currentTab: null, onTap: noTab, cartCount: -1),
+        throwsAssertionError,
+      );
+    });
   });
 }
````
