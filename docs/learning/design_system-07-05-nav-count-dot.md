# design_system-07-05 — Bottom nav cart count + orders dot

## Problem
- The cart tab must show how many items are in the cart, and the orders tab must show a dot while an order is running (design `M1-Navigation`)
- Screen readers must hear both, once, inside the tab label

## Assumptions
- Badge position follows the design CSS (`left: 6` in RTL) = the **end** corner (`PositionedDirectional(end: 6)`). The plan text said "start + 6 (left in RTL)"; left in RTL is the end, so the design wins
- «99+» moves to `end: 0` (design sets `left: 0` on that badge only)
- Above 99 the label reads the real number («السلة 120 قطعة»), not «أكثر من 99»: the cap is a space limit on screen, a screen reader has no such limit, and it keeps one ARB key
- `HikaCountBadge` keeps its padding 6 (the nav design draws 5): plan says do not touch pill size
- Orders label text from the plan: «طلباتي فيه طلب جار»

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| «99+» inside `HikaCountBadge` | cap only in the nav | one rule for every count pill (plan assumption 4) | page tab counts are capped too; the old "1,200 with a comma" test no longer applies and was replaced |
| `ringColor` optional on the badge (`StadiumBorder` side, inside the 20 box) | wrap the badge in a ring container in the nav | the ring sits inside the pill like CSS `box-sizing: border-box`, size stays 20 | one more param on a shared widget |
| ICU plural `=0{السلة فارغة} other{السلة {count} قطعة}` | 2 keys (empty + count) | gen-l10n picks the text, one key, `$count` stays English digits | Arabic plural forms (two / few / many) all use «قطعة», as the design does |
| Spoken label via `Text.semanticsLabel` + `ExcludeSemantics` on the marker | `HikaPressable.semanticLabel` | `semanticLabel` excludes the subtree, so `selected` from 07-04 would be lost | the marker must be hidden by hand, or «3» is read twice |
| Nav builds the marker (`_tab` helper) and `_Tab` only places it | `_Tab` knows about counts and dots | `_Tab` stays a dumb layout widget; tab-specific rules live in one `switch` | `_Tab` gets 2 more params |
| `ExcludeSemantics` **inside** `PositionedDirectional` | outside it | `Positioned` must be a direct child of `Stack` (parent data) | none |

## Thinking steps
1. Read the badge and dot CSS: `top / left` offsets, 2 ring, sizes
2. Map `left` in an RTL page to `end` → `PositionedDirectional`
3. The pill needs a `Stack` that is exactly 56 × 32 → drop `Container.alignment` so the `Stack` gets tight constraints; `Clip.none` so the badge can stick out 4 above
4. Decide where «99+» lives (shared badge) and how to keep it LTR (`textDirection: ltr`, else RTL draws «+99»)
5. Semantics: count and dot are hidden, the label text carries them, `selected` still merges
6. Gallery: count picker (0 / 3 / 120) + active order switch
7. Tests, then 12 mutations (11 + the 99+ position), each caught

## Files
- `lib/core/widgets/hika_bottom_nav.dart` — `cartCount`, `hasActiveOrder`, marker + spoken label per tab, `_Dot`
- `lib/core/widgets/hika_badge.dart` — `HikaCountBadge`: «99+» above `maxCount`, LTR, optional `ringColor`
- `lib/core/l10n/app_ar.arb` — `navCartItems` (plural), `navOrdersActive`
- `lib/core/dev/design_gallery/navigation_sections.dart` — count segmented + active order switch
- `test/core/widgets/hika_bottom_nav_test.dart` — 12 new tests, selected test moved to the menu tab
- `test/core/widgets/hika_badge_test.dart` — 99+, LTR, ring; comma test replaced

## Principles & patterns
- **Records + switch with `when` guard** — one `switch` returns `(marker, spokenLabel)` per tab; overkill for a single special case
- **Null-aware collection element (`?marker`)** — adds the child only when not null, no `if`
- **Directional layout** — `PositionedDirectional` so LTR (if ever) mirrors for free
- **Semantics ownership** — the visible label speaks for its decorations; decorations are hidden

