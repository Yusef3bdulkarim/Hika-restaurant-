# design_system-05-11 — HikaTabs

## Problem
- The menu needs scrollable section tabs, and pages like «طلباتي» need 2 equal tabs, both in our look, with a controller E4 can sync with the menu scroll.

## Assumptions
- `controller` is optional: null uses `DefaultTabController` (Flutter's normal rule); E4 passes its own.
- No background painted: the menu's `background` strip and sticky behavior belong to the E4 header.
- Label padding 12 on both kinds (menu from `HO-C`; page has no value in the design).
- Indicator slide animation and tab switch speed stay Material defaults (controller's job).
- Tab count badge («الحالية 1») comes in 06 with `HikaBadge`.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Material `TabBar` | Custom row + indicator | Decision 1 (a): scroll-to-active, swipe with `TabBarView`, «tab 1 of 10» semantics, `TabController` for E4 | Height comes from Material internals (46 + indicatorWeight 2 = 48) |
| `.menu` / `.page` named ctors | `isScrollable` param | Two looks from the design, each one a clear choice | A 3rd kind = a new ctor |
| `implements PreferredSizeWidget` (48) | Plain widget | Fits `AppBar.bottom` / sliver headers directly | Must keep `height` in sync with Material (tested) |
| `UnderlineTabIndicator` with top radius 3 | Custom `Decoration` | Built-in, supports `borderRadius` | — |
| `NoSplash` + transparent overlay | Default ink | Design shows no splash on tabs | No press feedback (the indicator move is the feedback) |
| Style tests read `TabBar` params for indicator / splash | Golden tests | Exact, fast | Proves config, not pixels |

## Thinking steps
1. Compare `HO-C` (menu, under-label indicator, `primaryDeep`) and `M1` (page, whole-tab indicator, `textPrimary`).
2. Read the SDK `TabBar` (3.47): `tabAlignment`, `dividerHeight`, `indicatorSize`, how `preferredSize` adds `indicatorWeight`.
3. Map each design value to one `TabBar` param.
4. Gallery `Tabs` with `DefaultTabController`; tests own a `TabController` (`TestVSync`, disposed by `addTearDown`).
5. 11 mutations, all caught.

## Files
- `lib/core/widgets/hika_tabs.dart` — `HikaTabs.menu` / `.page`.
- `lib/core/dev/design_gallery/selection_sections.dart` — `TabsSection` (10 menu sections, 2 page tabs).
- `lib/core/dev/design_gallery/design_gallery_page.dart` + its test — section added.
- `test/core/widgets/hika_tabs_test.dart` — 8 widget tests.

## Principles & patterns
- **Wrap, don't fork** — same as the switch: theme Material when behavior is the hard part.
- **`PreferredSizeWidget`** — the contract `AppBar.bottom` needs — overkill for a widget only used in a `Column`.
- **Caller owns the controller** — the widget never creates / disposes it (rule A7).
- **`addTearDown`** — test cleanup next to creation, runs even if the test fails.

## Tests
- `should be 48 high` (real size + `preferredSize`).
- `should scroll when menu` — drag moves the last tab.
- `should give equal width when page` — 160 + 160 with very different labels.
- `should use primaryDeep label when menu tab is active` / `textPrimary label when page tab is active` (+ inactive `textSecondary`, 600 / 500).
- `should change controller index when a tab is tapped`.
- `should use a 3 primary indicator with rounded top` (+ divider `border`) / `should show no splash`.
- Not tested: «tab n of m» semantics (Material's own, covered by Flutter tests).

## Quiz
1. Where does the 48 height come from, and what would break it?
2. Why is `controller` nullable, and who disposes it?
3. What does `TabBarIndicatorSize.label` vs `.tab` change on screen?
4. Why `implements PreferredSizeWidget`?
5. Why measure the `InkWell` and not the `Tab` for equal width?

## Diff
````diff
diff --git a/lib/core/dev/design_gallery/design_gallery_page.dart b/lib/core/dev/design_gallery/design_gallery_page.dart
index cb5b12a..4cd0906 100644
--- a/lib/core/dev/design_gallery/design_gallery_page.dart
+++ b/lib/core/dev/design_gallery/design_gallery_page.dart
@@ -35,6 +35,7 @@ class DesignGalleryPage extends StatelessWidget {
           QuantitySection(),
           SegmentedSection(),
           RatingSection(),
+          TabsSection(),
         ],
       ),
     );
diff --git a/lib/core/dev/design_gallery/selection_sections.dart b/lib/core/dev/design_gallery/selection_sections.dart
index 6ebe76b..c04e77a 100644
--- a/lib/core/dev/design_gallery/selection_sections.dart
+++ b/lib/core/dev/design_gallery/selection_sections.dart
@@ -7,6 +7,7 @@ import '../../widgets/hika_icon.dart';
 import '../../widgets/hika_radio_card.dart';
 import '../../widgets/hika_segmented.dart';
 import '../../widgets/hika_switch.dart';
+import '../../widgets/hika_tabs.dart';
 import '../../widgets/hika_toggle_chip.dart';
 import '../../widgets/qty_stepper.dart';
 import '../../widgets/star_rating.dart';
@@ -302,3 +303,44 @@ class _RatingSectionState extends State<RatingSection> {
     );
   }
 }
