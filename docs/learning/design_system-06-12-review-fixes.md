# design_system-06-12 — Review fixes

## Problem
- `@code-reviewer` (`sonnet`) on `develop...feat/ds-feedback-states`: PASS, one should-fix bug and 5 nits. This task fixes the bug and 3 nits

## Assumptions
- Fixed: snackbar double fire (bug), sheet route name, status view tree shape, shimmer reduced-motion test
- Not fixed: sheet 90 % cap from open time (already a known issue with keyboard insets, fix with the first sheet that has a field), shimmer `RepaintBoundary` (optional, no measured cost; add if profiling shows it)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Snackbar: local `fired` flag in the closure | `onPressed: null` after the tap (needs a StatefulWidget) | Smallest change, same as Material's `SnackBarAction` | The link still looks tappable during the 200 ms hide |
| Sheet: `namesRoute: true` on the title `Semantics` | `routeSettings` / semantic label on the route | Same as the dialog | none |
| Status view: one `Column` for success / refreshing / offlineCached, bar added with `if` | `GlobalKey` on the content | Flutter matches the last child (`Expanded`) from the end, so its State stays; no key to manage | `success` content now sits in a `Column` + `Expanded` (needs a bounded height, already required) |

## Thinking steps
1. Write each test first and see it fail (bug reproduced: 2 taps → `onAction` ran 2 times; scroll went back to 0)
2. Apply the smallest fix, the test passes
3. Mutation on the shimmer `stop` / `repeat` lines: both killed

## Files
- `lib/core/widgets/hika_snackbar.dart` — fire the action once
- `lib/core/widgets/hika_bottom_sheet.dart` — title names the route
- `lib/core/widgets/hika_status_view.dart` — same tree for the 3 content states
- `test/core/widgets/hika_snackbar_test.dart`, `hika_bottom_sheet_test.dart`, `hika_status_view_test.dart`, `skeleton_test.dart`

## Principles & patterns
- **Idempotent callback guard** — a tap handler that also starts an exit animation — overkill when the widget is removed at once
- **Stable widget tree across states** — keep the same parent type and position so `State` survives — overkill when the child has no State
- **Reproduce the bug in a test first** — proves the test can see the bug

## Tests
- `should call onAction once when the action is tapped twice` — failed before the fix (2)
- `should name the route with the title` (sheet) — failed before the fix
- `should keep the content scroll when status goes from success to offlineCached` — failed before the fix (500 → 0)
- `should stop the shine when animations get disabled` · `should resume the shine when animations get enabled again` — the runtime path in `didChangeDependencies`

## Quiz
1. Why can the snackbar action be tapped again after it was tapped once?
2. Why does wrapping content in a different parent reset its scroll position?
3. Why does adding the bar with `if` before `Expanded` keep the content State?
4. What does `namesRoute` change for a TalkBack user?
5. Why are the two shimmer tests separate and not one test that flips twice?

