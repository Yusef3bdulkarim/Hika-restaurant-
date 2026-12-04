# design_system-02-04 — Logo (vectorized)

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- The design only has the logo as PNG **masks** (512 px). We need a vector logo (sharp at any size, recolorable) for splash / welcome (E2) and the stamp (07) — breakdown decision 2 = Claude vectorizes it.

## Assumptions
- The shape is in the PNG's **alpha** channel (the CSS uses them as `mask`), so the RGB is white everywhere → convert alpha to black-on-white before tracing.
- Variants: `full` (rings + word), `rings`, `word` — the three masks the design uses.
- `width` instead of `size`: `word` is not square (391 × 179), so only the width is given and the height follows the aspect ratio.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `potrace` (JS) in an isolated scratch folder | Add a package to the project; trace by hand in a vector tool | No project dependency; reproducible; standard tracer | Third-party code run once, outside the repo |
| Measure the trace: render the SVG with **`flutter_svg`** and diff pixels against the source | Overlay in the gallery (plan) | A number beats an eye check; uses the same renderer as the app | Plan deviation (the PNGs never enter the app) |
| Accept ≤ 0.6 % pixel difference | Retrace at higher resolution | The differing pixels sit on edges (anti-aliasing); by eye the renders match the source | — |
| One-color SVG + `ColorFilter` (`primary` default) | Bake the red into the SVG | The stamp needs `positive` green too (delivered moment) | — |
| Decorative unless labelled | Always labelled «هيكا» | Usually next to the app name / title; splash can pass a label | Caller must remember the label when the logo stands alone |

## Thinking steps
1. Looked at the PNGs → blank → realized they're masks → the shape is in alpha.
2. Alpha → black on white → `potrace` → one `evenodd` path per variant.
3. Verified with the real renderer: `flutter_svg` draws each SVG at the original size → pixel diff vs source: full 0.59 %, rings 0.43 %, word 0.60 %.
4. Looked at the renders → rings and letters clean.
5. Widget = same pattern as `HikaIcon` / `HikaIllustration`; gallery shows each variant at 168 px (stamp size), rings also in `positive`.

## Files
- `assets/logo/logo_full.svg`, `logo_rings.svg`, `logo_word.svg`.
- `pubspec.yaml` — `assets/logo/`.
- `lib/core/widgets/hika_logo.dart` — `HikaLogoVariant` + `HikaLogo`.
- `lib/core/dev/design_gallery/asset_sections.dart` — `LogoSection`; page + gallery test updated.
- `test/core/widgets/hika_logo_test.dart` — 4 tests.

## Principles & patterns
- **Verify by measuring** — pixel diff with the production renderer — overkill for assets you drew yourself in a vector tool.
- **Isolate third-party tools** — install in a throwaway folder, run with an explicit path — overkill for packages the project already trusts.
- **Same widget pattern** for every asset type (enum + asset getter + files-exist test).

## Tests
- `should have an asset file for every variant`.
- `should use primary color when no color is given` — design: the stamp/logo is primary unless it's the "delivered" moment.
- `should load rings asset when variant is rings`.
- `should be excluded from semantics when no label is given`.
- Not in the suite: the pixel diff (one-off check, numbers recorded above). Device check of the gallery by you.

## Quiz
1. Why did the downloaded PNGs look completely blank?
2. Why is a pixel diff with `flutter_svg` a better check than viewing the SVG in a browser?
3. Where do the ~0.5 % differing pixels come from, and why is that acceptable?
4. Why does `HikaLogo` take `width` and not `size`?
5. Why keep the SVG one-color instead of baking in the brand red?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Backfilled from commit(s): b688161 6b1ed6d. -->

### b688161 — feat(design-system): add vectorized logo and HikaLogo widget

````diff
diff --git a/lib/core/dev/design_gallery/asset_sections.dart b/lib/core/dev/design_gallery/asset_sections.dart
index e2cc245..9069ad8 100644
--- a/lib/core/dev/design_gallery/asset_sections.dart
+++ b/lib/core/dev/design_gallery/asset_sections.dart
@@ -4,8 +4,36 @@ import '../../theme/hika_spacing.dart';
 import '../../theme/theme_context.dart';
 import '../../widgets/hika_icon.dart';
 import '../../widgets/hika_illustration.dart';
+import '../../widgets/hika_logo.dart';
 import 'gallery_section.dart';
 
+/// Logo variants at the stamp size (168), in primary and positive.
+class LogoSection extends StatelessWidget {
+  const LogoSection({super.key});
+
+  static const _width = 168.0;
+
+  @override
+  Widget build(BuildContext context) {
+    return GallerySection(
+      title: 'Logo',
+      child: Wrap(
+        spacing: HikaSpacing.lg,
+        runSpacing: HikaSpacing.lg,
+        children: [
+          for (final variant in HikaLogoVariant.values)
+            HikaLogo(width: _width, variant: variant),
+          HikaLogo(
+            width: _width,
+            variant: HikaLogoVariant.rings,
+            color: context.colors.positive,
+          ),
+        ],
+      ),
+    );
+  }
+}
+
 /// Every illustration at the inline size (120).
 class IllustrationsSection extends StatelessWidget {
   const IllustrationsSection({super.key});
diff --git a/lib/core/dev/design_gallery/design_gallery_page.dart b/lib/core/dev/design_gallery/design_gallery_page.dart
index f609bdc..48d722e 100644
--- a/lib/core/dev/design_gallery/design_gallery_page.dart
+++ b/lib/core/dev/design_gallery/design_gallery_page.dart
@@ -24,6 +24,7 @@ class DesignGalleryPage extends StatelessWidget {
           ShadowsSection(),
           IconsSection(),
           IllustrationsSection(),
+          LogoSection(),
         ],
       ),
     );