## Tests
- `should show the cart count when cartCount is above 0` / `should hide the count when cartCount is 0` — both sides of the `> 0` rule
- `should show 99+ when count is above 99` — nav passes the count through to the capped badge
- `should put the count 4 above the pill and 6 from its end` — catches start / end mix-ups (RTL)
- `should put 99+ on the pill end when count is above 99` — the design's special offset
- `should ring the count with surface` — the 2 ring color
- `should show / hide the orders dot …` — both sides of `hasActiveOrder`
- `should ring the dot with primaryTint when orders is active` / `… surface when not active` — ring follows the pill bg
- `should read the cart count …` / `… an empty cart …` / `… the active order …` — exact spoken labels; also proves the badge text is not read twice
- Badge: `99 or less`, `99+`, `left to right`, `2 ring` — shared widget rules
- Not tested: dot pixel position (same `PositionedDirectional` pattern as the count, which is tested)

## Quiz
1. Why does `left: 6px` in the RTL design become `end: 6` and not `start: 6`?
2. What breaks if `ExcludeSemantics` wraps `PositionedDirectional` instead of the other way round?
3. Why was the label not passed as `HikaPressable.semanticLabel`?
4. Why does «99+» need `TextDirection.ltr` inside an Arabic app?
5. The badge has `minWidth: 20` and a 2 ring: is the red part 20 or 16 wide, and why?

## Diff
````diff
diff --git a/lib/core/dev/design_gallery/navigation_sections.dart b/lib/core/dev/design_gallery/navigation_sections.dart
index 3d440a7..87e47c3 100644
--- a/lib/core/dev/design_gallery/navigation_sections.dart
+++ b/lib/core/dev/design_gallery/navigation_sections.dart
@@ -5,10 +5,12 @@ import '../../widgets/hika_app_bar.dart';
 import '../../widgets/hika_bottom_nav.dart';
 import '../../widgets/hika_icon.dart';
 import '../../widgets/hika_icon_button.dart';
+import '../../widgets/hika_segmented.dart';
+import '../../widgets/hika_switch.dart';
 import 'gallery_section.dart';
 
-/// App bar with and without actions, bottom nav with a tab picker and with
-/// no active tab.
+/// App bar with and without actions, bottom nav with tab, count and dot
+/// pickers, and with no active tab.
 class NavigationSection extends StatelessWidget {
   const NavigationSection({super.key});
 
@@ -77,7 +79,8 @@ class _CanPop extends StatelessWidget {
   }
 }
 
