# design_system-06-02 — `HikaBadge` + `HikaCountBadge` + tab count

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Cards need small labels (saving, best seller, new, sold out) and the orders page tabs need a count («الحالية 1», left over from 05).

## Assumptions
- Tone names describe the color role, not the content: `positive`, `brand`, `neutral`, `inverse`. The card picks one badge by priority (E3/E4), so the widget only documents the order.
- `counts` only on `HikaTabs.page`: the design shows counts on page tabs only. Menu tabs set it to `null`.
- A count of 0 shows nothing (an empty «الحالية 0» pill says nothing useful).
- No max like «9+» — not in the design; the cart counter (07) may add it.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| One file, two widgets + a private `_Pill` | Two files · `Container` in each | Same shape logic (min size, padding, centered text) used twice → shared, but private until another file needs it | `_Pill` is one more widget to read |
| `ConstrainedBox` + `Align(widthFactor: 1, heightFactor: 1)` | `Container(alignment:, constraints:)` | `Container` with `alignment` becomes an `Align` that fills the width it gets → a badge in a `Column` stretched to the screen width | 4 nested widgets instead of 1 |
| `minHeight` / `minWidth`, not fixed sizes | `height: 24` | Text grows at 130 % font; a fixed height would clip it | Badge height changes with the font scale |
| `counts: List<int?>?` next to `labels` | `List<HikaTab>` objects with label + count | Keeps the 05 API (`labels`) unchanged for every caller | Two lists that must have the same length → an `assert` |
| `assert` in `build()` | `assert` in the `const` constructor | `List.length` is not a constant expression; the gallery builds the tabs `const` | The check runs at build, not at creation |
| Count text through `formatNumber` | `count.toString()` | Same digits rule as everything else (English digits, comma) | — |

## Thinking steps
1. Read the design: 4 tones (24 high, radius `sm`, `micro`) and the tab count pill (min 20, `primary`).
2. Map each tone to two existing color tokens → a `switch` on the enum returns a record `(background, foreground)`.
3. First build used `Container(alignment:)`; noticed it fills the width → replaced by a hugging `_Pill`, and added a test that would catch it.
4. Tabs: keep `Tab(text:)` when there is no count, so the 05 behavior is untouched; with a count, `Tab(child: Row(label, badge))`.
5. Test font problem: the test font draws every digit 12 wide, so a one-digit badge is 24 in tests (≈ 20 on device). Shrinking the text (`TextScaler 0.5`) makes the minimum size the thing under test.
6. Mutations (each restored from a backup): remove `widthFactor`, remove `minWidth`, swap the brand bg, show count 0, remove the `assert` → each failed the matching test.

## Files
- `lib/core/widgets/hika_badge.dart` — `HikaBadgeTone`, `HikaBadge`, `HikaCountBadge`, private `_Pill`
- `lib/core/widgets/hika_tabs.dart` — `counts` on `.page`, `_tab()` builds a tab with a badge
- `lib/core/dev/design_gallery/feedback_sections.dart` — new file, `BadgesSection`
- `lib/core/dev/design_gallery/selection_sections.dart` — `TabsSection` page tab with count 1
- `lib/core/dev/design_gallery/design_gallery_page.dart` — adds `BadgesSection`
- `test/core/widgets/hika_badge_test.dart`, `test/core/widgets/hika_tabs_test.dart`, `test/core/dev/design_gallery/design_gallery_page_test.dart` — tests + `Badges` in the overflow list

## Principles & patterns
- **Enum with behavior** — `HikaBadgeTone._colors` keeps the tone → color table next to the enum — overkill if there were one tone.
- **Records for small returns** — `({Color background, Color foreground})` instead of a class — a class is better once it needs methods or is used outside the file.
- **Parallel lists + assert** — cheap API extension without breaking callers — becomes fragile past 2-3 lists; then switch to one list of objects.

## Tests
- `should use its bg and text colors when {tone}` (×4) — every tone maps to the right tokens (mutation on brand fails it).
- `should be at least 24 high with sm radius` — badge size rule.
- `should hug its label when the parent is wider` — catches the `Container(alignment:)` bug.
- `should be at least 20 × 20 when count is one digit` — with text at 0.5 scale, so the min size decides.
- `should use a primary pill with onPrimary text` — count colors and shape.
- `should show count with English digits and a comma` — `1200` → `1,200`.
- Tabs: badge after the label in RTL (on its left) · no badge for 0 / null · assert on wrong length.
- Not tested: semantics of a tab with a count (Material merges the tab texts; checked by TalkBack in the manual pass).