diff --git a/lib/core/widgets/hika_logo.dart b/lib/core/widgets/hika_logo.dart
new file mode 100644
index 0000000..86f93bd
--- /dev/null
+++ b/lib/core/widgets/hika_logo.dart
@@ -0,0 +1,49 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_svg/flutter_svg.dart';
+
+import '../theme/theme_context.dart';
+
+/// Parts of the logo, one color each (vectorized from the design's masks).
+enum HikaLogoVariant {
+  /// Rings + word: splash, welcome.
+  full,
+
+  /// Rings only: the stamp's outline.
+  rings,
+
+  /// Word only: inside the stamp.
+  word;
+
+  String get asset => 'assets/logo/logo_$name.svg';
+}
+
+/// The Hika logo in one color, `primary` by default. The height follows the
+/// variant's aspect ratio. Decorative unless [semanticLabel] is given.
+class HikaLogo extends StatelessWidget {
+  const HikaLogo({
+    required this.width,
+    this.variant = HikaLogoVariant.full,
+    this.color,
+    this.semanticLabel,
+    super.key,
+  });
+
+  final double width;
+  final HikaLogoVariant variant;
+  final Color? color;
+  final String? semanticLabel;
+
+  @override
+  Widget build(BuildContext context) {
+    return SvgPicture.asset(
+      variant.asset,
+      width: width,
+      colorFilter: ColorFilter.mode(
+        color ?? context.colors.primary,
+        BlendMode.srcIn,
+      ),
+      semanticsLabel: semanticLabel,
+      excludeFromSemantics: semanticLabel == null,
+    );
+  }
+}
diff --git a/pubspec.yaml b/pubspec.yaml
index db64f69..326df26 100644
--- a/pubspec.yaml
+++ b/pubspec.yaml
@@ -76,6 +76,7 @@ flutter:
     - assets/fonts/OFL-ReadexPro.txt
     - assets/icons/
     - assets/illustrations/
+    - assets/logo/
 
   fonts:
     - family: BalooBhaijaan2
diff --git a/test/core/widgets/hika_logo_test.dart b/test/core/widgets/hika_logo_test.dart
new file mode 100644
index 0000000..52e3781
--- /dev/null
+++ b/test/core/widgets/hika_logo_test.dart
@@ -0,0 +1,56 @@
+import 'dart:io';
+
+import 'package:flutter/material.dart';
+import 'package:flutter_svg/flutter_svg.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_logo.dart';
+
+void main() {
+  Future<SvgPicture> pumpLogo(WidgetTester tester, HikaLogo logo) async {
+    await tester.pumpWidget(MaterialApp(theme: HikaTheme.light(), home: logo));
+    return tester.widget<SvgPicture>(find.byType(SvgPicture));
+  }
+
+  group('HikaLogoVariant', () {
+    test('should have an asset file for every variant', () {
+      for (final variant in HikaLogoVariant.values) {
+        expect(File(variant.asset).existsSync(), isTrue, reason: variant.name);
+      }
+    });
+  });
+
+  group('HikaLogo', () {
+    testWidgets('should use primary color when no color is given', (
+      tester,
+    ) async {
+      final picture = await pumpLogo(tester, const HikaLogo(width: 120));
+
+      expect(
+        picture.colorFilter,
+        ColorFilter.mode(HikaColors.light.primary, BlendMode.srcIn),
+      );
+    });
+
+    testWidgets('should load rings asset when variant is rings', (
+      tester,
+    ) async {
+      final picture = await pumpLogo(
+        tester,
+        const HikaLogo(width: 120, variant: HikaLogoVariant.rings),
+      );
+
+      final loader = picture.bytesLoader as SvgAssetLoader;
+      expect(loader.assetName, HikaLogoVariant.rings.asset);
+    });
+
+    testWidgets('should be excluded from semantics when no label is given', (
+      tester,
+    ) async {
+      final picture = await pumpLogo(tester, const HikaLogo(width: 120));
+
+      expect(picture.excludeFromSemantics, isTrue);
+    });
+  });
+}
````

Generated / asset files (not shown):

```text
 assets/logo/logo_full.svg  | 1 +
 assets/logo/logo_rings.svg | 1 +
 assets/logo/logo_word.svg  | 1 +
 3 files changed, 3 insertions(+)
```

### 6b1ed6d — test(design-system): address assets review nits (only this task's files)

````diff
diff --git a/test/core/dev/design_gallery/design_gallery_page_test.dart b/test/core/dev/design_gallery/design_gallery_page_test.dart
index 5b22521..1094fb7 100644
--- a/test/core/dev/design_gallery/design_gallery_page_test.dart
+++ b/test/core/dev/design_gallery/design_gallery_page_test.dart
@@ -13,6 +13,7 @@ void main() {
       'Shadows',
       'Icons',
       'Illustrations',
+      'Logo',
     ];
 
     // Smallest and largest supported widths, at the largest supported font scale.
````
