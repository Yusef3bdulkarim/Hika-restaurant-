# design_system-02-03 — Illustrations

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Empty / offline / error / permission states each need their illustration (15 in `M1-Illustrations`), as assets behind a typed widget at the two design sizes.

## Assumptions
- Page order = plan name order; the script prints `name <- Arabic label` to prove each pairing.
- Illustrations are decorative: the state's title says what happened (design: the illustration always sits above a title).

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Keep baked token colors, no tint | Tint like icons | 6 colors per illustration; a single tint would flatten them | Dark mode later needs dark copies (not in v1) |
| `enum HikaIllustrationSize { inline(120), screen(140) }` | `double size` param | Only two sizes exist in the design → impossible to pass 133 by mistake | New size = new enum value |
| Same pattern as `HikaIcons` (enum + asset getter + "files exist" test) | Different shape | One pattern across asset widgets → nothing new to learn | — |
| Element check before rendering (`path`, `circle`, `ellipse`, `rect`, `g`) | Render only | Quick proof nothing unsupported (filters, `text`, `use`) is inside | — |

## Thinking steps
1. Extract by order + labels → verify the name ↔ label pairing in the script output.
2. List the SVG element types → all basic.
3. Widget + size enum + tests; gallery section; overflow test extended.
4. Render all 15 to a PNG and look → all correct (then delete the spike).

## Files
- `assets/illustrations/ill_*.svg` — 15 files.
- `pubspec.yaml` — `assets/illustrations/`.
- `lib/core/widgets/hika_illustration.dart` — enums + widget.
- `lib/core/dev/design_gallery/asset_sections.dart` — `IllustrationsSection`; page + gallery test updated.
- `test/core/widgets/hika_illustration_test.dart` — 4 tests.

## Principles & patterns
- **Make invalid states unrepresentable** — size enum instead of a free number — overkill when sizes are truly open.
- **Consistency over cleverness** — same structure as `HikaIcon`.

## Tests
- `should have an asset file for every illustration` — enum ↔ files in sync.
- `should render at 120 when size is inline` / `should render at 140 when size is screen` — the two design sizes.
- `should be excluded from semantics when rendered` — no "image" noise for screen readers.
- Not tested: pixels → rendered once and checked by eye; gallery on device.

## Quiz
1. Why are illustrations not tinted like icons?
2. What does the size enum prevent that `double size` allows?
3. Why is the illustration excluded from semantics but an icon can have a label?
4. What would you check if an illustration rendered blank in the app?
5. What changes for illustrations when dark mode arrives?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Backfilled from commit(s): f5230a8. -->

````diff
diff --git a/lib/core/dev/design_gallery/asset_sections.dart b/lib/core/dev/design_gallery/asset_sections.dart
index 7ac5044..e2cc245 100644
--- a/lib/core/dev/design_gallery/asset_sections.dart
+++ b/lib/core/dev/design_gallery/asset_sections.dart
@@ -3,8 +3,43 @@ import 'package:flutter/material.dart';
 import '../../theme/hika_spacing.dart';
 import '../../theme/theme_context.dart';
 import '../../widgets/hika_icon.dart';
+import '../../widgets/hika_illustration.dart';
 import 'gallery_section.dart';
 
+/// Every illustration at the inline size (120).
+class IllustrationsSection extends StatelessWidget {
+  const IllustrationsSection({super.key});
+
+  @override
+  Widget build(BuildContext context) {
+    return GallerySection(
+      title: 'Illustrations',
+      child: Wrap(
+        spacing: HikaSpacing.md,
+        runSpacing: HikaSpacing.md,
+        children: [
+          for (final illustration in HikaIllustrations.values)
+            Column(
+              mainAxisSize: MainAxisSize.min,
+              children: [
+                HikaIllustration(
+                  illustration,
+                  size: HikaIllustrationSize.inline,
+                ),
+                Text(
+                  illustration.name,
+                  style: context.textStyles.micro.copyWith(
+                    color: context.colors.textSecondary,
+                  ),
+                ),
+              ],
+            ),
+        ],
+      ),
+    );
+  }
+}
+
 /// Every icon: Regular in textPrimary, Fill in primary (as in M1-Icons).
 class IconsSection extends StatelessWidget {
   const IconsSection({super.key});
diff --git a/lib/core/dev/design_gallery/design_gallery_page.dart b/lib/core/dev/design_gallery/design_gallery_page.dart
index 98d994f..f609bdc 100644
--- a/lib/core/dev/design_gallery/design_gallery_page.dart
+++ b/lib/core/dev/design_gallery/design_gallery_page.dart
@@ -23,6 +23,7 @@ class DesignGalleryPage extends StatelessWidget {
           RadiiSection(),
           ShadowsSection(),
           IconsSection(),
+          IllustrationsSection(),
         ],
       ),
     );
