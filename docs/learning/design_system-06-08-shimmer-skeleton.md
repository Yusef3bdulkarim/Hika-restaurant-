# design_system-06-08 — `HikaShimmer` + `SkeletonBox`

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- While data loads, screens show grey shapes with the real sizes (menu card, banner, category circles) instead of a spinner, and they shine.
- Two pieces: `SkeletonBox` (one shape) and `HikaShimmer` (one shine for all shapes under it, one screen-reader label). Card-shaped skeletons are built in E3 / E4 from these.

## Assumptions
- Shine from `M1-Feedback` CSS: `linear-gradient(90deg, surfaceMuted 0-35 %, background 50 %, surfaceMuted 65-100 %)`, `background-size 200 %`, position `100 % → -100 %`, `1.2 s linear infinite`. So the highlight moves left to right, even in RTL (the CSS ignores direction), and is off the block for half of each cycle.
- One sweep over the whole block (plan: "shine together"); the CSS sweeps each shape on its own.
- Default radius `sm` (8, text lines); images pass `md`; circles have their own ctor.
- ARB `loadingLabel` = «جار التحميل» (app-text rule: no tashkeel; the plan and design write «جارٍ»).

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `ShaderMask(srcATop)` over the shapes, one `AnimationController` in `HikaShimmer` | Each `SkeletonBox` animates its own gradient · `shimmer` package | One ticker for a whole screen, shapes stay plain `DecoratedBox`es; no new package for ~40 lines | The sweep spans the block, not each shape |
| Shapes paint `surfaceMuted` themselves; the mask recolors them | Shapes paint nothing, mask gives color | With reduced motion the mask is removed and the shapes still look right | Two places know `surfaceMuted` (shape + gradient) |
| Reduced motion read in `didChangeDependencies` → `stop()` / `repeat()` | Read once in `initState` | Follows the setting live, and `MediaQuery` can't be read in `initState` | — |
| `Semantics(container, label)` + `ExcludeSemantics(child)` | Label on each shape · `aria-busy` style live region | Design: one «جار التحميل» per block, shapes say nothing | A screen with 3 blocks reads it 3 times (wrap them in one shimmer) |
| `SkeletonBox(width?)`: `null` = fill the width | Required width | Text lines often fill their column | Under loose constraints it takes all the width it can |
| Period 1.2 s as a local const | New `HikaMotion` token | Off the motion scale, one use (plan assumption 8) | — |

## Thinking steps
1. Read the `.hk-sk` CSS and turned `background-position` math into a shader rect: width `2W`, left `-W + 2W·t` → highlight at `2W·t`.
2. Picked `ShaderMask` so many shapes share one controller; `srcATop` keeps the shapes' alpha (radius, circle).
3. Tests read the controller from the `AnimatedBuilder` (public `animation`) to check 600 ms = half, 1200 ms = back to 0.
4. 9 mutations (period 1000, reduced motion ignored ×2, no `ExcludeSemantics`, no dispose, square circle, default `md`, no fill width, wrong color): all failed their test. The first fill-width test passed with the mutation (tight parent), so it was rewritten with a loose parent (start-aligned `Column`).

## Files
- `lib/core/widgets/skeleton.dart` — `HikaShimmer` (controller, mask, semantics) + `SkeletonBox` / `SkeletonBox.circle`
- `lib/core/l10n/app_ar.arb` — `loadingLabel` + generated l10n
- `lib/core/dev/design_gallery/feedback_sections.dart` — `SkeletonSection` (text block + 96 image, 64 circle + label)
- `lib/core/dev/design_gallery/design_gallery_page.dart` — adds the section; gallery overflow test lists `Skeleton`
- `test/core/widgets/skeleton_test.dart` — 8 tests

