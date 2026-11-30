# design_system-07-04 — `HikaBottomNav` tabs

## Problem
- The app needs its 5-tab bottom nav (design `M1-Navigation`): equal tabs, an active pill with a fill icon, and a "no active tab" mode for the confirm screen (`HO-00-Decisions`)
- Count and dot come in 07-05; shell wiring in E2

## Assumptions
- Tapping the active tab still calls `onTap` (re-tap behavior is decided in E2)
- The icon takes the label color (design uses `currentColor`): `primary` active, `textSecondary` idle
- Labels are one line with an ellipsis (design shows no wrap); at 130 % font a tab is 32 + 4 + 26 = 62 ≤ 64
- The nav adds the bottom safe area itself (`MediaQuery.paddingOf`), like Material `NavigationBar`

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `enum HikaNavTab` with icon + `label(l10n)` | list of tab models passed by the caller | the 5 tabs never change (plan assumption 3) | adding a tab = edit `core` |
| `selected` via a `Semantics` inside the `HikaPressable` builder | new `selected` param on `HikaPressable` | `MergeSemantics` merges it into the tab node; no change to a shared widget outside the task | 07-05 must keep the label inside the builder too (no `semanticLabel`, it would exclude `selected`) |
| Safe area as `Padding` from `MediaQuery.paddingOf` | `SafeArea(top: false)` | only the bottom inset matters, and the height math stays explicit | none real |
| Gallery `_NoSafeArea` (`MediaQuery.removePadding`) | let the phone inset show | a nav in the middle of a scroll page must be 64, not 64 + 34 | demo only |

## Thinking steps
1. Read the design CSS: pill 56 × 32, gap 4, label 13/500 → 13/600 `primary`, nav 64 + safe area, top border
2. `bottomNavHeight` already exists in `HikaSpacing` → reuse it
3. Fill icons exist for home / menu / cart / orders / profile → `HikaIcon(filled: active)`
4. Taps go through `HikaPressable` (E1 rule) → button semantics + press scale for free
5. `selected` is missing on `HikaPressable` → add it in the builder, where `MergeSemantics` still sees it
6. Tests per plan, then break the code 5 ways to prove each test bites

## Files
- `lib/core/widgets/hika_bottom_nav.dart` — `HikaNavTab` enum + `HikaBottomNav` + private `_Tab`
- `lib/core/l10n/app_ar.arb` — 5 tab labels (`navHome` … `navAccount`)
- `lib/core/dev/design_gallery/navigation_sections.dart` — tab picker + nav with no active tab
- `test/core/widgets/hika_bottom_nav_test.dart` — 7 widget tests

## Principles & patterns
- **Enhanced enum** — tab = icon + label in one place; overkill if tabs came from the backend
- **Composition over config** — `_Tab` is a small private widget, not a param soup on the nav
- **Nullable selection** — `currentTab: null` = no active tab, no extra bool; overkill to add a separate `showActive` flag
- **Semantics merge** — `MergeSemantics` (inside `HikaPressable`) gathers `selected` + label into one node

## Tests
- `should be 64 high plus the bottom safe area` — fake inset 34 → 98; catches a nav that ignores the home indicator
- `should show 5 tabs in order` — RTL x order is right-to-left; catches a reordered enum
- `should fill the active pill with primaryTint and use the fill icon` — active vs idle tab
- `should use captionSemibold primary for the active label` — exact token + color, idle = `captionStrong textSecondary`
- `should show no active tab when currentTab is null` — confirm-screen mode
- `should call onTap with the tapped tab` — right enum value comes back
- `should mark the active tab as selected in semantics` — TalkBack hears «محدد»; idle tab is not selected
- Mutation check: `selected`, `filled`, safe area, label style, `onTap` value — each broke exactly its test
- Not tested: press scale (covered in `hika_pressable_test`), ellipsis at large fonts (gallery overflow test covers 130 %)

## Quiz
1. Why does `Semantics(selected:)` work inside the builder but would be lost if `HikaPressable` got a `semanticLabel`?
2. What would break if the nav used `MediaQuery.of(context).padding` inside `Scaffold.body` instead of `bottomNavigationBar`?
3. Why is `currentTab` nullable instead of adding `bool showActive`?
4. Why does the test helper `noTab` live at top level and not inside `main()`?
5. When would a list-of-tabs API beat the fixed enum?