## Quiz
1. Why does `Container(alignment: …)` make a badge fill the screen width inside a `Column`, and how does `Align(widthFactor: 1)` fix it?
2. Why can't the length `assert` live in the `const` constructor?
3. Why does the one-digit count badge measure 24 wide in tests but about 20 on a device?
4. When would you replace `labels` + `counts` with a `List<HikaTab>`?
5. Why return a record from `_colors` instead of two separate getters?

## Diff

````diff
diff --git a/lib/core/dev/design_gallery/design_gallery_page.dart b/lib/core/dev/design_gallery/design_gallery_page.dart
index 4cd0906..ab47638 100644
--- a/lib/core/dev/design_gallery/design_gallery_page.dart
+++ b/lib/core/dev/design_gallery/design_gallery_page.dart
@@ -3,6 +3,7 @@ import 'package:flutter/material.dart';
 import '../../theme/hika_spacing.dart';
 import 'asset_sections.dart';
 import 'control_sections.dart';
+import 'feedback_sections.dart';
 import 'input_sections.dart';
 import 'selection_sections.dart';
 import 'token_sections.dart';
@@ -36,6 +37,7 @@ class DesignGalleryPage extends StatelessWidget {
           SegmentedSection(),
           RatingSection(),
           TabsSection(),
+          BadgesSection(),
         ],
       ),
     );
diff --git a/lib/core/dev/design_gallery/feedback_sections.dart b/lib/core/dev/design_gallery/feedback_sections.dart
new file mode 100644
index 0000000..c6adbf7
--- /dev/null
+++ b/lib/core/dev/design_gallery/feedback_sections.dart
@@ -0,0 +1,32 @@
+import 'package:flutter/material.dart';
+
+import '../../theme/hika_spacing.dart';
+import '../../widgets/hika_badge.dart';
+import 'gallery_section.dart';
+
+/// Badges: the 4 tones with the design's examples, and count badges.
+class BadgesSection extends StatelessWidget {
+  const BadgesSection({super.key});
+
+  static final _nbsp = String.fromCharCode(0xA0);
+
+  @override
+  Widget build(BuildContext context) {
+    return GallerySection(
+      title: 'Badges',
+      child: Wrap(
+        spacing: HikaSpacing.sm,
+        runSpacing: HikaSpacing.sm,
+        crossAxisAlignment: WrapCrossAlignment.center,
+        children: [
+          HikaBadge(label: 'توفير 20$_nbspج.م', tone: HikaBadgeTone.positive),
+          const HikaBadge(label: 'الأكثر طلباً', tone: HikaBadgeTone.brand),
+          const HikaBadge(label: 'جديد', tone: HikaBadgeTone.neutral),
+          const HikaBadge(label: 'نفد اليوم', tone: HikaBadgeTone.inverse),
+          const HikaCountBadge(count: 1),
+          const HikaCountBadge(count: 12),
+        ],
+      ),
+    );
+  }
+}
diff --git a/lib/core/dev/design_gallery/selection_sections.dart b/lib/core/dev/design_gallery/selection_sections.dart
index c04e77a..ab1c69d 100644
--- a/lib/core/dev/design_gallery/selection_sections.dart
+++ b/lib/core/dev/design_gallery/selection_sections.dart
@@ -304,7 +304,8 @@ class _RatingSectionState extends State<RatingSection> {
   }
 }
 
-/// Tabs: menu (scrollable, the design's sections) and page (2 equal tabs).
+/// Tabs: menu (scrollable, the design's sections) and page (2 equal tabs,
+/// the first with a count).
 /// Each uses its own `DefaultTabController`.
 class TabsSection extends StatelessWidget {
   const TabsSection({super.key});
@@ -337,7 +338,10 @@ class TabsSection extends StatelessWidget {
           ),
           const DefaultTabController(
             length: 2,
-            child: HikaTabs.page(labels: ['الحالية', 'السابقة']),
+            child: HikaTabs.page(
+              labels: ['الحالية', 'السابقة'],
+              counts: [1, null],
+            ),
           ),
         ],
       ),
