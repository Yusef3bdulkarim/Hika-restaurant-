# design_system-07-08 — `CategoryCircle`

## Problem
- The home category row (design `M1-Navigation`, «دواير الأقسام · 64») needs one tappable block: the category photo in a 64 circle with its name under it

## Assumptions
- Name color `textPrimary` (design `#2B2523`), `captionStrong` (13/500), centered, one line, ellipsis
- Row gap 12 (`HikaSpacing.md`) and the sideways scroll live with the caller (gallery now, home in E3), not in the widget
- No pressed color (the design shows none): only the `HikaPressable` scale
- With no photo the name shows twice (inside the circle and under it), same as the design

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Whole block = one `HikaPressable` with `semanticLabel: name` | only the circle tappable | bigger target (64 × 90), one spoken button instead of image + text | the photo's own image node is hidden (fine: the name says it all) |
| Reuse `HikaNetworkImage` circle, inset 3 | own circle widget | loading / no-photo / failed come for free | inherits the failed tile's tap (see known issue) |
| `static const size = 64` on the widget | magic numbers | one place for the width and the circle | none |
| `imageUrl` required but nullable | optional with null default | the caller must decide; a missing photo is a real state, not a default | one more word at each call |

## Thinking steps
1. Read `M1-Navigation` markup: width 64, circle 64 white + border, gap 6, 13/500; no-photo circle `surfaceMuted` with the name
2. Everything inside the circle is already `HikaNetworkImage` (07-06 / 07-07) → the new widget is only layout + tap + semantics
3. Gallery row: 4 with the sample photo, 1 without
4. Tests + 6 mutations (size, maxLines, gap, label, tap, null url): each caught

## Files
- `lib/core/widgets/category_circle.dart` — the widget
- `lib/core/dev/design_gallery/media_sections.dart` — `_CategoryRow` (scroll row) in `ImagesSection`
- `test/core/widgets/category_circle_test.dart` — 5 tests

## Principles & patterns
- **Composition** — built from `HikaPressable` + `HikaNetworkImage`, no new drawing code
- **Caller owns layout** — the widget does not know about rows or scroll; overkill to add a list widget for one row

## Tests
- `should be 64 wide with a 64 circle` — block width and circle size
- `should show the name on one line under the circle` — one line, ellipsis, style, 6 below the circle
- `should call onTap when tapped` — the callback is wired
- `should read the name as a button` — one button node with the name
- `should show the name inside the circle when imageUrl is null` — the no-photo circle
- Not tested: loaded photo inside (covered by `HikaNetworkImage` tests)

## Known issue (for 07-11)
- Failed photo: the inner retry tile is the deepest tap target, so a tap on the circle reloads the photo instead of opening the category (the name below still opens it; screen readers get `onTap`). Fix needs a `HikaNetworkImage` change (e.g. no retry inside a parent button), out of this task's scope

## Quiz
1. Why is the whole block one button and not only the circle?
2. What does `excludeSemantics` (from `semanticLabel`) hide here, and why is that fine?
3. Why is the scroll row not part of `CategoryCircle`?
4. In the known issue, why does the inner tap win over the outer one?
5. Why is `imageUrl` required even though it can be null?

## Diff
````diff
diff --git a/lib/core/dev/design_gallery/media_sections.dart b/lib/core/dev/design_gallery/media_sections.dart
index 4c0e62a..7bd79e8 100644
--- a/lib/core/dev/design_gallery/media_sections.dart
+++ b/lib/core/dev/design_gallery/media_sections.dart
@@ -2,11 +2,13 @@ import 'package:flutter/material.dart';
 
 import '../../theme/hika_radii.dart';
 import '../../theme/hika_spacing.dart';
+import '../../widgets/category_circle.dart';
 import '../../widgets/hika_network_image.dart';
 import 'gallery_section.dart';
 
 /// Network images in the 3 shapes the app uses (`M1-Images`): card 1:1,