+
+/// Tabs: menu (scrollable, the design's sections) and page (2 equal tabs).
+/// Each uses its own `DefaultTabController`.
+class TabsSection extends StatelessWidget {
+  const TabsSection({super.key});
+
+  static const _menu = [
+    'الوجبات',
+    'بيتزا',
+    'فطير',
+    'فطير حلو',
+    'صاروخ',
+    'كريب',
+    'باستا',
+    'حواوشي',
+    'مشروبات',
+    'إضافات',
+  ];
+
+  @override
+  Widget build(BuildContext context) {
+    return GallerySection(
+      title: 'Tabs',
+      child: Column(
+        crossAxisAlignment: CrossAxisAlignment.stretch,
+        spacing: HikaSpacing.md,
+        children: [
+          DefaultTabController(
+            length: _menu.length,
+            initialIndex: 1,
+            child: const HikaTabs.menu(labels: _menu),
+          ),
+          const DefaultTabController(
+            length: 2,
+            child: HikaTabs.page(labels: ['الحالية', 'السابقة']),
+          ),
+        ],
+      ),
+    );
+  }
+}
diff --git a/lib/core/widgets/hika_tabs.dart b/lib/core/widgets/hika_tabs.dart
new file mode 100644
index 0000000..bd2d629
--- /dev/null
+++ b/lib/core/widgets/hika_tabs.dart
@@ -0,0 +1,65 @@
+import 'package:flutter/material.dart';
+
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+
+/// Tabs (design `HO-C-Controls`, `M1-Selections`), a themed Material [TabBar]
+/// (decision 1 in `05-selections.md`).
+///
+/// [HikaTabs.menu]: scrollable menu sections, indicator under the label,
+/// active `primaryDeep`. [HikaTabs.page]: equal-width page tabs, indicator
+/// under the whole tab, active `textPrimary`.
+/// The caller owns the [controller]; null uses the [DefaultTabController].
+/// 48 high, so it fits `AppBar.bottom`.
+class HikaTabs extends StatelessWidget implements PreferredSizeWidget {
+  const HikaTabs.menu({required this.labels, this.controller, super.key})
+    : _menu = true;
+
+  const HikaTabs.page({required this.labels, this.controller, super.key})
+    : _menu = false;
+
+  final List<String> labels;
+  final TabController? controller;
+  final bool _menu;
+
+  static const height = 48.0;
+  static const _indicatorHeight = 3.0;
+
+  @override
+  Size get preferredSize => const Size.fromHeight(height);
+
+  @override
+  Widget build(BuildContext context) {
+    final c = context.colors;
+    final t = context.textStyles;
+
+    return TabBar(
+      controller: controller,
+      tabs: [for (final label in labels) Tab(text: label)],
+      isScrollable: _menu,
+      tabAlignment: _menu ? TabAlignment.start : TabAlignment.fill,
+      padding: _menu
+          ? const EdgeInsets.symmetric(horizontal: HikaSpacing.xs)
+          : EdgeInsets.zero,
+      labelPadding: const EdgeInsets.symmetric(horizontal: HikaSpacing.md),
+      indicatorSize: _menu
+          ? TabBarIndicatorSize.label
+          : TabBarIndicatorSize.tab,
+      indicator: UnderlineTabIndicator(
+        borderSide: BorderSide(width: _indicatorHeight, color: c.primary),
+        borderRadius: const BorderRadius.vertical(
+          top: Radius.circular(_indicatorHeight),
+        ),
+      ),
+      dividerColor: c.border,
+      dividerHeight: 1,
+      labelColor: _menu ? c.primaryDeep : c.textPrimary,
+      labelStyle: t.bodySemibold,
+      unselectedLabelColor: c.textSecondary,
+      unselectedLabelStyle: t.bodyStrong,
+      // The design has no splash or press overlay on tabs.
+      splashFactory: NoSplash.splashFactory,
+      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
+    );
+  }
+}
diff --git a/test/core/dev/design_gallery/design_gallery_page_test.dart b/test/core/dev/design_gallery/design_gallery_page_test.dart
index 9c198f4..8c0fa4a 100644
--- a/test/core/dev/design_gallery/design_gallery_page_test.dart
+++ b/test/core/dev/design_gallery/design_gallery_page_test.dart
@@ -22,6 +22,7 @@ void main() {
       'Quantity',
       'Segmented and switch',
       'Rating',
+      'Tabs',
     ];
 
     // Smallest and largest supported widths, at the largest supported font scale.
