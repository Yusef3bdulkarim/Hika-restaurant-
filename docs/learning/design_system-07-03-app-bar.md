# design_system-07-03 — `HikaAppBar`

## Problem
- Every sub-screen needs the same 56 bar: back first, one-line title, actions at the end (design `M1-Navigation`).

## Assumptions
- Back shows only when `Navigator.canPop()`; tap = `maybePop()` (respects a screen's `PopScope`).
- No back → title starts 16 from the edge (`screenMargin`); the design only shows bars with back.
- Same bg as the page (`background`), no shadow, no tint when content scrolls under it.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Wrap Material `AppBar` (assumption 1 in the plan) | own `Row` in a `SizedBox(56)` | `Scaffold` slot, status bar style, header + `namesRoute` semantics and one-line title come for free | we set ~10 params to cancel Material looks |
| Spacing via `leadingWidth` 52 + `titleSpacing` 4 + `actionsPadding` | `Padding` around a custom row | uses the `AppBar` slots as they are meant | 4-gaps between actions added by hand (no `spacing` param) |
| `canPop` read in `build` | a `showBack` flag from the caller | the screen never has to know how it was opened | gallery needs a fake 2nd route (`_CanPop`) to show back |
| Back label from ARB `appBarBack` | Material `BackButton` tooltip | our icon, our 48 bare button, our wording | one more ARB key |

## Thinking steps
1. Read the design: 56, padding 0 4, gap 4, back 48 bare, title `title`, actions 48.
2. Map each value to an `AppBar` param; check the SDK source for header semantics and title ellipsis (already there).
3. Back = `HikaIconButton.bare` from 07-02.
4. Gallery: an app bar on the first route has no back → nest a tiny `Navigator` with 2 routes and `PopScope(canPop: false)` so back shows and does nothing.

## Files
- `lib/core/widgets/hika_app_bar.dart` — the widget
- `lib/core/l10n/app_ar.arb` — `appBarBack` «رجوع»
- `lib/core/dev/design_gallery/navigation_sections.dart` — `NavigationSection` (3 bars)
- `lib/core/dev/design_gallery/design_gallery_page.dart` — section added
- `test/core/widgets/hika_app_bar_test.dart` — 9 tests
- `test/core/dev/design_gallery/design_gallery_page_test.dart` — `Navigation` in the section list

## Principles & patterns
- **Wrap, don't rebuild** — Material `AppBar` with our tokens — overkill when the Material widget fights the design (bottom nav, decision 1)
- **`PreferredSizeWidget`** — lets `Scaffold.appBar` take our widget — not needed for widgets placed in a body
- **Derive, don't pass** — back from `canPop`, not a flag — wrong if a screen must show back with nothing to pop (deep link; handle when it comes)

## Tests
- `should be 56 high` / `should use background with no elevation` — size + look (removing `scrolledUnderElevation` failed it)
- `should show back when the route can pop` / `should hide back when the route cannot pop` — forcing `canPop = true` failed the hide test
- `should pop when back is tapped` — the page below shows again
- `should show the title in title style on one line` — 16 / 600 / `textPrimary`, no wrap, ellipsis
- `should put back 4 from the start and the title 4 after it` — `titleSpacing` 16 failed it
- `should put actions at the end 4 apart` — removing the gap failed it
- `should mark the title as a header`
- Not tested: status bar style (Material sets it from the bg)

## Quiz
1. Why `maybePop()` and not `pop()` on back?
2. What does `PreferredSizeWidget` give `Scaffold`?
3. Why does the gallery need a nested `Navigator` to show back?
4. Why can `find.bySemanticsLabel` not be called in `main()` outside a test?

## Diff
````diff
diff --git a/lib/core/dev/design_gallery/design_gallery_page.dart b/lib/core/dev/design_gallery/design_gallery_page.dart
index 4eb1d6c..2bdeb7b 100644
--- a/lib/core/dev/design_gallery/design_gallery_page.dart
+++ b/lib/core/dev/design_gallery/design_gallery_page.dart
@@ -5,6 +5,7 @@ import 'asset_sections.dart';
 import 'control_sections.dart';
 import 'feedback_sections.dart';
 import 'input_sections.dart';
+import 'navigation_sections.dart';
 import 'selection_sections.dart';
 import 'token_sections.dart';
 
@@ -44,6 +45,7 @@ class DesignGalleryPage extends StatelessWidget {
           SkeletonSection(),
           StatesSection(),
           StatusViewSection(),
+          NavigationSection(),
         ],
       ),
     );