diff --git a/lib/core/widgets/hika_illustration.dart b/lib/core/widgets/hika_illustration.dart
new file mode 100644
index 0000000..ea07936
--- /dev/null
+++ b/lib/core/widgets/hika_illustration.dart
@@ -0,0 +1,63 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_svg/flutter_svg.dart';
+
+/// Every Hika illustration (source: design `M1-Illustrations`).
+/// Colors are baked in from the tokens, so they are never tinted.
+enum HikaIllustrations {
+  emptyCart('empty_cart'),
+  noOrders('no_orders'),
+  noNotifications('no_notifications'),
+  noOffers('no_offers'),
+  noAddresses('no_addresses'),
+  emptyFavorites('empty_favorites'),
+  noSearchResults('no_search_results'),
+  offline('offline'),
+  serverError('server_error'),
+  maintenance('maintenance'),
+  appUpdate('app_update'),
+  linkSent('link_sent'),
+  locationPermission('location_permission'),
+  notificationPermission('notification_permission'),
+  restaurantClosed('restaurant_closed');
+
+  const HikaIllustrations(this._file);
+
+  final String _file;
+
+  String get asset => 'assets/illustrations/ill_$_file.svg';
+}
+
+/// The two sizes in the design.
+enum HikaIllustrationSize {
+  /// Empty-state template inside a screen.
+  inline(120),
+
+  /// Full-screen states (offline, error, maintenance).
+  screen(140);
+
+  const HikaIllustrationSize(this.dimension);
+
+  final double dimension;
+}
+
+/// Always shown above a title that carries the meaning, so it is decorative.
+class HikaIllustration extends StatelessWidget {
+  const HikaIllustration(
+    this.illustration, {
+    this.size = HikaIllustrationSize.screen,
+    super.key,
+  });
+
+  final HikaIllustrations illustration;
+  final HikaIllustrationSize size;
+
+  @override
+  Widget build(BuildContext context) {
+    return SvgPicture.asset(
+      illustration.asset,
+      width: size.dimension,
+      height: size.dimension,
+      excludeFromSemantics: true,
+    );
+  }
+}
diff --git a/pubspec.yaml b/pubspec.yaml
index 78cfff4..db64f69 100644
--- a/pubspec.yaml
+++ b/pubspec.yaml
@@ -75,6 +75,7 @@ flutter:
     - assets/fonts/OFL-BalooBhaijaan2.txt
     - assets/fonts/OFL-ReadexPro.txt
     - assets/icons/
+    - assets/illustrations/
 
   fonts:
     - family: BalooBhaijaan2
diff --git a/test/core/dev/design_gallery/design_gallery_page_test.dart b/test/core/dev/design_gallery/design_gallery_page_test.dart
index 9fd548d..5b22521 100644
--- a/test/core/dev/design_gallery/design_gallery_page_test.dart
+++ b/test/core/dev/design_gallery/design_gallery_page_test.dart
@@ -5,7 +5,15 @@ import 'package:hika_app/core/theme/hika_theme.dart';
 
 void main() {
   group('DesignGalleryPage', () {
-    const sections = ['Colors', 'Type', 'Spacing', 'Radii', 'Shadows', 'Icons'];
+    const sections = [
+      'Colors',
+      'Type',
+      'Spacing',
+      'Radii',
+      'Shadows',
+      'Icons',
+      'Illustrations',
+    ];
 
     // Smallest and largest supported widths, at the largest supported font scale.
     for (final width in [360.0, 430.0]) {
diff --git a/test/core/widgets/hika_illustration_test.dart b/test/core/widgets/hika_illustration_test.dart
new file mode 100644
index 0000000..6a9be5a
--- /dev/null
+++ b/test/core/widgets/hika_illustration_test.dart
@@ -0,0 +1,64 @@
+import 'dart:io';
+
+import 'package:flutter/material.dart';
+import 'package:flutter_svg/flutter_svg.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/widgets/hika_illustration.dart';
+
+void main() {
+  Future<SvgPicture> pumpPicture(
+    WidgetTester tester,
+    HikaIllustration illustration,
+  ) async {
+    await tester.pumpWidget(
+      Directionality(textDirection: TextDirection.rtl, child: illustration),
+    );
+    return tester.widget<SvgPicture>(find.byType(SvgPicture));
+  }
+
+  group('HikaIllustrations', () {
+    test('should have an asset file for every illustration', () {
+      for (final illustration in HikaIllustrations.values) {
+        expect(
+          File(illustration.asset).existsSync(),
+          isTrue,
+          reason: illustration.name,
+        );
+      }
+    });
+  });
+
+  group('HikaIllustration', () {
+    testWidgets('should render at 120 when size is inline', (tester) async {
+      final picture = await pumpPicture(
+        tester,
+        const HikaIllustration(
+          HikaIllustrations.emptyCart,
+          size: HikaIllustrationSize.inline,
+        ),
+      );
+
+      expect((picture.width, picture.height), (120, 120));
+    });
+
+    testWidgets('should render at 140 when size is screen', (tester) async {
+      final picture = await pumpPicture(
+        tester,
+        const HikaIllustration(HikaIllustrations.offline),
+      );
+
+      expect((picture.width, picture.height), (140, 140));
+    });
+
+    testWidgets('should be excluded from semantics when rendered', (
+      tester,
+    ) async {
+      final picture = await pumpPicture(
+        tester,
+        const HikaIllustration(HikaIllustrations.offline),
+      );
+
+      expect(picture.excludeFromSemantics, isTrue);
+    });
+  });
+}
````

Generated / asset files (not shown):

```text
 assets/illustrations/ill_app_update.svg              | 1 +
 assets/illustrations/ill_empty_cart.svg              | 1 +
 assets/illustrations/ill_empty_favorites.svg         | 1 +
 assets/illustrations/ill_link_sent.svg               | 1 +
 assets/illustrations/ill_location_permission.svg     | 1 +
 assets/illustrations/ill_maintenance.svg             | 1 +
 assets/illustrations/ill_no_addresses.svg            | 1 +
 assets/illustrations/ill_no_notifications.svg        | 1 +
 assets/illustrations/ill_no_offers.svg               | 1 +
 assets/illustrations/ill_no_orders.svg               | 1 +
 assets/illustrations/ill_no_search_results.svg       | 1 +
 assets/illustrations/ill_notification_permission.svg | 1 +
 assets/illustrations/ill_offline.svg                 | 1 +
 assets/illustrations/ill_restaurant_closed.svg       | 1 +
 assets/illustrations/ill_server_error.svg            | 1 +
 15 files changed, 15 insertions(+)
```