-/// A bottom nav whose tabs switch on tap.
+/// A bottom nav whose tabs switch on tap, with a cart count picker and an
+/// active order switch.
 class _NavPicker extends StatefulWidget {
   const _NavPicker();
 
@@ -87,14 +90,38 @@ class _NavPicker extends StatefulWidget {
 
 class _NavPickerState extends State<_NavPicker> {
   HikaNavTab _tab = HikaNavTab.home;
+  int _cartCount = 3;
+  bool _hasActiveOrder = true;
 
   @override
   Widget build(BuildContext context) {
-    return _NoSafeArea(
-      child: HikaBottomNav(
-        currentTab: _tab,
-        onTap: (tab) => setState(() => _tab = tab),
-      ),
+    return Column(
+      crossAxisAlignment: CrossAxisAlignment.stretch,
+      spacing: HikaSpacing.sm,
+      children: [
+        _NoSafeArea(
+          child: HikaBottomNav(
+            currentTab: _tab,
+            onTap: (tab) => setState(() => _tab = tab),
+            cartCount: _cartCount,
+            hasActiveOrder: _hasActiveOrder,
+          ),
+        ),
+        HikaSegmented<int>(
+          segments: const [
+            HikaSegment(value: 0, label: 'فارغة'),
+            HikaSegment(value: 3, label: '3'),
+            HikaSegment(value: 120, label: '120'),
+          ],
+          selected: _cartCount,
+          onChanged: (value) => setState(() => _cartCount = value),
+        ),
+        HikaSwitchRow(
+          title: 'طلب جار',
+          value: _hasActiveOrder,
+          onChanged: (value) => setState(() => _hasActiveOrder = value),
+        ),
+      ],
     );
   }
 }
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index 6cb28a1..f81dda1 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -158,6 +158,20 @@
   "@navAccount": {
     "description": "Bottom nav tab label: my account."
   },
+  "navCartItems": "{count, plural, =0{السلة فارغة} other{السلة {count} قطعة}}",
+  "@navCartItems": {
+    "description": "Screen reader label of the cart tab in the bottom nav, with the number of items (quantities, not lines).",
+    "placeholders": {
+      "count": {
+        "type": "int",
+        "example": "3"
+      }
+    }
+  },
+  "navOrdersActive": "طلباتي فيه طلب جار",
+  "@navOrdersActive": {
+    "description": "Screen reader label of the orders tab in the bottom nav while an order is not yet delivered or cancelled."
+  },
   "sheetClose": "إغلاق",
   "@sheetClose": {
     "description": "Screen reader label of the close button in a bottom sheet header."
diff --git a/lib/core/widgets/hika_badge.dart b/lib/core/widgets/hika_badge.dart
index 5efb4e3..16f41c3 100644
--- a/lib/core/widgets/hika_badge.dart
+++ b/lib/core/widgets/hika_badge.dart
@@ -54,25 +54,37 @@ class HikaBadge extends StatelessWidget {
 
 /// A number in a `primary` pill, e.g. the count in a page tab
 /// (design `HO-C-Controls`). At least 20 × 20, so one digit is a circle.
+/// Above [maxCount] it shows «99+», left to right.
+/// [ringColor] draws a 2 ring inside the pill, so it stands out on an icon
+/// (bottom nav cart, `M1-Navigation`).
 class HikaCountBadge extends StatelessWidget {
-  const HikaCountBadge({required this.count, super.key});
+  const HikaCountBadge({required this.count, this.ringColor, super.key});
 
   final int count;
+  final Color? ringColor;
 
   static const minSize = 20.0;
+  static const maxCount = 99;
+  static const _ringWidth = 2.0;
 
   @override
   Widget build(BuildContext context) {
     final c = context.colors;
+    final ringColor = this.ringColor;
     return _Pill(
       constraints: const BoxConstraints(minWidth: minSize, minHeight: minSize),
       padding: HikaSpacing.inline,
       decoration: ShapeDecoration(
         color: c.primary,
-        shape: const StadiumBorder(),
+        shape: ringColor == null
+            ? const StadiumBorder()
+            : StadiumBorder(
+                side: BorderSide(color: ringColor, width: _ringWidth),
+              ),
       ),
       child: Text(
-        formatNumber(count),
+        count > maxCount ? '$maxCount+' : formatNumber(count),
+        textDirection: TextDirection.ltr,
         style: context.textStyles.micro.copyWith(color: c.onPrimary),
       ),
     );
diff --git a/lib/core/widgets/hika_bottom_nav.dart b/lib/core/widgets/hika_bottom_nav.dart
index 0d7ac17..25056a2 100644
--- a/lib/core/widgets/hika_bottom_nav.dart
+++ b/lib/core/widgets/hika_bottom_nav.dart
@@ -1,9 +1,11 @@
 import 'package:flutter/material.dart';
 
 import '../l10n/generated/app_localizations.dart';
+import '../theme/hika_colors.dart';
 import '../theme/hika_radii.dart';
 import '../theme/hika_spacing.dart';
 import '../theme/theme_context.dart';
+import 'hika_badge.dart';
 import 'hika_icon.dart';
 import 'hika_pressable.dart';
 
@@ -34,19 +36,27 @@ enum HikaNavTab {
 /// The [currentTab] gets a `primaryTint` pill, the fill icon and a
 /// `primary` label. A null [currentTab] shows no active tab (confirm screen,
 /// `HO-00-Decisions`).
+/// [cartCount] (items, not lines) shows on the cart tab above 0.
+/// [hasActiveOrder] puts a dot on the orders tab. Both are read in the tab
+/// label.
 class HikaBottomNav extends StatelessWidget {
   const HikaBottomNav({
     required this.currentTab,
     required this.onTap,
+    this.cartCount = 0,
+    this.hasActiveOrder = false,
     super.key,
   });
 
   final HikaNavTab? currentTab;
   final ValueChanged<HikaNavTab> onTap;
+  final int cartCount;
+  final bool hasActiveOrder;
 
   @override
   Widget build(BuildContext context) {
     final c = context.colors;
+    final l10n = AppLocalizations.of(context);
     return DecoratedBox(
       decoration: BoxDecoration(
         color: c.surface,
@@ -60,11 +70,7 @@ class HikaBottomNav extends StatelessWidget {
             children: [
               for (final tab in HikaNavTab.values)
                 Expanded(
-                  child: _Tab(
-                    tab: tab,
-                    active: tab == currentTab,
-                    onTap: () => onTap(tab),
-                  ),
+                  child: _tab(tab, active: tab == currentTab, l10n: l10n, c: c),
                 ),
             ],
           ),
@@ -72,13 +78,67 @@ class HikaBottomNav extends StatelessWidget {
       ),
     );
   }
+
+  Widget _tab(
+    HikaNavTab tab, {
+    required bool active,
+    required AppLocalizations l10n,
+    required HikaColors c,
+  }) {
+    final (marker, spokenLabel) = switch (tab) {
+      HikaNavTab.cart => (
+        cartCount > 0
+            ? PositionedDirectional(
+                top: -4,
+                // «99+» is wider, so it moves 6 to the edge (design).
+                end: cartCount > HikaCountBadge.maxCount ? 0 : 6,
+                child: ExcludeSemantics(
+                  child: HikaCountBadge(count: cartCount, ringColor: c.surface),
+                ),
+              )
+            : null,
+        l10n.navCartItems(cartCount),
+      ),
+      HikaNavTab.orders when hasActiveOrder => (
+        PositionedDirectional(
+          top: 2,
+          end: 14,
+          child: ExcludeSemantics(
+            child: _Dot(ringColor: active ? c.primaryTint : c.surface),
+          ),
+        ),
+        l10n.navOrdersActive,
+      ),
+      _ => (null, null),
+    };
+    return _Tab(
+      tab: tab,
+      active: active,
+      marker: marker,
+      spokenLabel: spokenLabel,
+      onTap: () => onTap(tab),
+    );
+  }
 }
 
 class _Tab extends StatelessWidget {
-  const _Tab({required this.tab, required this.active, required this.onTap});
+  const _Tab({
+    required this.tab,
+    required this.active,
+    required this.marker,
+    required this.spokenLabel,
+    required this.onTap,
+  });
 
   final HikaNavTab tab;
   final bool active;
+
+  /// The count or the dot, positioned on the pill, hidden from screen readers
+  /// (the [spokenLabel] says it).
+  final Widget? marker;
+
+  /// Replaces the label for screen readers, null = the label.
+  final String? spokenLabel;
   final VoidCallback onTap;
 
   static const _pillSize = Size(56, 32);
@@ -90,6 +150,7 @@ class _Tab extends StatelessWidget {
     final color = active ? c.primary : c.textSecondary;
     return HikaPressable(
       onTap: onTap,
+      // `selected` and the label stay inside, so MergeSemantics joins them.
       builder: (context, _) => Semantics(
         selected: active,
         child: Column(
@@ -99,15 +160,22 @@ class _Tab extends StatelessWidget {
             Container(
               width: _pillSize.width,
               height: _pillSize.height,
-              alignment: Alignment.center,
               decoration: BoxDecoration(
                 color: active ? c.primaryTint : null,
                 borderRadius: BorderRadius.circular(HikaRadii.full),
               ),
-              child: HikaIcon(tab.icon, filled: active, color: color),
+              child: Stack(
+                alignment: Alignment.center,
+                clipBehavior: Clip.none,
+                children: [
+                  HikaIcon(tab.icon, filled: active, color: color),
+                  ?marker,
+                ],
+              ),
             ),
             Text(
               tab.label(AppLocalizations.of(context)),
+              semanticsLabel: spokenLabel,
               maxLines: 1,
               overflow: TextOverflow.ellipsis,
               textAlign: TextAlign.center,
@@ -121,3 +189,25 @@ class _Tab extends StatelessWidget {
     );
   }
 }
+
+/// The 10 orders dot, `primary` with a 2 ring.
+class _Dot extends StatelessWidget {
+  const _Dot({required this.ringColor});
+
+  final Color ringColor;
+
+  static const size = 10.0;
+
+  @override
+  Widget build(BuildContext context) {
+    return Container(
+      width: size,
+      height: size,
+      decoration: BoxDecoration(
+        color: context.colors.primary,
+        shape: BoxShape.circle,
+        border: Border.all(color: ringColor, width: 2),
+      ),
+    );
+  }
+}
diff --git a/test/core/widgets/hika_badge_test.dart b/test/core/widgets/hika_badge_test.dart
index 3c761ba..0a332b6 100644
--- a/test/core/widgets/hika_badge_test.dart
+++ b/test/core/widgets/hika_badge_test.dart
@@ -111,14 +111,45 @@ void main() {
       expect(textColorOf(tester, '1'), colors.onPrimary);
     });
 
-    testWidgets('should show count with English digits and a comma', (
+    testWidgets('should show the count with English digits when 99 or less', (
       tester,
     ) async {
       // Arrange + Act
-      await pump(tester, const HikaCountBadge(count: 1200));
+      await pump(tester, const HikaCountBadge(count: 99));
 
       // Assert
-      expect(find.text('1,200'), findsOneWidget);
+      expect(find.text('99'), findsOneWidget);
+    });
+
+    testWidgets('should show 99+ when count is above 99', (tester) async {
+      // Arrange + Act
+      await pump(tester, const HikaCountBadge(count: 100));
+
+      // Assert
+      expect(find.text('99+'), findsOneWidget);
+    });
+
+    testWidgets('should lay out the count left to right', (tester) async {
+      // Arrange + Act: RTL around it would draw «+99».
+      await pump(tester, const HikaCountBadge(count: 100));
+
+      // Assert
+      expect(
+        tester.widget<Text>(find.text('99+')).textDirection,
+        TextDirection.ltr,
+      );
+    });
+
+    testWidgets('should draw a 2 ring when ringColor is given', (tester) async {
+      // Arrange + Act
+      await pump(tester, HikaCountBadge(count: 1, ringColor: colors.surface));
+
+      // Assert
+      final shape = decorationOf(tester, HikaCountBadge) as ShapeDecoration;
+      expect(
+        shape.shape,
+        StadiumBorder(side: BorderSide(color: colors.surface, width: 2)),
+      );
     });
   });
 }
diff --git a/test/core/widgets/hika_bottom_nav_test.dart b/test/core/widgets/hika_bottom_nav_test.dart
index 84d97b0..467131f 100644
--- a/test/core/widgets/hika_bottom_nav_test.dart
+++ b/test/core/widgets/hika_bottom_nav_test.dart
@@ -4,6 +4,7 @@ import 'package:hika_app/core/l10n/generated/app_localizations.dart';
 import 'package:hika_app/core/theme/hika_colors.dart';
 import 'package:hika_app/core/theme/hika_text_styles.dart';
 import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_badge.dart';
 import 'package:hika_app/core/widgets/hika_bottom_nav.dart';
 import 'package:hika_app/core/widgets/hika_icon.dart';
 
@@ -40,18 +41,28 @@ void main() {
     find.byWidgetPredicate((w) => w is HikaIcon && w.icon == tab.icon),
   );
 
+  Finder pillOf(HikaNavTab tab) => find.ancestor(
+    of: find.byWidgetPredicate((w) => w is HikaIcon && w.icon == tab.icon),
+    matching: find.byType(Container),
+  );
+
   Color? pillColor(WidgetTester tester, HikaNavTab tab) =>
-      (tester
-                  .widget<Container>(
-                    find.ancestor(
-                      of: find.byWidgetPredicate(
-                        (w) => w is HikaIcon && w.icon == tab.icon,
-                      ),
-                      matching: find.byType(Container),
-                    ),
-                  )
-                  .decoration!
-              as BoxDecoration)
+      (tester.widget<Container>(pillOf(tab)).decoration! as BoxDecoration)
+          .color;
+
+  Finder badge() => find.byType(HikaCountBadge);
+
+  Finder dot() => find.byWidgetPredicate(
+    (w) =>
+        w is Container &&
+        w.decoration is BoxDecoration &&
+        (w.decoration! as BoxDecoration).shape == BoxShape.circle,
+  );
+
+  Color dotRing(WidgetTester tester) =>
+      ((tester.widget<Container>(dot()).decoration! as BoxDecoration).border!
+              as Border)
+          .top
           .color;
 
   TextStyle? labelStyle(WidgetTester tester, String label) =>
@@ -163,14 +174,14 @@ void main() {
       // Act
       await pump(
         tester,
-        const HikaBottomNav(currentTab: HikaNavTab.cart, onTap: noTab),
+        const HikaBottomNav(currentTab: HikaNavTab.menu, onTap: noTab),
       );
 
       // Assert
       expect(
-        tester.getSemantics(find.text('السلة')),
+        tester.getSemantics(find.text('القائمة')),
         isSemantics(
-          label: 'السلة',
+          label: 'القائمة',
           isButton: true,
           hasSelectedState: true,
           isSelected: true,
@@ -183,5 +194,239 @@ void main() {
       );
       semantics.dispose();
     });
+
+    testWidgets('should show the cart count when cartCount is above 0', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const HikaBottomNav(
+          currentTab: HikaNavTab.home,
+          onTap: noTab,
+          cartCount: 3,
+        ),
+      );
+
+      // Assert
+      expect(tester.widget<HikaCountBadge>(badge()).count, 3);
+    });
+
+    testWidgets('should hide the count when cartCount is 0', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const HikaBottomNav(currentTab: HikaNavTab.home, onTap: noTab),
+      );
+
+      // Assert
+      expect(badge(), findsNothing);
+    });
+
+    testWidgets('should show 99+ when count is above 99', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const HikaBottomNav(
+          currentTab: HikaNavTab.home,
+          onTap: noTab,
+          cartCount: 120,
+        ),
+      );
+
+      // Assert
+      expect(find.text('99+'), findsOneWidget);
+    });
+
+    testWidgets('should put the count 4 above the pill and 6 from its end', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const HikaBottomNav(
+          currentTab: HikaNavTab.home,
+          onTap: noTab,
+          cartCount: 3,
+        ),
+      );
+
+      // Assert: RTL, so the end is the left edge.
+      final pill = tester.getRect(pillOf(HikaNavTab.cart));
+      final count = tester.getRect(badge());
+      expect((count.top, count.left), (pill.top - 4, pill.left + 6));
+    });
+
+    testWidgets('should put 99+ on the pill end when count is above 99', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const HikaBottomNav(
+          currentTab: HikaNavTab.home,
+          onTap: noTab,
+          cartCount: 120,
+        ),
+      );
+
+      // Assert: the wider pill moves 6 to the left edge (RTL end).
+      final pill = tester.getRect(pillOf(HikaNavTab.cart));
+      expect(tester.getRect(badge()).left, pill.left);
+    });
+
+    testWidgets('should ring the count with surface', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const HikaBottomNav(
+          currentTab: HikaNavTab.cart,
+          onTap: noTab,
+          cartCount: 3,
+        ),
+      );
+
+      // Assert
+      expect(tester.widget<HikaCountBadge>(badge()).ringColor, colors.surface);
+    });
+
+    testWidgets('should show the orders dot when hasActiveOrder is true', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const HikaBottomNav(
+          currentTab: HikaNavTab.home,
+          onTap: noTab,
+          hasActiveOrder: true,
+        ),
+      );
+
+      // Assert
+      expect(
+        find.descendant(of: pillOf(HikaNavTab.orders), matching: dot()),
+        findsOneWidget,
+      );
+    });
+
+    testWidgets('should hide the orders dot when hasActiveOrder is false', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const HikaBottomNav(currentTab: HikaNavTab.home, onTap: noTab),
+      );
+
+      // Assert
+      expect(dot(), findsNothing);
+    });
+
+    testWidgets('should ring the dot with primaryTint when orders is active', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const HikaBottomNav(
+          currentTab: HikaNavTab.orders,
+          onTap: noTab,
+          hasActiveOrder: true,
+        ),
+      );
+
+      // Assert
+      expect(dotRing(tester), colors.primaryTint);
+    });
+
+    testWidgets('should ring the dot with surface when orders is not active', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const HikaBottomNav(
+          currentTab: HikaNavTab.home,
+          onTap: noTab,
+          hasActiveOrder: true,
+        ),
+      );
+
+      // Assert
+      expect(dotRing(tester), colors.surface);
+    });
+
+    testWidgets('should read the cart count in the cart tab label', (
+      tester,
+    ) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pump(
+        tester,
+        const HikaBottomNav(
+          currentTab: HikaNavTab.home,
+          onTap: noTab,
+          cartCount: 3,
+        ),
+      );
+
+      // Assert: the count is read once, in the label.
+      expect(
+        tester.getSemantics(find.text('السلة')),
+        isSemantics(label: 'السلة 3 قطعة', isButton: true),
+      );
+      semantics.dispose();
+    });
+
+    testWidgets('should read an empty cart in the cart tab label when 0', (
+      tester,
+    ) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pump(
+        tester,
+        const HikaBottomNav(currentTab: HikaNavTab.home, onTap: noTab),
+      );
+
+      // Assert
+      expect(
+        tester.getSemantics(find.text('السلة')),
+        isSemantics(label: 'السلة فارغة', isButton: true),
+      );
+      semantics.dispose();
+    });
+
+    testWidgets('should read the active order in the orders tab label', (
+      tester,
+    ) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pump(
+        tester,
+        const HikaBottomNav(
+          currentTab: HikaNavTab.orders,
+          onTap: noTab,
+          hasActiveOrder: true,
+        ),
+      );
+
+      // Assert
+      expect(
+        tester.getSemantics(find.text('طلباتي')),
+        isSemantics(
+          label: 'طلباتي فيه طلب جار',
+          isButton: true,
+          isSelected: true,
+        ),
+      );
+      semantics.dispose();
+    });
   });
 }
````