diff --git a/lib/core/widgets/hika_badge.dart b/lib/core/widgets/hika_badge.dart
new file mode 100644
index 0000000..5efb4e3
--- /dev/null
+++ b/lib/core/widgets/hika_badge.dart
@@ -0,0 +1,110 @@
+import 'package:flutter/material.dart';
+
+import '../theme/hika_colors.dart';
+import '../theme/hika_radii.dart';
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import '../utils/formatters.dart';
+
+/// Badge colors (design `M1-Feedback`). On a card, show one badge only, by
+/// priority: positive (saving) → brand (best seller) → neutral (new).
+/// [inverse] is a state («نفد اليوم»), not a promotion.
+enum HikaBadgeTone {
+  positive,
+  brand,
+  neutral,
+  inverse;
+
+  ({Color background, Color foreground}) _colors(HikaColors c) =>
+      switch (this) {
+        positive => (background: c.positiveTint, foreground: c.positiveDeep),
+        brand => (background: c.primaryTint, foreground: c.primaryDeep),
+        neutral => (background: c.surfaceMuted, foreground: c.textPrimary),
+        inverse => (background: c.textPrimary, foreground: c.onPrimary),
+      };
+}
+
+/// A short label on a card: min 24 high, radius `sm`, `micro` text.
+class HikaBadge extends StatelessWidget {
+  const HikaBadge({required this.label, required this.tone, super.key});
+
+  final String label;
+  final HikaBadgeTone tone;
+
+  static const minHeight = 24.0;
+
+  @override
+  Widget build(BuildContext context) {
+    final colors = tone._colors(context.colors);
+    return _Pill(
+      // minHeight, not height: the text grows with the font scale.
+      constraints: const BoxConstraints(minHeight: minHeight),
+      padding: HikaSpacing.sm,
+      decoration: BoxDecoration(
+        color: colors.background,
+        borderRadius: BorderRadius.circular(HikaRadii.sm),
+      ),
+      child: Text(
+        label,
+        style: context.textStyles.micro.copyWith(color: colors.foreground),
+      ),
+    );
+  }
+}
+
+/// A number in a `primary` pill, e.g. the count in a page tab
+/// (design `HO-C-Controls`). At least 20 × 20, so one digit is a circle.
+class HikaCountBadge extends StatelessWidget {
+  const HikaCountBadge({required this.count, super.key});
+
+  final int count;
+
+  static const minSize = 20.0;
+
+  @override
+  Widget build(BuildContext context) {
+    final c = context.colors;
+    return _Pill(
+      constraints: const BoxConstraints(minWidth: minSize, minHeight: minSize),
+      padding: HikaSpacing.inline,
+      decoration: ShapeDecoration(
+        color: c.primary,
+        shape: const StadiumBorder(),
+      ),
+      child: Text(
+        formatNumber(count),
+        style: context.textStyles.micro.copyWith(color: c.onPrimary),
+      ),
+    );
+  }
+}
+
+/// Hugs its text (a `Container` with `alignment` would fill the width it gets)
+/// and centers it inside the minimum size.
+class _Pill extends StatelessWidget {
+  const _Pill({
+    required this.constraints,
+    required this.padding,
+    required this.decoration,
+    required this.child,
+  });
+
+  final BoxConstraints constraints;
+  final double padding;
+  final Decoration decoration;
+  final Widget child;
+
+  @override
+  Widget build(BuildContext context) {
+    return ConstrainedBox(
+      constraints: constraints,
+      child: DecoratedBox(
+        decoration: decoration,
+        child: Padding(
+          padding: EdgeInsets.symmetric(horizontal: padding),
+          child: Align(widthFactor: 1, heightFactor: 1, child: child),
+        ),
+      ),
+    );
+  }
+}
diff --git a/lib/core/widgets/hika_tabs.dart b/lib/core/widgets/hika_tabs.dart
index bd2d629..9a71ad2 100644
--- a/lib/core/widgets/hika_tabs.dart
+++ b/lib/core/widgets/hika_tabs.dart
@@ -2,6 +2,7 @@ import 'package:flutter/material.dart';
 
 import '../theme/hika_spacing.dart';
 import '../theme/theme_context.dart';
+import 'hika_badge.dart';
 
 /// Tabs (design `HO-C-Controls`, `M1-Selections`), a themed Material [TabBar]
 /// (decision 1 in `05-selections.md`).
@@ -11,15 +12,22 @@ import '../theme/theme_context.dart';
 /// under the whole tab, active `textPrimary`.
 /// The caller owns the [controller]; null uses the [DefaultTabController].
 /// 48 high, so it fits `AppBar.bottom`.
