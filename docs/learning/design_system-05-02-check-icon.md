# design_system-05-02 — Check icon

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- The checkbox (05-05) and the toggle chip (05-04) draw a check mark. The icon set has no check: `success` in `M1-Icons` is a check inside a circle.

## Assumptions
- Path `m5.5 12.5 4 4 9-9` taken as-is from the design (same in 7 pages: `M1-Selections`, `HO-C-Controls`, `M1-Payment`, …).
- Stroke 2.25 (toggle chip). The checkbox draws it at 2.5–3 on a smaller size; accepted in the plan (assumption 1).
- Fill variant = same path. A check has no filled shape; the enum needs both files like every other icon.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Add to `HikaIcons` as a normal icon | Draw it with a `CustomPainter` in each widget | One drawing path for all icons (tint from `IconTheme`, size, semantics) | Stroke width is fixed per file, not per use |
| Same file format as the other 118 SVGs (`<g>` with stroke, CRLF) | Copy the design's inline `<svg>` with `currentColor` | `HikaIcon` tints with `ColorFilter.srcIn`, so the stroke color in the file doesn't matter; same format = easy to diff | none |
| Test parses the SVG through `vg.loadPicture` | Only check the file exists | A file that exists but is broken would pass the existence test and fail at runtime | Test needs `tester.runAsync` (real async I/O) |

## Thinking steps
1. Search the design pages for the check path → found in 7 pages, same path, stroke 2.25–3.
2. Write the two SVGs in the same shape as `ic_close.svg`.
3. Add `check` to the enum in alphabetical order. The gallery `Icons` section reads `HikaIcons.values`, so it shows the icon with no gallery change.
4. Existing tests ("file for every icon", "enum for every file") already guard the file pair.
5. New test loads both SVGs for real. Mutations: garbage content → fails; file deleted → fails. Restored from backup.

## Files
- `assets/icons/ic_check.svg` / `ic_check_fill.svg` — the check mark, 24 viewBox, stroke 2.25
- `lib/core/widgets/hika_icon.dart` — `HikaIcons.check`
- `test/core/widgets/hika_icon_test.dart` — `should load the check icon`

## Principles & patterns
- **Single source for icons** — every icon goes through `HikaIcon` — overkill only for a one-time decorative drawing that never changes color or size.
- **Test the real artifact** — parse the asset, not just its path — overkill if a generic test already parsed every icon (none does yet).

## Tests
- `should load the check icon` — both files are valid SVGs in the asset bundle, 24×24. Catches a broken or missing file.
- Covered by existing tests: file pair exists, no stray file without an enum value, gallery overflow (one more tile).
- Not tested: the stroke width / exact shape — that's a visual check in the gallery.

## Quiz
1. Why doesn't the stroke color inside the SVG file matter for `HikaIcon`?
2. What would the old "file exists" tests miss that the new test catches?
3. Why does the test need `tester.runAsync`?
4. When would a `CustomPainter` check be better than an SVG icon?
5. Why does the gallery show the new icon without any gallery code change?

## Diff

````diff
diff --git a/assets/icons/ic_check.svg b/assets/icons/ic_check.svg
new file mode 100644
index 0000000..c74eae9
--- /dev/null
+++ b/assets/icons/ic_check.svg
@@ -0,0 +1 @@
+<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><g fill="none" stroke="#2B2523" stroke-width="2.25" stroke-linecap="round" stroke-linejoin="round"><path d="m5.5 12.5 4 4 9-9"></path></g></svg>
diff --git a/assets/icons/ic_check_fill.svg b/assets/icons/ic_check_fill.svg
new file mode 100644
index 0000000..96ba630
--- /dev/null
+++ b/assets/icons/ic_check_fill.svg
@@ -0,0 +1 @@
+<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><g fill="none" stroke="#8E1B25" stroke-width="2.25" stroke-linecap="round" stroke-linejoin="round"><path d="m5.5 12.5 4 4 9-9"></path></g></svg>
diff --git a/lib/core/widgets/hika_icon.dart b/lib/core/widgets/hika_icon.dart
index 8602127..f27ab3d 100644
--- a/lib/core/widgets/hika_icon.dart
+++ b/lib/core/widgets/hika_icon.dart
@@ -12,6 +12,7 @@ enum HikaIcons {
   cart('cart'),
   cash('cash'),
   chat('chat'),
+  check('check'),
   chevronDown('chevron_down'),
   clear('clear'),
   clock('clock'),
diff --git a/test/core/widgets/hika_icon_test.dart b/test/core/widgets/hika_icon_test.dart
index 7ba8909..b3891ef 100644
--- a/test/core/widgets/hika_icon_test.dart
+++ b/test/core/widgets/hika_icon_test.dart
@@ -51,6 +51,22 @@ void main() {
 
       expect(files, fromEnum);
     });
+
+    testWidgets('should load the check icon', (tester) async {
+      for (final asset in [
+        HikaIcons.check.regularAsset,
+        HikaIcons.check.fillAsset,
+      ]) {
+        // Act: parse the SVG from the asset bundle, as the app does.
+        final info = await tester.runAsync(
+          () => vg.loadPicture(SvgAssetLoader(asset), null),
+        );
+
+        // Assert
+        expect(info!.size, const Size(24, 24), reason: asset);
+        info.picture.dispose();
+      }
+    });
   });
 
   group('HikaIcon', () {
````
