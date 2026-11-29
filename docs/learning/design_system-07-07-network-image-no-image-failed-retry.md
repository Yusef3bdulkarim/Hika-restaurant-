# design_system-07-07 — `HikaNetworkImage` no image + failed + retry

## Problem
- Items without a photo and photos that fail to load must still look intentional (design `M1-Images`): a muted placeholder with the name, and a failed tile the user can tap to load again
- 07-06 left both as empty boxes

## Assumptions
- Big vs small = the box's **short side** ≥ 120 (plan said width). Same for squares; safer for a 4:3 box that is wide but short
- Circle no-photo name uses `micro` (12/500); the design shows 11 px, which has no token
- Name and failed texts: centered, 2 lines max, ellipsis, 8 padding (design does not say; keeps 130 % font from overflowing)
- The no-photo name is read as plain text; the oven icon stays decorative
- Failed circle (64) = icon 20, failed small rounded (96) = icon 22 (from the SVG sizes in `M1-Images`)
- If `evictFromCache` throws, the error is not caught (it is a real bug worth seeing, not a user state)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `StatefulWidget` with an `_attempt` counter as the `CachedNetworkImage` key | a `retry` callback from the parent | retry is a pure UI concern; the caller should not manage it | the widget is no longer stateless |
| New `ValueKey` per retry | `setState` alone | the provider is equal (same url), so `OctoImage` would keep the old failed stream; a new key = new state = new load (mutation proved it) | the whole subtree is rebuilt on retry (cheap) |
| `CachedNetworkImage.evictFromCache` before reload | rebuild only | the loader already drops the failed load from `ImageCache`, but a **corrupt file on disk** would fail forever; evict removes it | one extra disk call per tap |
| Failed tile through `HikaPressable` with `semanticLabel` | `GestureDetector` + `Semantics` | same press scale + button semantics as every tap target (04 rule) | none real |
| Every failed tile is tappable (plan assumption 6) | only the big one | small ones would be a dead end | no visible hint on small tiles |
| `_line` helper (`Flexible` + `Text`, 2 lines, ellipsis) | plain `Text` | a tight box ends the text, never overflows | long names cut |
| `FakeCacheManager.failing()` + `requests` + `removedKeys` | a mock with `verify` | stays a `Fake` (rule: no mockito, minimal surface); counts are enough | 2 public fields on a test helper |

## Thinking steps
1. Read `M1-Images` markup: colors, gaps (6 big / 4 small), icon sizes (22 / 18 placeholder, 24 / 22 / 20 failed), text sizes
2. Read the package: `evictFromCache` signature, provider `==` (url + scale), loader evicts `ImageCache` on error
3. Decide how to force a reload → new key per attempt
4. Build `_noPhoto` (3 cases) and `_failed` (big / small rounded / small circle) with `LayoutBuilder` + `switch` with `when`
5. ARB keys (no tashkeel, no punctuation), gallery rows for null + broken url in 3 sizes
6. Tests + 5 mutations (no `setState`, no key, threshold 200, icon in circle, no label): each caught

## Files
- `lib/core/widgets/hika_network_image.dart` — stateful, no-photo + failed + retry
- `lib/core/l10n/app_ar.arb` — `imageFailed`, `imageRetry`, `imageFailedLabel`
- `lib/core/dev/design_gallery/media_sections.dart` — `_StateRow` (156 / 96 / 64) for no-photo and failed
- `test/helpers/fake_cache_manager.dart` — `.failing()`, `requests`, `removeFile` → `removedKeys`
- `test/core/widgets/hika_network_image_test.dart` — 7 new tests

## Principles & patterns
- **Key to reset state** — `ValueKey(_attempt)`; overkill when the input itself changes (Flutter re-resolves on a new provider)
- **Sealed class + `switch` with guards** — `_ when _isBig(box)` first, then per shape; overkill with one size
- **Fake over mock** — the fake records what the widget asked for; the test asserts the record
- **Mutation testing** — break the code on purpose, the test must fail

## Tests
- `should show surfaceMuted with oven icon and name when url is null` — big placeholder: bg, oven 22, caption text
- `should show the small placeholder when width is under 120` — oven 18, micro text
- `should show the name only when shape is circle and url is null` — circle bg, no icon
- `should show the failed tile with text and retry when the load fails and width is 120 or more` — white box + border, image-off 24, both texts
- `should show the icon only when the load fails and width is under 120` — icon 22, no text
- `should reload when the failed tile is tapped` — disk file evicted for the url + a second file request
- `should read the failed label as a button` — label with the name, button, tap action
- Not tested: failed circle icon 20 (same code path as 22, only the number); a real network failure (needs a device; gallery shows it)