+/// Page tabs can show [counts] («الحالية 1»): one per label, null or 0 = none.
 class HikaTabs extends StatelessWidget implements PreferredSizeWidget {
   const HikaTabs.menu({required this.labels, this.controller, super.key})
-    : _menu = true;
+    : _menu = true,
+      counts = null;
 
-  const HikaTabs.page({required this.labels, this.controller, super.key})
-    : _menu = false;
+  const HikaTabs.page({
+    required this.labels,
+    this.controller,
+    this.counts,
+    super.key,
+  }) : _menu = false;
 
   final List<String> labels;
   final TabController? controller;
+  final List<int?>? counts;
   final bool _menu;
 
   static const height = 48.0;
@@ -32,10 +40,18 @@ class HikaTabs extends StatelessWidget implements PreferredSizeWidget {
   Widget build(BuildContext context) {
     final c = context.colors;
     final t = context.textStyles;
+    final counts = this.counts;
+    assert(
+      counts == null || counts.length == labels.length,
+      'counts needs one entry per label',
+    );
 
     return TabBar(
       controller: controller,
-      tabs: [for (final label in labels) Tab(text: label)],
+      tabs: [
+        for (final (i, label) in labels.indexed)
+          _tab(label, counts == null ? null : counts[i]),
+      ],
       isScrollable: _menu,
       tabAlignment: _menu ? TabAlignment.start : TabAlignment.fill,
       padding: _menu
@@ -62,4 +78,18 @@ class HikaTabs extends StatelessWidget implements PreferredSizeWidget {
       overlayColor: const WidgetStatePropertyAll(Colors.transparent),
     );
   }
+
+  static Widget _tab(String label, int? count) {
+    if (count == null || count <= 0) return Tab(text: label);
+    return Tab(
+      child: Row(
+        mainAxisSize: MainAxisSize.min,
+        spacing: HikaSpacing.inline,
+        children: [
+          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
+          HikaCountBadge(count: count),
+        ],
+      ),
+    );
+  }
 }
diff --git a/test/core/dev/design_gallery/design_gallery_page_test.dart b/test/core/dev/design_gallery/design_gallery_page_test.dart
index 8c0fa4a..95a69d0 100644
--- a/test/core/dev/design_gallery/design_gallery_page_test.dart
+++ b/test/core/dev/design_gallery/design_gallery_page_test.dart
@@ -23,6 +23,7 @@ void main() {
       'Segmented and switch',
       'Rating',
       'Tabs',
+      'Badges',
     ];
 
     // Smallest and largest supported widths, at the largest supported font scale.
diff --git a/test/core/widgets/hika_badge_test.dart b/test/core/widgets/hika_badge_test.dart
new file mode 100644
index 0000000..3c761ba
--- /dev/null
+++ b/test/core/widgets/hika_badge_test.dart
@@ -0,0 +1,124 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_badge.dart';
+
+void main() {
+  const colors = HikaColors.light;
+
+  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
+    MaterialApp(
+      theme: HikaTheme.light(),
+      home: Directionality(
+        textDirection: TextDirection.rtl,
+        child: Align(alignment: Alignment.topRight, child: child),
+      ),
+    ),
+  );
+
+  Decoration decorationOf(WidgetTester tester, Type type) => tester
+      .widget<DecoratedBox>(
+        find.descendant(
+          of: find.byType(type),
+          matching: find.byType(DecoratedBox),
+        ),
+      )
+      .decoration;
+
+  Color? textColorOf(WidgetTester tester, String text) =>
+      tester.widget<Text>(find.text(text)).style!.color;
+
+  group('HikaBadge', () {
+    final tones = <(HikaBadgeTone, Color, Color)>[
+      (HikaBadgeTone.positive, colors.positiveTint, colors.positiveDeep),
+      (HikaBadgeTone.brand, colors.primaryTint, colors.primaryDeep),
+      (HikaBadgeTone.neutral, colors.surfaceMuted, colors.textPrimary),
+      (HikaBadgeTone.inverse, colors.textPrimary, colors.onPrimary),
+    ];
+    for (final (tone, background, foreground) in tones) {
+      testWidgets('should use its bg and text colors when ${tone.name}', (
+        tester,
+      ) async {
+        // Arrange + Act
+        await pump(tester, HikaBadge(label: 'جديد', tone: tone));
+
+        // Assert
+        final box = decorationOf(tester, HikaBadge) as BoxDecoration;
+        expect(box.color, background);
+        expect(textColorOf(tester, 'جديد'), foreground);
+      });
+    }
+
+    testWidgets('should be at least 24 high with sm radius', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const HikaBadge(label: 'جديد', tone: HikaBadgeTone.neutral),
+      );
+
+      // Assert
+      expect(tester.getSize(find.byType(HikaBadge)).height, 24);
+      final box = decorationOf(tester, HikaBadge) as BoxDecoration;
+      expect(box.borderRadius, BorderRadius.circular(8));
+    });
+
+    testWidgets('should hug its label when the parent is wider', (
+      tester,
+    ) async {
+      // Arrange + Act: a Column gives the full screen width.
+      await pump(
+        tester,
+        const Column(
+          children: [HikaBadge(label: 'جديد', tone: HikaBadgeTone.neutral)],
+        ),
+      );
+
+      // Assert: label width + 8 on each side.
+      final label = tester.getSize(find.text('جديد')).width;
+      expect(tester.getSize(find.byType(HikaBadge)).width, label + 16);
+    });
+  });
+
+  group('HikaCountBadge', () {
+    testWidgets('should be at least 20 × 20 when count is one digit', (
+      tester,
+    ) async {
+      // Arrange: the test font draws a digit as wide as the font size (12),
+      // so shrink the text below the minimum to see the min size work.
+      const badge = MediaQuery(
+        data: MediaQueryData(textScaler: TextScaler.linear(0.5)),
+        child: HikaCountBadge(count: 1),
+      );
+
+      // Act
+      await pump(tester, badge);
+
+      // Assert
+      expect(tester.getSize(find.byType(HikaCountBadge)), const Size(20, 20));
+    });
+
+    testWidgets('should use a primary pill with onPrimary text', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, const HikaCountBadge(count: 1));
+
+      // Assert
+      final shape = decorationOf(tester, HikaCountBadge) as ShapeDecoration;
+      expect(shape.color, colors.primary);
+      expect(shape.shape, const StadiumBorder());
+      expect(textColorOf(tester, '1'), colors.onPrimary);
+    });
+
+    testWidgets('should show count with English digits and a comma', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, const HikaCountBadge(count: 1200));
+
+      // Assert
+      expect(find.text('1,200'), findsOneWidget);
+    });
+  });
+}
diff --git a/test/core/widgets/hika_tabs_test.dart b/test/core/widgets/hika_tabs_test.dart
index 97eba82..afd941e 100644
--- a/test/core/widgets/hika_tabs_test.dart
+++ b/test/core/widgets/hika_tabs_test.dart
@@ -2,6 +2,7 @@ import 'package:flutter/material.dart';
 import 'package:flutter_test/flutter_test.dart';
 import 'package:hika_app/core/theme/hika_colors.dart';
 import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_badge.dart';
 import 'package:hika_app/core/widgets/hika_tabs.dart';
 
 void main() {
@@ -158,6 +159,65 @@ void main() {
       expect(bar.dividerColor, colors.border);
     });
 