## Principles & patterns
- **One ticker per block** — the parent owns the animation, children stay stateless — overkill for a single shape, but a menu screen has dozens.
- **Graceful fallback** — remove the effect, keep the base look (reduced motion = no mask, same shapes).
- **Mutation testing finds weak tests** — the tight-constraints parent hid the null-width case.

## Tests
- `should paint surfaceMuted with the given size and radius` · `should use the sm radius when none is given` · `should fill the width when width is null` · `should be a circle when SkeletonBox.circle`.
- `should repeat the shine every 1.2 s` — half at 600 ms, back to 0 at 1200 ms, still running.
- `should not animate when animations are disabled` — no running animation, no `ShaderMask`.
- `should read as one «جار التحميل» node and hide children` — child text is not in the semantics tree.
- `should dispose its controller when removed` — an undisposed running controller throws on unmount.
- Not tested: the gradient colors / stops and the sweep direction (a shader can't be read in a widget test; checked in the gallery).

## Quiz
1. Why `BlendMode.srcATop` and not `srcIn` or `srcOver`? What would the rounded corners look like with `srcOver`?
2. Why is reduced motion read in `didChangeDependencies` and not in `initState`?
3. A screen shows 3 skeleton cards, each wrapped in its own `HikaShimmer`. What do a TalkBack user and the CPU each get? How would you fix it?
4. Why did the first fill-width test pass even with `width: width` (no `double.infinity`)?
5. Where is the highlight at `t = 0.75`, and why is nothing shining then?

## Diff

````diff
diff --git a/lib/core/dev/design_gallery/design_gallery_page.dart b/lib/core/dev/design_gallery/design_gallery_page.dart
index d6cca27..b22ed30 100644
--- a/lib/core/dev/design_gallery/design_gallery_page.dart
+++ b/lib/core/dev/design_gallery/design_gallery_page.dart
@@ -41,6 +41,7 @@ class DesignGalleryPage extends StatelessWidget {
           AlertsSection(),
           SnackbarSection(),
           OverlaysSection(),
+          SkeletonSection(),
         ],
       ),
     );
diff --git a/lib/core/dev/design_gallery/feedback_sections.dart b/lib/core/dev/design_gallery/feedback_sections.dart
index 0d18189..3364a5e 100644
--- a/lib/core/dev/design_gallery/feedback_sections.dart
+++ b/lib/core/dev/design_gallery/feedback_sections.dart
@@ -1,5 +1,6 @@
 import 'package:flutter/material.dart';
 
+import '../../theme/hika_radii.dart';
 import '../../theme/hika_spacing.dart';
 import '../../widgets/hika_badge.dart';
 import '../../widgets/hika_bottom_sheet.dart';
@@ -8,6 +9,7 @@ import '../../widgets/hika_dialog.dart';
 import '../../widgets/hika_icon.dart';
 import '../../widgets/hika_snackbar.dart';
 import '../../widgets/inline_alert.dart';
+import '../../widgets/skeleton.dart';
 import 'gallery_section.dart';
 
 /// Badges: the 4 tones with the design's examples, and count badges.
@@ -225,3 +227,48 @@ class _SheetRows extends StatelessWidget {
     );
   }
 }