-/// category circle, item details 4:3, then the no-photo and failed states.
+/// category circle, item details 4:3, then the no-photo and failed states
+/// and the category row.
 /// Needs the network: offline the photos show the failed state.
 class ImagesSection extends StatelessWidget {
   const ImagesSection({super.key});
@@ -62,6 +64,32 @@ class ImagesSection extends StatelessWidget {
           ),
           _StateRow(url: null),
           _StateRow(url: _brokenUrl),
+          _CategoryRow(sampleUrl: _sampleUrl),
+        ],
+      ),
+    );
+  }
+}
+
+/// The home category row: scrolls sideways, gap 12, one without a photo.
+class _CategoryRow extends StatelessWidget {
+  const _CategoryRow({required this.sampleUrl});
+
+  final String sampleUrl;
+
+  static void _noop() {}
+
+  @override
+  Widget build(BuildContext context) {
+    return SingleChildScrollView(
+      scrollDirection: Axis.horizontal,
+      child: Row(
+        crossAxisAlignment: CrossAxisAlignment.start,
+        spacing: HikaSpacing.md,
+        children: [
+          for (final name in ['بيتزا', 'فطير', 'صاروخ', 'فطير حلو'])
+            CategoryCircle(name: name, imageUrl: sampleUrl, onTap: _noop),
+          const CategoryCircle(name: 'كريب', imageUrl: null, onTap: _noop),
         ],
       ),
     );
diff --git a/lib/core/widgets/category_circle.dart b/lib/core/widgets/category_circle.dart
new file mode 100644
index 0000000..30e4f3e
--- /dev/null
+++ b/lib/core/widgets/category_circle.dart
@@ -0,0 +1,64 @@
+import 'package:flutter/material.dart';
+
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import 'hika_network_image.dart';
+import 'hika_pressable.dart';
+
+/// A menu category (design `M1-Navigation`): the category photo in a 64
+/// circle with its name under it, one line. The whole thing is one button
+/// that screen readers hear as [name].
+///
+/// No photo: the circle is `surfaceMuted` with the name inside (from
+/// [HikaNetworkImage]).
+class CategoryCircle extends StatelessWidget {
+  const CategoryCircle({
+    required this.name,
+    required this.imageUrl,
+    required this.onTap,
+    super.key,
+  });
+
+  static const size = 64.0;
+
+  final String name;
+
+  /// Null when the category has no photo.
+  final String? imageUrl;
+  final VoidCallback onTap;
+
+  @override
+  Widget build(BuildContext context) {
+    return HikaPressable(
+      onTap: onTap,
+      semanticLabel: name,
+      builder: (context, _) => SizedBox(
+        width: size,
+        child: Column(
+          mainAxisSize: MainAxisSize.min,
+          spacing: HikaSpacing.inline,
+          children: [
+            SizedBox.square(
+              dimension: size,
+              child: HikaNetworkImage(
+                url: imageUrl,
+                name: name,
+                shape: const HikaImageCircle(),
+                inset: 3,
+              ),
+            ),
+            Text(
+              name,
+              textAlign: TextAlign.center,
+              maxLines: 1,
+              overflow: TextOverflow.ellipsis,
+              style: context.textStyles.captionStrong.copyWith(
+                color: context.colors.textPrimary,
+              ),
+            ),
+          ],
+        ),
+      ),
+    );
+  }
+}
diff --git a/test/core/widgets/category_circle_test.dart b/test/core/widgets/category_circle_test.dart
new file mode 100644
index 0000000..df705bf
--- /dev/null
+++ b/test/core/widgets/category_circle_test.dart
@@ -0,0 +1,109 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_text_styles.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/category_circle.dart';
+import 'package:hika_app/core/widgets/hika_network_image.dart';
+
+void main() {
+  const name = 'بيتزا';
+
+  Future<void> pump(WidgetTester tester, {VoidCallback? onTap}) =>
+      tester.pumpWidget(
+        MaterialApp(
+          theme: HikaTheme.light(),
+          locale: const Locale('ar'),
+          localizationsDelegates: AppLocalizations.localizationsDelegates,
+          supportedLocales: AppLocalizations.supportedLocales,
+          home: Center(
+            child: CategoryCircle(
+              name: name,
+              imageUrl: null,
+              onTap: onTap ?? () {},
+            ),
+          ),
+        ),
+      );
+
+  /// The name under the circle. With no photo the circle shows the name too,
+  /// and it comes first in the tree, so the label is the last match.
+  Finder label() => find.text(name).last;
+
+  group('CategoryCircle', () {
+    testWidgets('should be 64 wide with a 64 circle', (tester) async {
+      // Arrange + Act
+      await pump(tester);
+
+      // Assert
+      expect(tester.getSize(find.byType(CategoryCircle)).width, 64);
+      expect(tester.getSize(find.byType(HikaNetworkImage)), const Size(64, 64));
+    });
+
+    testWidgets('should show the name on one line under the circle', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester);
+
+      // Assert
+      final text = tester.widget<Text>(label());
+      expect((text.maxLines, text.overflow), (1, TextOverflow.ellipsis));
+      expect(
+        text.style,
+        HikaTextStyles.standard.captionStrong.copyWith(
+          color: HikaColors.light.textPrimary,
+        ),
+      );
+      expect(
+        tester.getTopLeft(label()).dy,
+        tester.getBottomLeft(find.byType(HikaNetworkImage)).dy + 6,
+      );
+    });
+
+    testWidgets('should call onTap when tapped', (tester) async {
+      // Arrange
+      var taps = 0;
+      await pump(tester, onTap: () => taps++);
+
+      // Act
+      await tester.tap(find.byType(CategoryCircle));
+
+      // Assert
+      expect(taps, 1);
+    });
+
+    testWidgets('should read the name as a button', (tester) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pump(tester);
+
+      // Assert
+      expect(
+        tester.getSemantics(find.bySemanticsLabel(name)),
+        isSemantics(label: name, isButton: true, hasTapAction: true),
+      );
+      semantics.dispose();
+    });
+
+    testWidgets(
+      'should show the name inside the circle when imageUrl is null',
+      (tester) async {
+        // Arrange + Act
+        await pump(tester);
+
+        // Assert
+        expect(
+          find.descendant(
+            of: find.byType(HikaNetworkImage),
+            matching: find.text(name),
+          ),
+          findsOneWidget,
+        );
+      },
+    );
+  });
+}
````