diff --git a/lib/core/dev/design_gallery/navigation_sections.dart b/lib/core/dev/design_gallery/navigation_sections.dart
new file mode 100644
index 0000000..f819a62
--- /dev/null
+++ b/lib/core/dev/design_gallery/navigation_sections.dart
@@ -0,0 +1,70 @@
+import 'package:flutter/material.dart';
+
+import '../../theme/hika_spacing.dart';
+import '../../widgets/hika_app_bar.dart';
+import '../../widgets/hika_icon.dart';
+import '../../widgets/hika_icon_button.dart';
+import 'gallery_section.dart';
+
+/// App bar with and without actions.
+class NavigationSection extends StatelessWidget {
+  const NavigationSection({super.key});
+
+  static void _noop() {}
+
+  @override
+  Widget build(BuildContext context) {
+    return const GallerySection(
+      title: 'Navigation',
+      child: Column(
+        crossAxisAlignment: CrossAxisAlignment.stretch,
+        children: [
+          _CanPop(child: HikaAppBar(title: 'العناوين')),
+          SizedBox(height: HikaSpacing.md),
+          _CanPop(
+            child: HikaAppBar(
+              title: 'طلب رقم 1042',
+              actions: [
+                HikaIconButton.bare(
+                  icon: HikaIcons.phone,
+                  semanticLabel: 'الاتصال بالمطعم',
+                  onPressed: _noop,
+                ),
+                HikaIconButton.bare(
+                  icon: HikaIcons.more,
+                  semanticLabel: 'المزيد',
+                  onPressed: _noop,
+                ),
+              ],
+            ),
+          ),
+          SizedBox(height: HikaSpacing.md),
+          HikaAppBar(title: 'حسابي'),
+        ],
+      ),
+    );
+  }
+}
+
+/// Puts [child] on a 2nd route of its own navigator so the app bar shows
+/// back. Back does nothing here (`PopScope`), so the demo stays.
+class _CanPop extends StatelessWidget {
+  const _CanPop({required this.child});
+
+  final Widget child;
+
+  @override
+  Widget build(BuildContext context) {
+    return SizedBox(
+      height: HikaAppBar.height,
+      child: Navigator(
+        onGenerateInitialRoutes: (_, _) => [
+          PageRouteBuilder<void>(pageBuilder: (_, _, _) => const SizedBox()),
+          PageRouteBuilder<void>(
+            pageBuilder: (_, _, _) => PopScope(canPop: false, child: child),
+          ),
+        ],
+      ),
+    );
+  }
+}
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index fda5e91..8c6a295 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -134,6 +134,10 @@
   "@snackbarUndo": {
     "description": "Action on a snackbar that undoes what was just done (e.g. removing an item)."
   },