## Quiz
1. Why does `setState` alone not reload the photo, even though the widget rebuilds?
2. The loader already evicts a failed load from `ImageCache`. Which case still needs `evictFromCache`?
3. Why is "big" decided by the short side and not by the width?
4. Why is the name text wrapped in `Flexible` inside a `Column` with `mainAxisSize.min`?
5. How does the reload test prove the reload without a real image?

## Diff
````diff
diff --git a/lib/core/dev/design_gallery/media_sections.dart b/lib/core/dev/design_gallery/media_sections.dart
index 810559a..4c0e62a 100644
--- a/lib/core/dev/design_gallery/media_sections.dart
+++ b/lib/core/dev/design_gallery/media_sections.dart
@@ -6,8 +6,8 @@ import '../../widgets/hika_network_image.dart';
 import 'gallery_section.dart';
 
 /// Network images in the 3 shapes the app uses (`M1-Images`): card 1:1,
-/// category circle, item details 4:3. Needs the network: offline it shows
-/// the failed frame.
+/// category circle, item details 4:3, then the no-photo and failed states.
+/// Needs the network: offline the photos show the failed state.
 class ImagesSection extends StatelessWidget {
   const ImagesSection({super.key});
 
@@ -16,6 +16,10 @@ class ImagesSection extends StatelessWidget {
       'https://upload.wikimedia.org/wikipedia/commons/a/a3/Eq_it-na_pizza-margherita_sep2005_sml.jpg';
   static const _name = 'بيتزا مارجريتا';
 
+  /// A missing file on the same host: always the failed state.
+  static const _brokenUrl =
+      'https://upload.wikimedia.org/wikipedia/commons/0/00/hika_missing.png';
+
   @override
   Widget build(BuildContext context) {
     return const GallerySection(
@@ -56,8 +60,46 @@ class ImagesSection extends StatelessWidget {
               shape: HikaImageRounded(HikaRadii.lg),
             ),
           ),
+          _StateRow(url: null),
+          _StateRow(url: _brokenUrl),
         ],
       ),
     );
   }
 }
+
+/// One state in the 3 sizes of `M1-Images`: card 156, small 96, circle 64.
+/// [url] null = no photo, a broken url = failed (tap to retry).
+class _StateRow extends StatelessWidget {
+  const _StateRow({required this.url});
+
+  final String? url;
+
+  @override
+  Widget build(BuildContext context) {
+    return Wrap(
+      spacing: HikaSpacing.md,
+      runSpacing: HikaSpacing.md,
+      crossAxisAlignment: WrapCrossAlignment.center,
+      children: [
+        SizedBox.square(
+          dimension: 156,
+          child: HikaNetworkImage(url: url, name: 'كريب بانيه', inset: 10),
+        ),
+        SizedBox.square(
+          dimension: 96,
+          child: HikaNetworkImage(url: url, name: 'باستا فراخ', inset: 6),
+        ),
+        SizedBox.square(
+          dimension: 64,
+          child: HikaNetworkImage(
+            url: url,
+            name: 'مشروبات',
+            shape: const HikaImageCircle(),
+            inset: 3,
+          ),
+        ),
+      ],
+    );
+  }
+}
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index f81dda1..119c473 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -180,6 +180,24 @@
   "@loadingLabel": {
     "description": "Screen reader label of a skeleton block shown while content loads."
   },