## Diff
````diff
diff --git a/lib/core/dev/design_gallery/navigation_sections.dart b/lib/core/dev/design_gallery/navigation_sections.dart
index f819a62..3d440a7 100644
--- a/lib/core/dev/design_gallery/navigation_sections.dart
+++ b/lib/core/dev/design_gallery/navigation_sections.dart
@@ -2,16 +2,20 @@ import 'package:flutter/material.dart';
 
 import '../../theme/hika_spacing.dart';
 import '../../widgets/hika_app_bar.dart';
+import '../../widgets/hika_bottom_nav.dart';
 import '../../widgets/hika_icon.dart';
 import '../../widgets/hika_icon_button.dart';
 import 'gallery_section.dart';
 
-/// App bar with and without actions.
+/// App bar with and without actions, bottom nav with a tab picker and with
+/// no active tab.
 class NavigationSection extends StatelessWidget {
   const NavigationSection({super.key});
 
   static void _noop() {}
 
+  static void _noTab(HikaNavTab _) {}
+
   @override
   Widget build(BuildContext context) {
     return const GallerySection(
@@ -40,6 +44,10 @@ class NavigationSection extends StatelessWidget {
           ),
           SizedBox(height: HikaSpacing.md),
           HikaAppBar(title: 'حسابي'),
+          SizedBox(height: HikaSpacing.md),
+          _NavPicker(),
+          SizedBox(height: HikaSpacing.md),
+          _NoSafeArea(child: HikaBottomNav(currentTab: null, onTap: _noTab)),
         ],
       ),
     );
@@ -68,3 +76,42 @@ class _CanPop extends StatelessWidget {
     );
   }
 }
+
+/// A bottom nav whose tabs switch on tap.
+class _NavPicker extends StatefulWidget {
+  const _NavPicker();
+
+  @override
+  State<_NavPicker> createState() => _NavPickerState();
+}
+
+class _NavPickerState extends State<_NavPicker> {
+  HikaNavTab _tab = HikaNavTab.home;
+
+  @override
+  Widget build(BuildContext context) {
+    return _NoSafeArea(
+      child: HikaBottomNav(
+        currentTab: _tab,
+        onTap: (tab) => setState(() => _tab = tab),
+      ),
+    );
+  }
+}
+
+/// Drops the phone's bottom inset, so a nav in the middle of the gallery is
+/// 64 high.
+class _NoSafeArea extends StatelessWidget {
+  const _NoSafeArea({required this.child});
+
+  final Widget child;
+
+  @override
+  Widget build(BuildContext context) {
+    return MediaQuery.removePadding(
+      context: context,
+      removeBottom: true,
+      child: child,
+    );
+  }
+}
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index 8c6a295..6cb28a1 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -138,6 +138,26 @@
   "@appBarBack": {
     "description": "Screen reader label of the back button in the app bar."
   },