+
+/// Skeleton: a 96 image with a text block, and a 64 circle with a label,
+/// shining together (no shine with reduced motion).
+class SkeletonSection extends StatelessWidget {
+  const SkeletonSection({super.key});
+
+  @override
+  Widget build(BuildContext context) {
+    return const GallerySection(
+      title: 'Skeleton',
+      child: HikaShimmer(
+        child: Column(
+          crossAxisAlignment: CrossAxisAlignment.start,
+          spacing: HikaSpacing.lg,
+          children: [
+            Row(
+              spacing: HikaSpacing.md,
+              children: [
+                Expanded(
+                  child: Column(
+                    crossAxisAlignment: CrossAxisAlignment.start,
+                    spacing: HikaSpacing.sm,
+                    children: [
+                      SkeletonBox(width: 140, height: 14),
+                      SkeletonBox(height: 12),
+                      SkeletonBox(width: 64, height: 14),
+                    ],
+                  ),
+                ),
+                SkeletonBox(width: 96, height: 96, radius: HikaRadii.md),
+              ],
+            ),
+            Column(
+              spacing: HikaSpacing.inline,
+              children: [
+                SkeletonBox.circle(size: 64),
+                SkeletonBox(width: 40, height: 12),
+              ],
+            ),
+          ],
+        ),
+      ),
+    );
+  }
+}
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index 47c8fcb..499d15d 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -137,5 +137,9 @@
   "sheetClose": "إغلاق",
   "@sheetClose": {
     "description": "Screen reader label of the close button in a bottom sheet header."
+  },
+  "loadingLabel": "جار التحميل",
+  "@loadingLabel": {
+    "description": "Screen reader label of a skeleton block shown while content loads."
   }
 }
diff --git a/lib/core/widgets/skeleton.dart b/lib/core/widgets/skeleton.dart
new file mode 100644
index 0000000..be3f95f
--- /dev/null
+++ b/lib/core/widgets/skeleton.dart
@@ -0,0 +1,136 @@
+import 'package:flutter/material.dart';
+
+import '../l10n/generated/app_localizations.dart';
+import '../theme/hika_radii.dart';
+import '../theme/theme_context.dart';
+
+/// Makes the [SkeletonBox]es under it shine together (design `M1-Feedback`):
+/// a `background` highlight sweeps over the `surfaceMuted` shapes every
+/// 1.2 s, linear. With reduced motion the shapes stay still.
+///
+/// Screen readers hear one «جار التحميل» for the whole block; the shapes are
+/// hidden from them.
+class HikaShimmer extends StatefulWidget {
+  const HikaShimmer({required this.child, super.key});
+
+  final Widget child;
+
+  @override
+  State<HikaShimmer> createState() => _HikaShimmerState();
+}
+
+class _HikaShimmerState extends State<HikaShimmer>
+    with SingleTickerProviderStateMixin {
+  /// Off the motion scale, from the design.
+  static const _period = Duration(milliseconds: 1200);
+
+  late final AnimationController _controller = AnimationController(
+    vsync: this,
+    duration: _period,
+  );
+
+  @override
+  void didChangeDependencies() {
+    super.didChangeDependencies();
+    if (MediaQuery.disableAnimationsOf(context)) {
+      _controller.stop();
+    } else if (!_controller.isAnimating) {
+      _controller.repeat();
+    }
+  }
+
+  @override
+  void dispose() {
+    _controller.dispose();
+    super.dispose();
+  }
+
+  @override
+  Widget build(BuildContext context) {
+    final c = context.colors;
+    final shapes = ExcludeSemantics(child: widget.child);
+
+    return Semantics(
+      container: true,
+      label: AppLocalizations.of(context).loadingLabel,
+      child: MediaQuery.disableAnimationsOf(context)
+          ? shapes
+          : AnimatedBuilder(
+              animation: _controller,
+              builder: (context, child) => ShaderMask(
+                blendMode: BlendMode.srcATop,
+                shaderCallback: (bounds) => _shine(
+                  bounds,
+                  _controller.value,
+                  base: c.surfaceMuted,
+                  highlight: c.background,
+                ),
+                child: child,
+              ),
+              child: shapes,
+            ),
+    );
+  }
+
+  /// The design's CSS: a gradient twice as wide as the block, highlight in
+  /// the middle (35-50-65 %), moved so the highlight goes from the left edge
+  /// (t = 0) to one block width past the right edge (t = 1).
+  static Shader _shine(
+    Rect bounds,
+    double t, {
+    required Color base,
+    required Color highlight,
+  }) {
+    final width = bounds.width;
+    final rect = Rect.fromLTWH(
+      bounds.left - width + 2 * width * t,
+      bounds.top,
+      2 * width,
+      bounds.height,
+    );
+    return LinearGradient(
+      colors: [base, base, highlight, base, base],
+      stops: const [0, 0.35, 0.5, 0.65, 1],
+    ).createShader(rect);
+  }
+}
+
+/// A `surfaceMuted` shape with the real size and radius of what is loading.
+/// A null [width] fills the width it gets. Put it under a [HikaShimmer].
+class SkeletonBox extends StatelessWidget {
+  const SkeletonBox({
+    required this.height,
+    this.width,
+    this.radius = HikaRadii.sm,
+    super.key,
+  }) : _circle = false;
+
+  /// A [size] × [size] circle (avatars, category icons).
+  const SkeletonBox.circle({required double size, super.key})
+    : width = size,
+      height = size,
+      radius = 0,
+      _circle = true;
+
+  final double? width;
+  final double height;
+  final double radius;
+  final bool _circle;
+
+  @override
+  Widget build(BuildContext context) {
+    final color = context.colors.surfaceMuted;
+    return SizedBox(
+      width: width ?? double.infinity,
+      height: height,
+      child: DecoratedBox(
+        decoration: _circle
+            ? BoxDecoration(color: color, shape: BoxShape.circle)
+            : BoxDecoration(
+                color: color,
+                borderRadius: BorderRadius.circular(radius),
+              ),
+      ),
+    );
+  }
+}
diff --git a/test/core/dev/design_gallery/design_gallery_page_test.dart b/test/core/dev/design_gallery/design_gallery_page_test.dart
index c75e876..ff9b5ae 100644
--- a/test/core/dev/design_gallery/design_gallery_page_test.dart
+++ b/test/core/dev/design_gallery/design_gallery_page_test.dart
@@ -27,6 +27,7 @@ void main() {
       'Alerts',
       'Snackbar',
       'Overlays',
+      'Skeleton',
     ];
 
     // Smallest and largest supported widths, at the largest supported font scale.