+  "appBarBack": "رجوع",
+  "@appBarBack": {
+    "description": "Screen reader label of the back button in the app bar."
+  },
   "sheetClose": "إغلاق",
   "@sheetClose": {
     "description": "Screen reader label of the close button in a bottom sheet header."
diff --git a/lib/core/widgets/hika_app_bar.dart b/lib/core/widgets/hika_app_bar.dart
new file mode 100644
index 0000000..816e890
--- /dev/null
+++ b/lib/core/widgets/hika_app_bar.dart
@@ -0,0 +1,62 @@
+import 'package:flutter/material.dart';
+
+import '../l10n/generated/app_localizations.dart';
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import 'hika_icon.dart';
+import 'hika_icon_button.dart';
+
+/// The 56 app bar (design `M1-Navigation`) on Material `AppBar`, so `Scaffold`
+/// lays it out and the status bar style follows its color.
+///
+/// Back comes first, only when the route can pop. The [title] is one line in
+/// `title`, read as a header. [actions] (usually `HikaIconButton.bare`) sit at
+/// the end, 4 apart.
+class HikaAppBar extends StatelessWidget implements PreferredSizeWidget {
+  const HikaAppBar({required this.title, this.actions = const [], super.key});
+
+  final String title;
+  final List<Widget> actions;
+
+  static const height = 56.0;
+
+  @override
+  Size get preferredSize => const Size.fromHeight(height);
+
+  @override
+  Widget build(BuildContext context) {
+    final c = context.colors;
+    final canPop = Navigator.of(context).canPop();
+    return AppBar(
+      toolbarHeight: height,
+      backgroundColor: c.background,
+      foregroundColor: c.textPrimary,
+      surfaceTintColor: Colors.transparent,
+      elevation: 0,
+      scrolledUnderElevation: 0,
+      centerTitle: false,
+      automaticallyImplyLeading: false,
+      leadingWidth: HikaSpacing.xs + HikaSpacing.minTouchTarget,
+      leading: canPop
+          ? Padding(
+              padding: const EdgeInsetsDirectional.only(start: HikaSpacing.xs),
+              child: HikaIconButton.bare(
+                icon: HikaIcons.back,
+                semanticLabel: AppLocalizations.of(context).appBarBack,
+                onPressed: () => Navigator.of(context).maybePop(),
+              ),
+            )
+          : null,
+      titleSpacing: canPop ? HikaSpacing.xs : HikaSpacing.screenMargin,
+      titleTextStyle: context.textStyles.title.copyWith(color: c.textPrimary),
+      title: Text(title),
+      actionsPadding: const EdgeInsetsDirectional.only(end: HikaSpacing.xs),
+      actions: [
+        for (final (i, action) in actions.indexed) ...[
+          if (i > 0) const SizedBox(width: HikaSpacing.xs),
+          action,
+        ],
+      ],
+    );
+  }
+}
diff --git a/test/core/dev/design_gallery/design_gallery_page_test.dart b/test/core/dev/design_gallery/design_gallery_page_test.dart
index 63e8aca..3df6364 100644
--- a/test/core/dev/design_gallery/design_gallery_page_test.dart
+++ b/test/core/dev/design_gallery/design_gallery_page_test.dart
@@ -30,6 +30,7 @@ void main() {
       'Skeleton',
       'States',
       'Status view',
+      'Navigation',
     ];
 
     // Smallest and largest supported widths, at the largest supported font scale.
diff --git a/test/core/widgets/hika_app_bar_test.dart b/test/core/widgets/hika_app_bar_test.dart
new file mode 100644
index 0000000..e7219a2
--- /dev/null
+++ b/test/core/widgets/hika_app_bar_test.dart
@@ -0,0 +1,186 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_app_bar.dart';
+import 'package:hika_app/core/widgets/hika_icon.dart';
+import 'package:hika_app/core/widgets/hika_icon_button.dart';
+
+void main() {
+  const colors = HikaColors.light;
+  const title = 'طلب رقم 1042';
+  const below = 'الصفحة السابقة';
+
+  void noop() {}
+
+  /// Pumps [bar] in a Scaffold. With [canPop], the page sits on top of a
+  /// first page that shows [below].
+  Future<void> pump(
+    WidgetTester tester,
+    HikaAppBar bar, {
+    bool canPop = false,
+  }) {
+    final page = Scaffold(appBar: bar);
+    return tester.pumpWidget(
+      MaterialApp(
+        theme: HikaTheme.light(),
+        locale: const Locale('ar'),
+        localizationsDelegates: AppLocalizations.localizationsDelegates,
+        supportedLocales: AppLocalizations.supportedLocales,
+        initialRoute: canPop ? '/bar' : '/',
+        routes: {
+          '/': (_) => canPop ? const Scaffold(body: Text(below)) : page,
+          '/bar': (_) => page,
+        },
+      ),
+    );
+  }
+
+  Finder back() => find.bySemanticsLabel('رجوع');
+
+  group('HikaAppBar', () {
+    testWidgets('should be 56 high', (tester) async {
+      // Arrange + Act
+      await pump(tester, const HikaAppBar(title: title));
+
+      // Assert
+      expect(tester.getSize(find.byType(HikaAppBar)).height, 56);
+    });
+
+    testWidgets('should use background with no elevation', (tester) async {
+      // Arrange + Act
+      await pump(tester, const HikaAppBar(title: title));
+
+      // Assert
+      final bar = tester.widget<AppBar>(find.byType(AppBar));
+      expect(
+        (bar.backgroundColor, bar.elevation, bar.scrolledUnderElevation),
+        (colors.background, 0, 0),
+      );
+    });
+
+    testWidgets('should show back when the route can pop', (tester) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pump(tester, const HikaAppBar(title: title), canPop: true);
+
+      // Assert
+      expect(back(), findsOneWidget);
+      expect(
+        tester.widget<HikaIconButton>(find.byType(HikaIconButton)).icon,
+        HikaIcons.back,
+      );
+      semantics.dispose();
+    });
+
+    testWidgets('should hide back when the route cannot pop', (tester) async {
+      // Arrange + Act
+      await pump(tester, const HikaAppBar(title: title));
+
+      // Assert
+      expect(find.byType(HikaIconButton), findsNothing);
+    });
+
+    testWidgets('should pop when back is tapped', (tester) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+      await pump(tester, const HikaAppBar(title: title), canPop: true);
+
+      // Act
+      await tester.tap(back());
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(find.text(below), findsOneWidget);
+      expect(find.text(title), findsNothing);
+      semantics.dispose();
+    });
+
+    testWidgets('should show the title in title style on one line', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, const HikaAppBar(title: title));
+
+      // Assert
+      final text = tester.widget<RichText>(
+        find.descendant(of: find.text(title), matching: find.byType(RichText)),
+      );
+      expect(
+        (
+          text.text.style?.fontSize,
+          text.text.style?.fontWeight,
+          text.text.style?.color,
+          text.softWrap,
+          text.overflow,
+        ),
+        (16, FontWeight.w600, colors.textPrimary, false, TextOverflow.ellipsis),
+      );
+    });
+
+    testWidgets('should put back 4 from the start and the title 4 after it', (
+      tester,
+    ) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act: RTL, so the start is the right edge.
+      await pump(tester, const HikaAppBar(title: title), canPop: true);
+
+      // Assert
+      final screen = tester.getSize(find.byType(HikaAppBar)).width;
+      final backRect = tester.getRect(back());
+      expect(screen - backRect.right, 4);
+      expect(backRect.left - tester.getRect(find.text(title)).right, 4);
+      semantics.dispose();
+    });
+
+    testWidgets('should put actions at the end 4 apart', (tester) async {
+      // Arrange + Act: RTL, so the end is the left edge.
+      await pump(
+        tester,
+        HikaAppBar(
+          title: title,
+          actions: [
+            HikaIconButton.bare(
+              icon: HikaIcons.phone,
+              semanticLabel: 'الاتصال بالمطعم',
+              onPressed: noop,
+            ),
+            HikaIconButton.bare(
+              icon: HikaIcons.more,
+              semanticLabel: 'المزيد',
+              onPressed: noop,
+            ),
+          ],
+        ),
+      );
+
+      // Assert
+      final buttons = find.byType(HikaIconButton);
+      final phone = tester.getRect(buttons.first);
+      final more = tester.getRect(buttons.last);
+      expect(more.left, 4);
+      expect(phone.left - more.right, 4);
+      expect(phone.right, lessThan(tester.getRect(find.text(title)).left));
+    });
+
+    testWidgets('should mark the title as a header', (tester) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pump(tester, const HikaAppBar(title: title));
+
+      // Assert
+      expect(
+        tester.getSemantics(find.text(title)),
+        isSemantics(label: title, isHeader: true),
+      );
+      semantics.dispose();
+    });
+  });
+}
````