+  "navHome": "الرئيسية",
+  "@navHome": {
+    "description": "Bottom nav tab label: home."
+  },
+  "navMenu": "القائمة",
+  "@navMenu": {
+    "description": "Bottom nav tab label: the food menu."
+  },
+  "navCart": "السلة",
+  "@navCart": {
+    "description": "Bottom nav tab label: the cart."
+  },
+  "navOrders": "طلباتي",
+  "@navOrders": {
+    "description": "Bottom nav tab label: my orders."
+  },
+  "navAccount": "حسابي",
+  "@navAccount": {
+    "description": "Bottom nav tab label: my account."
+  },
   "sheetClose": "إغلاق",
   "@sheetClose": {
     "description": "Screen reader label of the close button in a bottom sheet header."
diff --git a/lib/core/widgets/hika_bottom_nav.dart b/lib/core/widgets/hika_bottom_nav.dart
new file mode 100644
index 0000000..0d7ac17
--- /dev/null
+++ b/lib/core/widgets/hika_bottom_nav.dart
@@ -0,0 +1,123 @@
+import 'package:flutter/material.dart';
+
+import '../l10n/generated/app_localizations.dart';
+import '../theme/hika_radii.dart';
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import 'hika_icon.dart';
+import 'hika_pressable.dart';
+
+/// The 5 main tabs, in nav order (start to end).
+enum HikaNavTab {
+  home(HikaIcons.home),
+  menu(HikaIcons.menu),
+  cart(HikaIcons.cart),
+  orders(HikaIcons.orders),
+  account(HikaIcons.profile);
+
+  const HikaNavTab(this.icon);
+
+  final HikaIcons icon;
+
+  String label(AppLocalizations l10n) => switch (this) {
+    HikaNavTab.home => l10n.navHome,
+    HikaNavTab.menu => l10n.navMenu,
+    HikaNavTab.cart => l10n.navCart,
+    HikaNavTab.orders => l10n.navOrders,
+    HikaNavTab.account => l10n.navAccount,
+  };
+}
+
+/// The bottom nav (design `M1-Navigation`): 64 + the bottom safe area,
+/// 5 equal tabs on `surface` with a top `border`.
+///
+/// The [currentTab] gets a `primaryTint` pill, the fill icon and a
+/// `primary` label. A null [currentTab] shows no active tab (confirm screen,
+/// `HO-00-Decisions`).
+class HikaBottomNav extends StatelessWidget {
+  const HikaBottomNav({
+    required this.currentTab,
+    required this.onTap,
+    super.key,
+  });
+
+  final HikaNavTab? currentTab;
+  final ValueChanged<HikaNavTab> onTap;
+
+  @override
+  Widget build(BuildContext context) {
+    final c = context.colors;
+    return DecoratedBox(
+      decoration: BoxDecoration(
+        color: c.surface,
+        border: Border(top: BorderSide(color: c.border)),
+      ),
+      child: Padding(
+        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
+        child: SizedBox(
+          height: HikaSpacing.bottomNavHeight,
+          child: Row(
+            children: [
+              for (final tab in HikaNavTab.values)
+                Expanded(
+                  child: _Tab(
+                    tab: tab,
+                    active: tab == currentTab,
+                    onTap: () => onTap(tab),
+                  ),
+                ),
+            ],
+          ),
+        ),
+      ),
+    );
+  }
+}
+
+class _Tab extends StatelessWidget {
+  const _Tab({required this.tab, required this.active, required this.onTap});
+
+  final HikaNavTab tab;
+  final bool active;
+  final VoidCallback onTap;
+
+  static const _pillSize = Size(56, 32);
+
+  @override
+  Widget build(BuildContext context) {
+    final c = context.colors;
+    final t = context.textStyles;
+    final color = active ? c.primary : c.textSecondary;
+    return HikaPressable(
+      onTap: onTap,
+      builder: (context, _) => Semantics(
+        selected: active,
+        child: Column(
+          mainAxisAlignment: MainAxisAlignment.center,
+          spacing: HikaSpacing.xs,
+          children: [
+            Container(
+              width: _pillSize.width,
+              height: _pillSize.height,
+              alignment: Alignment.center,
+              decoration: BoxDecoration(
+                color: active ? c.primaryTint : null,
+                borderRadius: BorderRadius.circular(HikaRadii.full),
+              ),
+              child: HikaIcon(tab.icon, filled: active, color: color),
+            ),
+            Text(
+              tab.label(AppLocalizations.of(context)),
+              maxLines: 1,
+              overflow: TextOverflow.ellipsis,
+              textAlign: TextAlign.center,
+              style: (active ? t.captionSemibold : t.captionStrong).copyWith(
+                color: color,
+              ),
+            ),
+          ],
+        ),
+      ),
+    );
+  }
+}
diff --git a/test/core/widgets/hika_bottom_nav_test.dart b/test/core/widgets/hika_bottom_nav_test.dart
new file mode 100644
index 0000000..84d97b0
--- /dev/null
+++ b/test/core/widgets/hika_bottom_nav_test.dart
@@ -0,0 +1,187 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_text_styles.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_bottom_nav.dart';
+import 'package:hika_app/core/widgets/hika_icon.dart';
+
+void noTab(HikaNavTab _) {}
+
+void main() {
+  const colors = HikaColors.light;
+  const styles = HikaTextStyles.standard;
+  const labels = ['الرئيسية', 'القائمة', 'السلة', 'طلباتي', 'حسابي'];
+
+  /// Pumps [nav] at the bottom of the screen, with a bottom safe area of
+  /// [bottomInset].
+  Future<void> pump(
+    WidgetTester tester,
+    HikaBottomNav nav, {
+    double bottomInset = 0,
+  }) => tester.pumpWidget(
+    MaterialApp(
+      theme: HikaTheme.light(),
+      locale: const Locale('ar'),
+      localizationsDelegates: AppLocalizations.localizationsDelegates,
+      supportedLocales: AppLocalizations.supportedLocales,
+      home: Builder(
+        builder: (context) => MediaQuery(
+          data: MediaQuery.of(context)
+              .copyWith(padding: EdgeInsets.only(bottom: bottomInset)),
+          child: Align(alignment: Alignment.bottomCenter, child: nav),
+        ),
+      ),
+    ),
+  );
+
+  HikaIcon icon(WidgetTester tester, HikaNavTab tab) => tester.widget<HikaIcon>(
+    find.byWidgetPredicate((w) => w is HikaIcon && w.icon == tab.icon),
+  );
+
+  Color? pillColor(WidgetTester tester, HikaNavTab tab) =>
+      (tester
+                  .widget<Container>(
+                    find.ancestor(
+                      of: find.byWidgetPredicate(
+                        (w) => w is HikaIcon && w.icon == tab.icon,
+                      ),
+                      matching: find.byType(Container),
+                    ),
+                  )
+                  .decoration!
+              as BoxDecoration)
+          .color;
+
+  TextStyle? labelStyle(WidgetTester tester, String label) =>
+      tester.widget<Text>(find.text(label)).style;
+
+  group('HikaBottomNav', () {
+    testWidgets('should be 64 high plus the bottom safe area', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const HikaBottomNav(currentTab: HikaNavTab.home, onTap: noTab),
+        bottomInset: 34,
+      );
+
+      // Assert
+      expect(tester.getSize(find.byType(HikaBottomNav)).height, 64 + 34);
+    });
+
+    testWidgets('should show 5 tabs in order', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const HikaBottomNav(currentTab: HikaNavTab.home, onTap: noTab),
+      );
+
+      // Assert: RTL, so the first tab is the rightmost.
+      final xs = [for (final l in labels) tester.getCenter(find.text(l)).dx];
+      expect(xs, [...xs]..sort((a, b) => b.compareTo(a)));
+      expect(xs.toSet(), hasLength(5));
+    });
+
+    testWidgets(
+      'should fill the active pill with primaryTint and use the fill icon',
+      (tester) async {
+        // Arrange + Act
+        await pump(
+          tester,
+          const HikaBottomNav(currentTab: HikaNavTab.menu, onTap: noTab),
+        );
+
+        // Assert
+        expect(pillColor(tester, HikaNavTab.menu), colors.primaryTint);
+        expect(icon(tester, HikaNavTab.menu).filled, isTrue);
+        expect(pillColor(tester, HikaNavTab.cart), isNull);
+        expect(icon(tester, HikaNavTab.cart).filled, isFalse);
+      },
+    );
+
+    testWidgets('should use captionSemibold primary for the active label', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const HikaBottomNav(currentTab: HikaNavTab.menu, onTap: noTab),
+      );
+
+      // Assert
+      expect(
+        labelStyle(tester, 'القائمة'),
+        styles.captionSemibold.copyWith(color: colors.primary),
+      );
+      expect(
+        labelStyle(tester, 'السلة'),
+        styles.captionStrong.copyWith(color: colors.textSecondary),
+      );
+    });
+
+    testWidgets('should show no active tab when currentTab is null', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, const HikaBottomNav(currentTab: null, onTap: noTab));
+
+      // Assert
+      for (final tab in HikaNavTab.values) {
+        expect(pillColor(tester, tab), isNull);
+        expect(icon(tester, tab).filled, isFalse);
+      }
+      for (final label in labels) {
+        expect(
+          labelStyle(tester, label),
+          styles.captionStrong.copyWith(color: colors.textSecondary),
+        );
+      }
+    });
+
+    testWidgets('should call onTap with the tapped tab', (tester) async {
+      // Arrange
+      final tapped = <HikaNavTab>[];
+      await pump(
+        tester,
+        HikaBottomNav(currentTab: HikaNavTab.home, onTap: tapped.add),
+      );
+
+      // Act
+      await tester.tap(find.text('طلباتي'));
+
+      // Assert
+      expect(tapped, [HikaNavTab.orders]);
+    });
+
+    testWidgets('should mark the active tab as selected in semantics', (
+      tester,
+    ) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pump(
+        tester,
+        const HikaBottomNav(currentTab: HikaNavTab.cart, onTap: noTab),
+      );
+
+      // Assert
+      expect(
+        tester.getSemantics(find.text('السلة')),
+        isSemantics(
+          label: 'السلة',
+          isButton: true,
+          hasSelectedState: true,
+          isSelected: true,
+          hasTapAction: true,
+        ),
+      );
+      expect(
+        tester.getSemantics(find.text('حسابي')),
+        isSemantics(label: 'حسابي', isButton: true, isSelected: false),
+      );
+      semantics.dispose();
+    });
+  });
+}
````