diff --git a/test/core/widgets/skeleton_test.dart b/test/core/widgets/skeleton_test.dart
new file mode 100644
index 0000000..663b761
--- /dev/null
+++ b/test/core/widgets/skeleton_test.dart
@@ -0,0 +1,188 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_radii.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/skeleton.dart';
+
+void main() {
+  const colors = HikaColors.light;
+
+  Future<void> pump(
+    WidgetTester tester,
+    Widget child, {
+    bool reduceMotion = false,
+  }) => tester.pumpWidget(
+    MaterialApp(
+      theme: HikaTheme.light(),
+      locale: const Locale('ar'),
+      localizationsDelegates: AppLocalizations.localizationsDelegates,
+      supportedLocales: AppLocalizations.supportedLocales,
+      home: Builder(
+        builder: (outer) => MediaQuery(
+          data: MediaQuery.of(outer).copyWith(disableAnimations: reduceMotion),
+          child: Scaffold(
+            body: Align(alignment: Alignment.topCenter, child: child),
+          ),
+        ),
+      ),
+    ),
+  );
+
+  BoxDecoration decorationOf(WidgetTester tester) =>
+      tester
+              .widget<DecoratedBox>(
+                find.descendant(
+                  of: find.byType(SkeletonBox),
+                  matching: find.byType(DecoratedBox),
+                ),
+              )
+              .decoration
+          as BoxDecoration;
+
+  // The shine controller, read from the builder that repaints the shine.
+  AnimationController shine(WidgetTester tester) =>
+      tester
+              .widget<AnimatedBuilder>(
+                find.descendant(
+                  of: find.byType(HikaShimmer),
+                  matching: find.byType(AnimatedBuilder),
+                ),
+              )
+              .animation
+          as AnimationController;
+
+  const block = HikaShimmer(
+    child: Column(
+      children: [
+        SkeletonBox(height: 14, width: 120),
+        SkeletonBox.circle(size: 64),
+      ],
+    ),
+  );
+
+  group('SkeletonBox', () {
+    testWidgets('should paint surfaceMuted with the given size and radius', (
+      tester,
+    ) async {
+      // Arrange
+      const box = SkeletonBox(width: 96, height: 96, radius: HikaRadii.md);
+
+      // Act
+      await pump(tester, box);
+
+      // Assert
+      expect(tester.getSize(find.byType(SkeletonBox)), const Size(96, 96));
+      final decoration = decorationOf(tester);
+      expect(decoration.color, colors.surfaceMuted);
+      expect(decoration.borderRadius, BorderRadius.circular(HikaRadii.md));
+    });
+
+    testWidgets('should use the sm radius when none is given', (tester) async {
+      // Arrange
+      const box = SkeletonBox(width: 120, height: 14);
+
+      // Act
+      await pump(tester, box);
+
+      // Assert
+      expect(
+        decorationOf(tester).borderRadius,
+        BorderRadius.circular(HikaRadii.sm),
+      );
+    });
+
+    testWidgets('should fill the width when width is null', (tester) async {
+      // Arrange
+      // A start-aligned column gives loose width, like a text block.
+      const box = SizedBox(
+        width: 200,
+        child: Column(
+          crossAxisAlignment: CrossAxisAlignment.start,
+          children: [SkeletonBox(height: 14)],
+        ),
+      );
+
+      // Act
+      await pump(tester, box);
+
+      // Assert
+      expect(tester.getSize(find.byType(SkeletonBox)), const Size(200, 14));
+    });
+
+    testWidgets('should be a circle when SkeletonBox.circle', (tester) async {
+      // Arrange
+      const box = SkeletonBox.circle(size: 64);
+
+      // Act
+      await pump(tester, box);
+
+      // Assert
+      expect(tester.getSize(find.byType(SkeletonBox)), const Size(64, 64));
+      final decoration = decorationOf(tester);
+      expect(decoration.shape, BoxShape.circle);
+      expect(decoration.color, colors.surfaceMuted);
+    });
+  });
+
+  group('HikaShimmer', () {
+    testWidgets('should repeat the shine every 1.2 s', (tester) async {
+      // Arrange
+      await pump(tester, block);
+      final controller = shine(tester);
+
+      // Act
+      await tester.pump(const Duration(milliseconds: 600));
+      final half = controller.value;
+      await tester.pump(const Duration(milliseconds: 600));
+
+      // Assert
+      expect(half, closeTo(0.5, 0.01));
+      expect(controller.value, closeTo(0, 0.01));
+      expect(controller.isAnimating, isTrue);
+    });
+
+    testWidgets('should not animate when animations are disabled', (
+      tester,
+    ) async {
+      // Arrange
+      await pump(tester, block, reduceMotion: true);
+
+      // Act
+      await tester.pump(const Duration(milliseconds: 600));
+
+      // Assert
+      expect(tester.hasRunningAnimations, isFalse);
+      expect(find.byType(ShaderMask), findsNothing);
+    });
+
+    testWidgets('should read as one «جار التحميل» node and hide children', (
+      tester,
+    ) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+      const shimmer = HikaShimmer(child: Text('اسم الصنف'));
+
+      // Act
+      await pump(tester, shimmer);
+
+      // Assert
+      expect(find.bySemanticsLabel('جار التحميل'), findsOneWidget);
+      expect(find.bySemanticsLabel('اسم الصنف'), findsNothing);
+      semantics.dispose();
+    });
+
+    testWidgets('should dispose its controller when removed', (tester) async {
+      // Arrange
+      await pump(tester, block);
+
+      // Act
+      await pump(tester, const SizedBox());
+
+      // Assert: an undisposed running controller throws on unmount.
+      expect(tester.takeException(), isNull);
+      expect(find.byType(HikaShimmer), findsNothing);
+    });
+  });
+}
````