+  "imageFailed": "تعذر تحميل الصورة",
+  "@imageFailed": {
+    "description": "Text on a menu photo tile when the photo failed to load."
+  },
+  "imageRetry": "إعادة التحميل",
+  "@imageRetry": {
+    "description": "Action text on a failed menu photo tile: tap to load the photo again."
+  },
+  "imageFailedLabel": "تعذر تحميل صورة {name} اضغط لإعادة التحميل",
+  "@imageFailedLabel": {
+    "description": "Screen reader label of a failed menu photo tile (a button that reloads the photo).",
+    "placeholders": {
+      "name": {
+        "type": "String",
+        "example": "بيتزا تونة"
+      }
+    }
+  },
   "retry": "إعادة المحاولة",
   "@retry": {
     "description": "Button that tries a failed load again."
diff --git a/lib/core/widgets/hika_network_image.dart b/lib/core/widgets/hika_network_image.dart
index 3ef92a8..84e7350 100644
--- a/lib/core/widgets/hika_network_image.dart
+++ b/lib/core/widgets/hika_network_image.dart
@@ -2,9 +2,13 @@ import 'package:cached_network_image/cached_network_image.dart';
 import 'package:flutter/material.dart';
 import 'package:flutter_cache_manager/flutter_cache_manager.dart';
 
+import '../l10n/generated/app_localizations.dart';
 import '../theme/hika_motion.dart';
 import '../theme/hika_radii.dart';
+import '../theme/hika_spacing.dart';
 import '../theme/theme_context.dart';
+import 'hika_icon.dart';
+import 'hika_pressable.dart';
 import 'skeleton.dart';
 
 /// The outline of a [HikaNetworkImage].
@@ -31,7 +35,12 @@ final class HikaImageCircle extends HikaImageShape {
 /// `border`, [inset] from its edge, `contain`, clipped to [shape].
 /// While loading: a shining skeleton in the same shape, then the photo fades
 /// in over `base` (at once with reduced motion). Screen readers hear [name].
-class HikaNetworkImage extends StatelessWidget {
+///
+/// No photo ([url] null): a `surfaceMuted` shape with the oven icon and
+/// [name] (name only in a circle). Failed: the white box with the image-off
+/// icon, plus text and retry when big; tapping it loads the photo again.
+/// Big = the box's short side is 120 or more (card 156), else small (96).
+class HikaNetworkImage extends StatefulWidget {
   const HikaNetworkImage({
     required this.url,
     required this.name,
@@ -54,52 +63,69 @@ class HikaNetworkImage extends StatelessWidget {
   /// Null = the package's default disk cache.
   final BaseCacheManager? cacheManager;
 
+  @override
+  State<HikaNetworkImage> createState() => _HikaNetworkImageState();
+}
+
+class _HikaNetworkImageState extends State<HikaNetworkImage> {
+  static const _bigMinSide = 120.0;
+
+  /// Bumped on retry: a new key gives the photo a fresh load.
+  int _attempt = 0;
+
+  Future<void> _retry(String url) async {
+    // Also drops a broken file from the disk cache, not only the failed load.
+    await CachedNetworkImage.evictFromCache(
+      url,
+      cacheManager: widget.cacheManager,
+    );
+    if (mounted) setState(() => _attempt++);
+  }
+
   @override
   Widget build(BuildContext context) {
-    final c = context.colors;
-    final url = this.url;
+    final url = widget.url;
     final fade = MediaQuery.disableAnimationsOf(context)
         ? Duration.zero
         : HikaMotion.base;
 
     return SizedBox.expand(
       child: url == null
-          // No photo: the muted shape (icon and name come with the empty
-          // state, task 07-07).
-          ? DecoratedBox(
-              decoration: ShapeDecoration(
-                color: c.surfaceMuted,
-                shape: _outline(),
-              ),
-            )
+          ? _noPhoto(context)
           : CachedNetworkImage(
+              key: ValueKey(_attempt),
               imageUrl: url,
-              cacheManager: cacheManager,
+              cacheManager: widget.cacheManager,
               fadeInDuration: fade,
               fadeOutDuration: fade,
               placeholder: (context, _) => _skeleton(),
               imageBuilder: (context, image) => _framed(
                 context,
-                Image(image: image, fit: BoxFit.contain, semanticLabel: name),
+                Image(
+                  image: image,
+                  fit: BoxFit.contain,
+                  semanticLabel: widget.name,
+                ),
               ),
-              // A failed photo keeps the frame (icon, text and retry come
-              // with the failed state, task 07-07).
-              errorWidget: (context, _, _) => _framed(context, null),
+              errorWidget: (context, _, _) => _failed(context, url),
             ),
     );
   }
 
-  ShapeBorder _outline({BorderSide side = BorderSide.none}) => switch (shape) {
-    HikaImageRounded(:final radius) => RoundedRectangleBorder(
-      borderRadius: BorderRadius.circular(radius),
-      side: side,
-    ),
-    HikaImageCircle() => CircleBorder(side: side),
-  };
+  ShapeBorder _outline({BorderSide side = BorderSide.none}) =>
+      switch (widget.shape) {
+        HikaImageRounded(:final radius) => RoundedRectangleBorder(
+          borderRadius: BorderRadius.circular(radius),
+          side: side,
+        ),
+        HikaImageCircle() => CircleBorder(side: side),
+      };
+
+  bool _isBig(BoxConstraints box) => box.biggest.shortestSide >= _bigMinSide;
 
   Widget _skeleton() => HikaShimmer(
     child: LayoutBuilder(
-      builder: (context, box) => switch (shape) {
+      builder: (context, box) => switch (widget.shape) {
         HikaImageRounded(:final radius) => SkeletonBox(
           width: box.maxWidth,
           height: box.maxHeight,
@@ -113,20 +139,105 @@ class HikaNetworkImage extends StatelessWidget {
   );
 
   /// The white box with its border, and [photo] clipped to the shape inside.
-  Widget _framed(BuildContext context, Widget? photo) {
+  Widget _framed(BuildContext context, Widget photo) {
     final c = context.colors;
     final outline = _outline(side: BorderSide(color: c.border));
     return DecoratedBox(
       decoration: ShapeDecoration(color: c.surface, shape: outline),
-      child: photo == null
-          ? null
-          : ClipPath(
-              clipper: ShapeBorderClipper(shape: _outline()),
-              child: Padding(
-                padding: EdgeInsets.all(inset),
-                child: SizedBox.expand(child: photo),
+      child: ClipPath(
+        clipper: ShapeBorderClipper(shape: _outline()),
+        child: Padding(
+          padding: EdgeInsets.all(widget.inset),
+          child: SizedBox.expand(child: photo),
+        ),
+      ),
+    );
+  }
+
+  /// The item has no photo: muted shape, oven icon and the name.
+  Widget _noPhoto(BuildContext context) {
+    final c = context.colors;
+    final t = context.textStyles;
+    Widget name(TextStyle style) =>
+        _line(widget.name, style.copyWith(color: c.textSecondary));
+    Widget oven(double size) =>
+        HikaIcon(HikaIcons.oven, size: size, color: c.textSecondary);
+
+    return DecoratedBox(
+      decoration: ShapeDecoration(color: c.surfaceMuted, shape: _outline()),
+      child: LayoutBuilder(
+        builder: (context, box) => switch (widget.shape) {
+          HikaImageCircle() => _centered(gap: 0, [name(t.micro)]),
+          HikaImageRounded() when _isBig(box) => _centered(
+            gap: HikaSpacing.inline,
+            [oven(22), name(t.caption)],
+          ),
+          HikaImageRounded() => _centered(gap: HikaSpacing.xs, [
+            oven(18),
+            name(t.micro),
+          ]),
+        },
+      ),
+    );
+  }
+
+  /// The photo failed: white box, image-off icon, tap to load it again.
+  Widget _failed(BuildContext context, String url) {
+    final c = context.colors;
+    final t = context.textStyles;
+    final l10n = AppLocalizations.of(context);
+    Widget icon(double size) =>
+        HikaIcon(HikaIcons.imageOff, size: size, color: c.textSecondary);
+
+    return HikaPressable(
+      onTap: () => _retry(url),
+      semanticLabel: l10n.imageFailedLabel(widget.name),
+      builder: (context, _) => DecoratedBox(
+        decoration: ShapeDecoration(
+          color: c.surface,
+          shape: _outline(side: BorderSide(color: c.border)),
+        ),
+        child: LayoutBuilder(
+          builder: (context, box) => switch (widget.shape) {
+            _ when _isBig(box) => _centered(gap: HikaSpacing.inline, [
+              icon(24),
+              _line(
+                l10n.imageFailed,
+                t.caption.copyWith(color: c.textSecondary),
               ),
-            ),
+              _line(
+                l10n.imageRetry,
+                t.captionSemibold.copyWith(color: c.primaryDeep),
+              ),
+            ]),
+            HikaImageCircle() => Center(child: icon(20)),
+            HikaImageRounded() => Center(child: icon(22)),
+          },
+        ),
+      ),
     );
   }
+
+  Widget _centered(List<Widget> children, {required double gap}) => Padding(
+    padding: const EdgeInsets.all(HikaSpacing.sm),
+    child: Center(
+      child: Column(
+        mainAxisSize: MainAxisSize.min,
+        spacing: gap,
+        children: children,
+      ),
+    ),
+  );
+
+  /// Centered text, 2 lines at most; [Flexible] so a tight box ends it with
+  /// an ellipsis instead of overflowing.
+  Widget _line(String text, TextStyle style) => Flexible(
+    child: Text(
+      text,
+      textAlign: TextAlign.center,
+      maxLines: 2,
+      overflow: TextOverflow.ellipsis,
+      style: style,
+    ),
+  );
 }
diff --git a/test/core/widgets/hika_network_image_test.dart b/test/core/widgets/hika_network_image_test.dart
index 2254692..c694773 100644
--- a/test/core/widgets/hika_network_image_test.dart
+++ b/test/core/widgets/hika_network_image_test.dart
@@ -5,7 +5,9 @@ import 'package:hika_app/core/l10n/generated/app_localizations.dart';
 import 'package:hika_app/core/theme/hika_colors.dart';
 import 'package:hika_app/core/theme/hika_motion.dart';
 import 'package:hika_app/core/theme/hika_radii.dart';
+import 'package:hika_app/core/theme/hika_text_styles.dart';
 import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_icon.dart';
 import 'package:hika_app/core/widgets/hika_network_image.dart';
 import 'package:hika_app/core/widgets/skeleton.dart';
 
@@ -13,6 +15,7 @@ import '../../helpers/fake_cache_manager.dart';
 
 void main() {
   const colors = HikaColors.light;
+  const styles = HikaTextStyles.standard;
   const url = 'https://example.com/pizza.png';
   const name = 'بيتزا تونة';
   const size = 156.0;
@@ -24,11 +27,12 @@ void main() {
       ..clearLiveImages();
   });
 
-  /// Pumps [image] in a [size] box.
+  /// Pumps [image] in a [dimension] square (card size by default).
   Future<void> pump(
     WidgetTester tester,
     HikaNetworkImage image, {
     bool disableAnimations = false,
+    double dimension = size,
   }) => tester.pumpWidget(
     MaterialApp(
       theme: HikaTheme.light(),
@@ -38,7 +42,7 @@ void main() {
       home: MediaQuery(
         data: MediaQueryData(disableAnimations: disableAnimations),
         child: Center(
-          child: SizedBox.square(dimension: size, child: image),
+          child: SizedBox.square(dimension: dimension, child: image),
         ),
       ),
     ),
@@ -71,6 +75,37 @@ void main() {
               .decoration
           as ShapeDecoration;
 
+  /// Pumps a photo whose load fails, until the failed tile shows.
+  Future<void> pumpFailed(
+    WidgetTester tester,
+    FakeCacheManager cache, {
+    double dimension = size,
+  }) async {
+    await pump(
+      tester,
+      HikaNetworkImage(url: url, name: name, cacheManager: cache),
+      dimension: dimension,
+    );
+    await tester.pump();
+  }
+
+  /// The shape painted behind [inside].
+  ShapeDecoration background(WidgetTester tester, Finder inside) =>
+      tester
+              .widget<DecoratedBox>(
+                find
+                    .ancestor(of: inside, matching: find.byType(DecoratedBox))
+                    .first,
+              )
+              .decoration
+          as ShapeDecoration;
+
+  HikaIcon icon(WidgetTester tester) =>
+      tester.widget<HikaIcon>(find.byType(HikaIcon));
+
+  TextStyle textStyle(WidgetTester tester, String text) =>
+      tester.widget<Text>(find.text(text)).style!;
+
   group('HikaNetworkImage', () {
     testWidgets('should show a skeleton in the same shape while loading', (
       tester,
@@ -252,5 +287,128 @@ void main() {
       );
       semantics.dispose();
     });
+
+    testWidgets(
+      'should show surfaceMuted with oven icon and name when url is null',
+      (tester) async {
+        // Arrange + Act
+        await pump(tester, const HikaNetworkImage(url: null, name: name));
+
+        // Assert
+        expect(background(tester, find.text(name)).color, colors.surfaceMuted);
+        expect(icon(tester).icon, HikaIcons.oven);
+        expect(icon(tester).size, 22);
+        expect(textStyle(tester, name).fontSize, styles.caption.fontSize);
+      },
+    );
+
+    testWidgets('should show the small placeholder when width is under 120', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const HikaNetworkImage(url: null, name: name),
+        dimension: 96,
+      );
+
+      // Assert
+      expect(icon(tester).icon, HikaIcons.oven);
+      expect(icon(tester).size, 18);
+      expect(textStyle(tester, name).fontSize, styles.micro.fontSize);
+    });
+
+    testWidgets(
+      'should show the name only when shape is circle and url is null',
+      (tester) async {
+        // Arrange + Act
+        await pump(
+          tester,
+          const HikaNetworkImage(
+            url: null,
+            name: name,
+            shape: HikaImageCircle(),
+          ),
+          dimension: 64,
+        );
+
+        // Assert
+        final box = background(tester, find.text(name));
+        expect(box.color, colors.surfaceMuted);
+        expect(box.shape, const CircleBorder());
+        expect(find.byType(HikaIcon), findsNothing);
+      },
+    );
+
+    testWidgets(
+      'should show the failed tile with text and retry when the load fails '
+      'and width is 120 or more',
+      (tester) async {
+        // Arrange + Act
+        await pumpFailed(tester, FakeCacheManager.failing());
+
+        // Assert
+        final box = background(tester, find.byType(HikaIcon));
+        expect(box.color, colors.surface);
+        expect(
+          box.shape,
+          RoundedRectangleBorder(
+            borderRadius: BorderRadius.circular(HikaRadii.md),
+            side: BorderSide(color: colors.border),
+          ),
+        );
+        expect(icon(tester).icon, HikaIcons.imageOff);
+        expect(icon(tester).size, 24);
+        expect(find.text('تعذر تحميل الصورة'), findsOneWidget);
+        expect(find.text('إعادة التحميل'), findsOneWidget);
+      },
+    );
+
+    testWidgets(
+      'should show the icon only when the load fails and width is under 120',
+      (tester) async {
+        // Arrange + Act
+        await pumpFailed(tester, FakeCacheManager.failing(), dimension: 96);
+
+        // Assert
+        expect(icon(tester).icon, HikaIcons.imageOff);
+        expect(icon(tester).size, 22);
+        expect(find.byType(Text), findsNothing);
+      },
+    );
+
+    testWidgets('should reload when the failed tile is tapped', (tester) async {
+      // Arrange
+      final cache = FakeCacheManager.failing();
+      await pumpFailed(tester, cache);
+
+      // Act
+      await tester.tap(find.byType(HikaNetworkImage));
+      await tester.pump();
+
+      // Assert
+      expect(cache.removedKeys, [url]);
+      expect(cache.requests, 2);
+    });
+
+    testWidgets('should read the failed label as a button', (tester) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pumpFailed(tester, FakeCacheManager.failing());
+
+      // Assert
+      const label = 'تعذر تحميل صورة $name اضغط لإعادة التحميل';
+      expect(
+        tester.getSemantics(find.bySemanticsLabel(label)),
+        isSemantics(
+          label: label,
+          isButton: true,
+          hasTapAction: true,
+        ),
+      );
+      semantics.dispose();
+    });
   });
 }
diff --git a/test/helpers/fake_cache_manager.dart b/test/helpers/fake_cache_manager.dart
index 7ede973..77926d8 100644
--- a/test/helpers/fake_cache_manager.dart
+++ b/test/helpers/fake_cache_manager.dart
@@ -10,12 +10,22 @@ import 'package:flutter_test/flutter_test.dart';
 /// `HikaNetworkImage` tests.
 class FakeCacheManager extends Fake implements BaseCacheManager {
   /// Never answers: the image stays loading.
-  FakeCacheManager.loading() : _bytes = null;
+  FakeCacheManager.loading() : _bytes = null, _fails = false;
 
   /// Answers every url at once with [bytes] (see [pngBytes]).
-  FakeCacheManager.loaded(Uint8List bytes) : _bytes = bytes;
+  FakeCacheManager.loaded(Uint8List bytes) : _bytes = bytes, _fails = false;
+
+  /// Answers every url at once with an error: the image fails.
+  FakeCacheManager.failing() : _bytes = null, _fails = true;
 
   final Uint8List? _bytes;
+  final bool _fails;
+
+  /// How many times a file was asked for.
+  int requests = 0;
+
+  /// The keys dropped from the cache, in order.
+  final removedKeys = <String>[];
 
   @override
   Stream<FileResponse> getFileStream(
@@ -24,11 +34,18 @@ class FakeCacheManager extends Fake implements BaseCacheManager {
     Map<String, String>? headers,
     bool withProgress = false,
   }) {
+    requests++;
+    if (_fails) {
+      return Stream.error(const HttpExceptionWithStatus(404, 'Not found'));
+    }
     final bytes = _bytes;
     if (bytes == null) return StreamController<FileResponse>().stream;
     final file = MemoryFileSystem().file('image.png')..writeAsBytesSync(bytes);
     return Stream.value(FileInfo(file, FileSource.Cache, DateTime(2100), url));
   }
+
+  @override
+  Future<void> removeFile(String key) async => removedKeys.add(key);
 }
 
 /// A 4 × 4 PNG. Real image work: call it inside `tester.runAsync`.
````