## Diff
````diff
diff --git a/lib/core/widgets/hika_bottom_sheet.dart b/lib/core/widgets/hika_bottom_sheet.dart
index f106974..0f00bd3 100644
--- a/lib/core/widgets/hika_bottom_sheet.dart
+++ b/lib/core/widgets/hika_bottom_sheet.dart
@@ -102,6 +102,7 @@ class _HikaBottomSheet extends StatelessWidget {
                   Expanded(
                     child: Semantics(
                       header: true,
+                      namesRoute: true,
                       child: Text(title, style: context.textStyles.h2),
                     ),
                   ),
diff --git a/lib/core/widgets/hika_snackbar.dart b/lib/core/widgets/hika_snackbar.dart
index cf85130..6b1e658 100644
--- a/lib/core/widgets/hika_snackbar.dart
+++ b/lib/core/widgets/hika_snackbar.dart
@@ -60,6 +60,9 @@ void _show(
 }) {
   final messenger = ScaffoldMessenger.of(context);
   final reduceMotion = MediaQuery.disableAnimationsOf(context);
+  // The action stays tappable while the snackbar animates out: fire once,
+  // like Material's `SnackBarAction`.
+  var fired = false;
 
   messenger
     ..clearSnackBars()
@@ -72,6 +75,8 @@ void _show(
           onAction: onAction == null
               ? null
               : () {
+                  if (fired) return;
+                  fired = true;
                   messenger.hideCurrentSnackBar(
                     reason: SnackBarClosedReason.action,
                   );
diff --git a/lib/core/widgets/hika_status_view.dart b/lib/core/widgets/hika_status_view.dart
index 23d08a7..8afd4f3 100644
--- a/lib/core/widgets/hika_status_view.dart
+++ b/lib/core/widgets/hika_status_view.dart
@@ -39,20 +39,24 @@ class HikaStatusView extends StatelessWidget {
   Widget build(BuildContext context) {
     return switch (status) {
       ViewStatus.initial || ViewStatus.loading => skeleton,
-      ViewStatus.success || ViewStatus.refreshing => builder(context),
+      // One Column for the 3 content states: the content keeps its State
+      // (scroll position) when the connection drops or comes back.
+      ViewStatus.success ||
+      ViewStatus.refreshing ||
       ViewStatus.offlineCached => Column(
         crossAxisAlignment: CrossAxisAlignment.stretch,
         children: [
-          // Design margin: 4 above, 8 under, screen margin on the sides.
-          Padding(
-            padding: const EdgeInsets.fromLTRB(
-              HikaSpacing.screenMargin,
-              HikaSpacing.xs,
-              HikaSpacing.screenMargin,
-              HikaSpacing.sm,
+          if (status == ViewStatus.offlineCached)
+            // Design margin: 4 above, 8 under, screen margin on the sides.
+            Padding(
+              padding: const EdgeInsets.fromLTRB(
+                HikaSpacing.screenMargin,
+                HikaSpacing.xs,
+                HikaSpacing.screenMargin,
+                HikaSpacing.sm,
+              ),
+              child: OfflineBar(message: offlineCachedMessage),
             ),
-            child: OfflineBar(message: offlineCachedMessage),
-          ),
           Expanded(child: builder(context)),
         ],
       ),
diff --git a/test/core/widgets/hika_bottom_sheet_test.dart b/test/core/widgets/hika_bottom_sheet_test.dart
index 76716ed..444671e 100644
--- a/test/core/widgets/hika_bottom_sheet_test.dart
+++ b/test/core/widgets/hika_bottom_sheet_test.dart
@@ -64,6 +64,23 @@ void main() {
   );
 
   group('showHikaBottomSheet', () {
+    testWidgets('should name the route with the title', (tester) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+      await pump(tester);
+
+      // Act
+      show().ignore();
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(
+        tester.getSemantics(find.text(title)),
+        isSemantics(label: title, isHeader: true, namesRoute: true),
+      );
+      semantics.dispose();
+    });
+
     testWidgets('should show a 36 × 4 handle in borderStrong', (tester) async {
       // Arrange
       await pump(tester);
diff --git a/test/core/widgets/hika_snackbar_test.dart b/test/core/widgets/hika_snackbar_test.dart
index 1aa9b7e..d06c1eb 100644
--- a/test/core/widgets/hika_snackbar_test.dart
+++ b/test/core/widgets/hika_snackbar_test.dart
@@ -131,6 +131,30 @@ void main() {
       expect(find.text(message), findsNothing);
     });
 
+    testWidgets('should call onAction once when the action is tapped twice', (
+      tester,
+    ) async {
+      // Arrange
+      await pump(tester);
+      var taps = 0;
+      showHikaSnackbar(
+        context,
+        message,
+        actionLabel: action,
+        onAction: () => taps++,
+      );
+      await tester.pumpAndSettle();
+
+      // Act: the second tap lands while the snackbar animates out.
+      await tester.tap(find.text(action));
+      await tester.pump(const Duration(milliseconds: 50));
+      await tester.tap(find.text(action), warnIfMissed: false);
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(taps, 1);
+    });
+
     testWidgets('should hide after 4 s when shown', (tester) async {
       // Arrange
       await pump(tester);
diff --git a/test/core/widgets/hika_status_view_test.dart b/test/core/widgets/hika_status_view_test.dart
index e2f5f55..e09cfdd 100644
--- a/test/core/widgets/hika_status_view_test.dart
+++ b/test/core/widgets/hika_status_view_test.dart
@@ -19,6 +19,7 @@ void main() {
     WidgetTester tester,
     ViewStatus status, {
     VoidCallback? onRetry,
+    Widget child = content,
   }) => tester.pumpWidget(
     MaterialApp(
       theme: HikaTheme.light(),
@@ -28,7 +29,7 @@ void main() {
       home: Scaffold(
         body: HikaStatusView(
           status: status,
-          builder: (_) => content,
+          builder: (_) => child,
           skeleton: skeleton,
           empty: empty,
           onRetry: onRetry ?? () {},
@@ -92,6 +93,31 @@ void main() {
       expect(tester.getRect(find.byWidget(content)).top, bar.bottom + 8);
     });
 
+    testWidgets('should keep the content scroll when status goes from success '
+        'to offlineCached', (tester) async {
+      // Arrange: a long list scrolled down.
+      final list = ListView(
+        children: [for (var i = 0; i < 50; i++) Text('صنف $i')],
+      );
+      await pump(tester, ViewStatus.success, child: list);
+      await tester.drag(find.byType(ListView), const Offset(0, -500));
+      await tester.pumpAndSettle();
+      final before = tester
+          .state<ScrollableState>(find.byType(Scrollable))
+          .position
+          .pixels;
+
+      // Act
+      await pump(tester, ViewStatus.offlineCached, child: list);
+
+      // Assert
+      expect(before, greaterThan(0));
+      expect(
+        tester.state<ScrollableState>(find.byType(Scrollable)).position.pixels,
+        before,
+      );
+    });
+
     testWidgets('should show empty widget when empty', (tester) async {
       // Arrange + Act
       await pump(tester, ViewStatus.empty);
diff --git a/test/core/widgets/skeleton_test.dart b/test/core/widgets/skeleton_test.dart
index 663b761..f189c1b 100644
--- a/test/core/widgets/skeleton_test.dart
+++ b/test/core/widgets/skeleton_test.dart
@@ -157,6 +157,34 @@ void main() {
       expect(find.byType(ShaderMask), findsNothing);
     });
 
+    testWidgets('should stop the shine when animations get disabled', (
+      tester,
+    ) async {
+      // Arrange
+      await pump(tester, block);
+
+      // Act
+      await pump(tester, block, reduceMotion: true);
+
+      // Assert
+      expect(tester.hasRunningAnimations, isFalse);
+      expect(find.byType(ShaderMask), findsNothing);
+    });
+
+    testWidgets('should resume the shine when animations get enabled again', (
+      tester,
+    ) async {
+      // Arrange
+      await pump(tester, block, reduceMotion: true);
+
+      // Act
+      await pump(tester, block);
+
+      // Assert
+      expect(shine(tester).isAnimating, isTrue);
+      expect(find.byType(ShaderMask), findsOneWidget);
+    });
+
     testWidgets('should read as one «جار التحميل» node and hide children', (
       tester,
     ) async {
````