diff --git a/test/core/widgets/hika_tabs_test.dart b/test/core/widgets/hika_tabs_test.dart
new file mode 100644
index 0000000..97eba82
--- /dev/null
+++ b/test/core/widgets/hika_tabs_test.dart
@@ -0,0 +1,177 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_tabs.dart';
+
+void main() {
+  const colors = HikaColors.light;
+  const menu = [
+    'الوجبات',
+    'بيتزا',
+    'فطير',
+    'فطير حلو',
+    'صاروخ',
+    'كريب',
+    'باستا',
+    'حواوشي',
+    'مشروبات',
+    'إضافات',
+  ];
+  const page = ['الحالية', 'الطلبات السابقة كلها'];
+
+  TabController controllerFor(int length) {
+    final controller = TabController(length: length, vsync: const TestVSync());
+    addTearDown(controller.dispose);
+    return controller;
+  }
+
+  // TabBar needs a Material ancestor (screens have a Scaffold).
+  Future<void> pump(WidgetTester tester, HikaTabs tabs) => tester.pumpWidget(
+    MaterialApp(
+      theme: HikaTheme.light(),
+      home: Scaffold(
+        body: Directionality(
+          textDirection: TextDirection.rtl,
+          child: Center(child: SizedBox(width: 320, child: tabs)),
+        ),
+      ),
+    ),
+  );
+
+  TextStyle styleOf(WidgetTester tester, String label) =>
+      DefaultTextStyle.of(tester.element(find.text(label))).style;
+
+  group('HikaTabs', () {
+    testWidgets('should be 48 high', (tester) async {
+      // Arrange
+      final tabs = HikaTabs.page(labels: page, controller: controllerFor(2));
+
+      // Act
+      await pump(tester, tabs);
+
+      // Assert
+      expect(tester.getSize(find.byType(HikaTabs)).height, 48);
+      expect(tabs.preferredSize.height, 48);
+    });
+
+    testWidgets('should scroll when menu', (tester) async {
+      // Arrange
+      await pump(
+        tester,
+        HikaTabs.menu(labels: menu, controller: controllerFor(menu.length)),
+      );
+      final before = tester.getCenter(find.text(menu.last)).dx;
+
+      // Act: RTL, so the hidden tabs are on the left; drag right.
+      await tester.drag(find.byType(HikaTabs), const Offset(300, 0));
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(tester.getCenter(find.text(menu.last)).dx, greaterThan(before));
+    });
+
+    testWidgets('should give equal width when page', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaTabs.page(labels: page, controller: controllerFor(2)),
+      );
+
+      // Assert: very different label lengths, same tab width.
+      // The tap area (InkWell) is the whole tab; Tab itself hugs its label.
+      double width(String label) => tester
+          .getSize(
+            find
+                .ancestor(of: find.text(label), matching: find.byType(InkWell))
+                .first,
+          )
+          .width;
+      expect(width(page.first), 160);
+      expect(width(page.last), 160);
+    });
+
+    testWidgets('should use primaryDeep label when menu tab is active', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaTabs.menu(labels: menu, controller: controllerFor(menu.length)),
+      );
+
+      // Assert
+      final active = styleOf(tester, menu.first);
+      expect(active.color, colors.primaryDeep);
+      expect(active.fontWeight, FontWeight.w600);
+      final inactive = styleOf(tester, menu[1]);
+      expect(inactive.color, colors.textSecondary);
+      expect(inactive.fontWeight, FontWeight.w500);
+    });
+
+    testWidgets('should use textPrimary label when page tab is active', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaTabs.page(labels: page, controller: controllerFor(2)),
+      );
+
+      // Assert
+      expect(styleOf(tester, page.first).color, colors.textPrimary);
+      expect(styleOf(tester, page.last).color, colors.textSecondary);
+    });
+
+    testWidgets('should change controller index when a tab is tapped', (
+      tester,
+    ) async {
+      // Arrange
+      final controller = controllerFor(2);
+      await pump(tester, HikaTabs.page(labels: page, controller: controller));
+
+      // Act
+      await tester.tap(find.text(page.last));
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(controller.index, 1);
+    });
+
+    testWidgets('should use a 3 primary indicator with rounded top', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaTabs.page(labels: page, controller: controllerFor(2)),
+      );
+
+      // Assert
+      final bar = tester.widget<TabBar>(find.byType(TabBar));
+      final indicator = bar.indicator! as UnderlineTabIndicator;
+      expect(indicator.borderSide, BorderSide(width: 3, color: colors.primary));
+      expect(
+        indicator.borderRadius,
+        const BorderRadius.vertical(top: Radius.circular(3)),
+      );
+      expect(bar.dividerColor, colors.border);
+    });
+
+    testWidgets('should show no splash', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaTabs.menu(labels: menu, controller: controllerFor(menu.length)),
+      );
+
+      // Assert
+      final bar = tester.widget<TabBar>(find.byType(TabBar));
+      expect(bar.splashFactory, NoSplash.splashFactory);
+      expect(
+        bar.overlayColor!.resolve({WidgetState.pressed}),
+        Colors.transparent,
+      );
+    });
+  });
+}
````