+    testWidgets(
+      'should show count badge after the label when count is above 0',
+      (tester) async {
+        // Arrange + Act
+        await pump(
+          tester,
+          HikaTabs.page(
+            labels: page,
+            counts: const [1, null],
+            controller: controllerFor(2),
+          ),
+        );
+
+        // Assert: RTL, so "after" is on the left of the label.
+        final badge = find.byType(HikaCountBadge);
+        expect(badge, findsOneWidget);
+        expect(
+          find.descendant(of: badge, matching: find.text('1')),
+          findsOneWidget,
+        );
+        expect(
+          tester.getCenter(badge).dx,
+          lessThan(tester.getCenter(find.text(page.first)).dx),
+        );
+      },
+    );
+
+    testWidgets('should show no badge when count is null or 0', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaTabs.page(
+          labels: page,
+          counts: const [0, null],
+          controller: controllerFor(2),
+        ),
+      );
+
+      // Assert
+      expect(find.byType(HikaCountBadge), findsNothing);
+    });
+
+    testWidgets('should assert when counts length differs from labels', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaTabs.page(
+          labels: page,
+          counts: const [1],
+          controller: controllerFor(2),
+        ),
+      );
+
+      // Assert
+      expect(tester.takeException(), isAssertionError);
+    });
+
     testWidgets('should show no splash', (tester) async {
       // Arrange + Act
       await pump(
````
