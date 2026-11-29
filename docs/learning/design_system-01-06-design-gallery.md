# design_system-01-06 — Design gallery (dev only)

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Tokens are only numbers in code. We need to **see** them on a real device, and every later component needs a place to show all its states — without that page ever shipping to customers.

## Assumptions
- Plan assumptions 4-5: gallery text in plain English (not l10n); dev app opens on the gallery until E2 adds the splash.
- Two files not in the plan's list, both small and needed: `gallery_section.dart` (title + child block, reused by every future section) and a gallery overflow test.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Route registered **only** in dev (`if (isDev)` in the routes list) | Route always there + hidden button; `kDebugMode` check | Prod router has no path to it at all → can't be deep-linked; flavor ≠ debug mode (a dev release build still shows it) | `App` and `createRouter` now need the `Flavor` |
| `Flavor` passed as a parameter (`App(flavor:)`) | Read from `get_it` | Explicit, easy to test (`App(flavor: Flavor.prod)`), no global lookup in widgets | One more constructor param |
| Dev opens on the gallery | Button on the placeholder page | No extra UI in a page that dies in E2 | Placeholder not visible in dev until E2 |
| Sections as separate widgets + data lists of records | One big `build()` | Small widgets; adding a token = one list line | — |
| `_nbsp` named constant | Raw NBSP character; ` ` escape | A raw NBSP is invisible in code review; the name says why (design rule) | — (03 `formatters` will own this rule) |
| Overflow test at 360 px + 130 % font | Only manual check | Catches layout breaks on every `flutter test`; the device check stays for the look | Test fonts differ from real ones → not a full replacement |

## Thinking steps
1. Flavor must reach the router → `bootstrap` → `App` → `createRouter`.
2. Prod safety: test that `/dev/gallery` in prod shows **not-found**, not just "no button".
3. Build sections from tokens only (the gallery follows the same rules as the app).
4. Overflow test: lazy `ListView` builds only what's visible → scroll to the last section first.
5. Mutation check: the first mutation (wider box in a `Wrap`) didn't fail — `Wrap` clamps children, so it was **not** an overflow. Second mutation (wider swatch in a `Row`) → `RenderFlex overflowed` → test fails ✔.

## Files
- `lib/core/dev/design_gallery/design_gallery_page.dart` — page with the section list.
- `lib/core/dev/design_gallery/gallery_section.dart` — titled block.
- `lib/core/dev/design_gallery/token_sections.dart` — colors, type, spacing, radii, shadows.
- `lib/core/router/app_routes.dart` / `app_router.dart` — dev-only route, `createRouter(flavor:)`.
- `lib/app.dart`, `lib/bootstrap.dart` — pass the flavor.
- `test/core/router/app_router_test.dart`, `test/app_test.dart`, `test/core/dev/design_gallery/design_gallery_page_test.dart`.

## Principles & patterns
- **Compile-out vs hide** — a route that doesn't exist can't be reached; a hidden button can — overkill for harmless debug info.
- **Dependency passed explicitly** (flavor) — overkill when many deep widgets need it → then DI.
- **Validate your test (mutation)** — a test that can't fail proves nothing; pick a mutation that really triggers the bug.

## Tests
- `should open design gallery when flavor is dev`
- `should show not-found page when gallery path is opened in prod` — the safety rule.
- `should show placeholder page when flavor is prod` (renamed: start page now depends on flavor).
- `should render every section without overflow when width is 360 and font scale is 130%` — verified it fails on a real `Row` overflow.
- App tests updated to `App(flavor: Flavor.prod)`.
- Not tested: exact visuals → your device check (360 / 430, font 130 %).

## Quiz
1. Why register the gallery route only in dev instead of hiding a button to it?
2. Why is `kDebugMode` the wrong check here?
3. Why did the test need `scrollUntilVisible` before checking for overflow?
4. Why didn't a too-wide box inside `Wrap` fail the test, but inside `Row` it did?
5. What's the risk of a raw NBSP character in source code?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Backfilled from commit(s): d6c7f8f 8ff09b0. -->

### d6c7f8f — feat(design-system): add dev-only design gallery with token sections

````diff
diff --git a/lib/app.dart b/lib/app.dart
index c6d20e5..3e5322f 100644
--- a/lib/app.dart
+++ b/lib/app.dart
@@ -1,19 +1,22 @@
 import 'package:flutter/material.dart';
 import 'package:go_router/go_router.dart';
 
+import 'core/config/flavor.dart';
 import 'core/l10n/generated/app_localizations.dart';
 import 'core/router/app_router.dart';
 import 'core/theme/hika_theme.dart';
 
 class App extends StatefulWidget {
-  const App({super.key});
+  const App({required this.flavor, super.key});
+
+  final Flavor flavor;
 
   @override
   State<App> createState() => _AppState();
 }
 
 class _AppState extends State<App> {
-  late final GoRouter _router = createRouter();
+  late final GoRouter _router = createRouter(flavor: widget.flavor);
 
   @override
   void dispose() {
diff --git a/lib/bootstrap.dart b/lib/bootstrap.dart
index 0430de6..b6518b4 100644
--- a/lib/bootstrap.dart
+++ b/lib/bootstrap.dart
@@ -13,7 +13,7 @@ Future<void> bootstrap(Flavor flavor) async {
   _registerFontLicenses();
   await Firebase.initializeApp(options: firebaseOptionsFor(flavor));
   configureDependencies();
-  runApp(const App());
+  runApp(App(flavor: flavor));
 }
 
 /// Bundled fonts are OFL: their license must ship with the app.
diff --git a/lib/core/dev/design_gallery/design_gallery_page.dart b/lib/core/dev/design_gallery/design_gallery_page.dart
new file mode 100644
index 0000000..b3f10f0
--- /dev/null
+++ b/lib/core/dev/design_gallery/design_gallery_page.dart
@@ -0,0 +1,28 @@
+import 'package:flutter/material.dart';
+
+import '../../theme/hika_spacing.dart';
+import 'token_sections.dart';
+
+/// Dev-only page that shows every token and component with all its states.
+/// Each design-system task adds its section here. Text is plain English:
+/// this page never ships in prod.
+class DesignGalleryPage extends StatelessWidget {
+  const DesignGalleryPage({super.key});
+
+  @override
+  Widget build(BuildContext context) {
+    return Scaffold(
+      appBar: AppBar(title: const Text('Design gallery')),
+      body: ListView(
+        padding: const EdgeInsets.all(HikaSpacing.screenMargin),
+        children: const [
+          ColorsSection(),
+          TypeSection(),
+          SpacingSection(),
+          RadiiSection(),
+          ShadowsSection(),
+        ],
+      ),
+    );
+  }
+}
diff --git a/lib/core/dev/design_gallery/gallery_section.dart b/lib/core/dev/design_gallery/gallery_section.dart
new file mode 100644
index 0000000..7a7e1ed
--- /dev/null
+++ b/lib/core/dev/design_gallery/gallery_section.dart
@@ -0,0 +1,27 @@
+import 'package:flutter/material.dart';
+
+import '../../theme/hika_spacing.dart';
+import '../../theme/theme_context.dart';
+
+/// A titled block in the design gallery.
+class GallerySection extends StatelessWidget {
+  const GallerySection({required this.title, required this.child, super.key});
+
+  final String title;
+  final Widget child;
+
+  @override
+  Widget build(BuildContext context) {
+    return Padding(
+      padding: const EdgeInsets.only(bottom: HikaSpacing.xl),
+      child: Column(
+        crossAxisAlignment: CrossAxisAlignment.stretch,
+        children: [
+          Text(title, style: context.textStyles.h2),
+          const SizedBox(height: HikaSpacing.md),
+          child,
+        ],
+      ),
+    );
+  }
+}
diff --git a/lib/core/dev/design_gallery/token_sections.dart b/lib/core/dev/design_gallery/token_sections.dart
new file mode 100644
index 0000000..eb1c8f1
--- /dev/null
+++ b/lib/core/dev/design_gallery/token_sections.dart
@@ -0,0 +1,265 @@
+import 'package:flutter/material.dart';
+
+import '../../theme/hika_colors.dart';
+import '../../theme/hika_radii.dart';
+import '../../theme/hika_shadows.dart';
+import '../../theme/hika_spacing.dart';
+import '../../theme/hika_text_styles.dart';
+import '../../theme/theme_context.dart';
+import 'gallery_section.dart';
+
+class ColorsSection extends StatelessWidget {
+  const ColorsSection({super.key});
+
+  @override
+  Widget build(BuildContext context) {
+    final c = context.colors;
+    return GallerySection(
+      title: 'Colors',
+      child: Column(
+        children: [
+          for (final (name, color) in _colors(c)) _Swatch(name, color),
+        ],
+      ),
+    );
+  }
+
+  static List<(String, Color)> _colors(HikaColors c) => [
+    ('primary', c.primary),
+    ('primaryPressed', c.primaryPressed),
+    ('primaryDeep', c.primaryDeep),
+    ('primaryTint', c.primaryTint),
+    ('positive', c.positive),
+    ('positiveDeep', c.positiveDeep),
+    ('positiveTint', c.positiveTint),
+    ('background', c.background),
+    ('surface', c.surface),
+    ('surfaceMuted', c.surfaceMuted),
+    ('border', c.border),
+    ('borderStrong', c.borderStrong),
+    ('borderInput', c.borderInput),
+    ('textPrimary', c.textPrimary),
+    ('textSecondary', c.textSecondary),
+    ('textDisabled', c.textDisabled),
+    ('onPrimary', c.onPrimary),
+    ('scrim', c.scrim),
+    ('successFg', c.successFg),
+    ('successBg', c.successBg),
+    ('infoFg', c.infoFg),
+    ('infoBg', c.infoBg),
+    ('warningFg', c.warningFg),
+    ('warningIcon', c.warningIcon),
+    ('warningBg', c.warningBg),
+    ('errorFg', c.errorFg),
+    ('errorBg', c.errorBg),
+    ('star', c.star),
+    ('tierBronze', c.tierBronze),
+    ('tierBronzeTint', c.tierBronzeTint),
+    ('tierSilver', c.tierSilver),
+    ('tierSilverTint', c.tierSilverTint),
+    ('tierGold', c.tierGold),
+    ('tierGoldTint', c.tierGoldTint),
+  ];
+}
+
+class _Swatch extends StatelessWidget {
+  const _Swatch(this.name, this.color);
+
+  final String name;
+  final Color color;
+
+  @override
+  Widget build(BuildContext context) {
+    final hex = color
+        .toARGB32()
+        .toRadixString(16)
+        .toUpperCase()
+        .padLeft(8, '0');
+    return Padding(
+      padding: const EdgeInsets.only(bottom: HikaSpacing.sm),
+      child: Row(
+        children: [
+          Container(
+            width: HikaSpacing.xxxl,
+            height: HikaSpacing.xxl,
+            decoration: BoxDecoration(
+              color: color,
+              border: Border.all(color: context.colors.border),
+              borderRadius: BorderRadius.circular(HikaRadii.sm),
+            ),
+          ),
+          const SizedBox(width: HikaSpacing.md),
+          Expanded(child: Text(name, style: context.textStyles.label)),
+          Text(
+            '#$hex',
+            textDirection: TextDirection.ltr,
+            style: context.textStyles.caption.copyWith(
+              color: context.colors.textSecondary,
+            ),
+          ),
+        ],
+      ),
+    );
+  }
+}
+
+class TypeSection extends StatelessWidget {
+  const TypeSection({super.key});
+
+  @override
+  Widget build(BuildContext context) {
+    final s = context.textStyles;
+    return GallerySection(
+      title: 'Type',
+      child: Column(
+        crossAxisAlignment: CrossAxisAlignment.start,
+        children: [
+          for (final (name, style, sample) in _samples(s))
+            Padding(
+              padding: const EdgeInsets.only(bottom: HikaSpacing.md),
+              child: Column(
+                crossAxisAlignment: CrossAxisAlignment.start,
+                children: [
+                  Text(
+                    name,
+                    style: s.micro.copyWith(
+                      color: context.colors.textSecondary,
+                    ),
+                  ),
+                  Text(sample, style: style),
+                ],
+              ),
+            ),
+        ],
+      ),
+    );
+  }
+
+  /// Design rule: non-breaking space before «ج.م».
+  static final _nbsp = String.fromCharCode(0xA0);
+
+  // Sample text from M1-Type.
+  static List<(String, TextStyle, String)> _samples(HikaTextStyles s) => [
+    ('display', s.display, 'كومبو السهرة'),
+    ('h1', s.h1, 'تم تأكيد طلبك'),
+    ('h2', s.h2, 'الأكثر طلباً'),
+    ('h3', s.h3, 'بيتزا ميكس لحوم'),
+    ('title', s.title, 'مساء الخير، أحمد'),
+    ('body', s.body, 'عجينة رفيعة، صلصة طماطم، موتزاريلا'),
+    ('bodyStrong', s.bodyStrong, 'جارٍ تحضير طلبك'),
+    ('label', s.label, 'وصف المكان وأقرب علامة مميزة'),
+    ('caption', s.caption, 'تبقّى 5,000$_nbspج.م للوصول إلى المستوى الفضي'),
+    ('micro', s.micro, 'الأكثر طلباً'),
+    ('price', s.price, '220$_nbspج.م'),
+    ('priceLarge', s.priceLarge, '265$_nbspج.م'),
+  ];
+}
+
+class SpacingSection extends StatelessWidget {
+  const SpacingSection({super.key});
+
+  static const _scale = [
+    ('xs', HikaSpacing.xs),
+    ('sm', HikaSpacing.sm),
+    ('md', HikaSpacing.md),
+    ('lg', HikaSpacing.lg),
+    ('xl', HikaSpacing.xl),
+    ('xxl', HikaSpacing.xxl),
+    ('xxxl', HikaSpacing.xxxl),
+  ];
+
+  @override
+  Widget build(BuildContext context) {
+    return GallerySection(
+      title: 'Spacing',
+      child: Wrap(
+        spacing: HikaSpacing.lg,
+        runSpacing: HikaSpacing.md,
+        crossAxisAlignment: WrapCrossAlignment.end,
+        children: [
+          for (final (name, size) in _scale)
+            Column(
+              mainAxisSize: MainAxisSize.min,
+              children: [
+                SizedBox.square(
+                  dimension: size,
+                  child: ColoredBox(color: context.colors.primary),
+                ),
+                const SizedBox(height: HikaSpacing.xs),
+                Text('$name ${size.toInt()}', style: context.textStyles.micro),
+              ],
+            ),
+        ],
+      ),
+    );
+  }
+}
+
+class RadiiSection extends StatelessWidget {
+  const RadiiSection({super.key});
+
+  static const _radii = [
+    ('sm', HikaRadii.sm),
+    ('md', HikaRadii.md),
+    ('lg', HikaRadii.lg),
+    ('full', HikaRadii.full),
+  ];
+
+  @override
+  Widget build(BuildContext context) {
+    return GallerySection(
+      title: 'Radii',
+      child: Wrap(
+        spacing: HikaSpacing.md,
+        runSpacing: HikaSpacing.md,
+        children: [
+          for (final (name, radius) in _radii)
+            Container(
+              width: 2 * HikaSpacing.xxxl,
+              height: HikaSpacing.xxxl,
+              alignment: Alignment.center,
+              decoration: BoxDecoration(
+                color: context.colors.surfaceMuted,
+                border: Border.all(color: context.colors.borderStrong),
+                borderRadius: BorderRadius.circular(radius),
+              ),
+              child: Text(name, style: context.textStyles.label),
+            ),
+        ],
+      ),
+    );
+  }
+}
+
+class ShadowsSection extends StatelessWidget {
+  const ShadowsSection({super.key});
+
+  @override
+  Widget build(BuildContext context) {
+    return GallerySection(
+      title: 'Shadows',
+      child: Row(
+        children: [
+          _shadowBox(context, 'elevation1', HikaShadows.elevation1),
+          const SizedBox(width: HikaSpacing.lg),
+          _shadowBox(context, 'elevation2', HikaShadows.elevation2),
+        ],
+      ),
+    );
+  }
+
+  Widget _shadowBox(BuildContext context, String name, List<BoxShadow> shadow) {
+    return Expanded(
+      child: Container(
+        height: 2 * HikaSpacing.xxxl,
+        alignment: Alignment.center,
+        decoration: BoxDecoration(
+          color: context.colors.surface,
+          borderRadius: BorderRadius.circular(HikaRadii.md),
+          boxShadow: shadow,
+        ),
+        child: Text(name, style: context.textStyles.label),
+      ),
+    );
+  }
+}
diff --git a/lib/core/router/app_router.dart b/lib/core/router/app_router.dart
index c1fad5f..f6feb54 100644
--- a/lib/core/router/app_router.dart
+++ b/lib/core/router/app_router.dart
@@ -1,18 +1,30 @@
 import 'package:go_router/go_router.dart';
 
+import '../config/flavor.dart';
+import '../dev/design_gallery/design_gallery_page.dart';
 import 'app_routes.dart';
 import 'not_found_page.dart';
 import 'placeholder_page.dart';
 
 /// Called once by `App`, which owns and disposes the router.
-GoRouter createRouter() => GoRouter(
-  initialLocation: AppRoutes.home,
-  routes: [
-    GoRoute(
-      path: AppRoutes.home,
-      name: AppRoutes.homeName,
-      builder: (context, state) => const PlaceholderPage(),
-    ),
-  ],
-  errorBuilder: (context, state) => const NotFoundPage(),
-);
+/// Dev opens on the design gallery until E2 adds the splash; prod has no gallery route.
+GoRouter createRouter({required Flavor flavor}) {
+  final isDev = flavor == Flavor.dev;
+  return GoRouter(
+    initialLocation: isDev ? AppRoutes.devGallery : AppRoutes.home,
+    routes: [
+      GoRoute(
+        path: AppRoutes.home,
+        name: AppRoutes.homeName,
+        builder: (context, state) => const PlaceholderPage(),
+      ),
+      if (isDev)
+        GoRoute(
+          path: AppRoutes.devGallery,
+          name: AppRoutes.devGalleryName,
+          builder: (context, state) => const DesignGalleryPage(),
+        ),
+    ],
+    errorBuilder: (context, state) => const NotFoundPage(),
+  );
+}
diff --git a/lib/core/router/app_routes.dart b/lib/core/router/app_routes.dart
index 402b40e..87ea07b 100644
--- a/lib/core/router/app_routes.dart
+++ b/lib/core/router/app_routes.dart
@@ -2,4 +2,8 @@
 abstract final class AppRoutes {
   static const home = '/';
   static const homeName = 'home';
+
+  /// Dev flavor only.
+  static const devGallery = '/dev/gallery';
+  static const devGalleryName = 'devGallery';
 }
diff --git a/test/app_test.dart b/test/app_test.dart
index cf784c8..3bd90fb 100644
--- a/test/app_test.dart
+++ b/test/app_test.dart
@@ -1,6 +1,7 @@
 import 'package:flutter/material.dart';
 import 'package:flutter_test/flutter_test.dart';
 import 'package:hika_app/app.dart';
+import 'package:hika_app/core/config/flavor.dart';
 import 'package:hika_app/core/router/placeholder_page.dart';
 
 void main() {
@@ -8,7 +9,7 @@ void main() {
     testWidgets('should start on placeholder page when app starts', (
       tester,
     ) async {
-      await tester.pumpWidget(const App());
+      await tester.pumpWidget(const App(flavor: Flavor.prod));
       await tester.pumpAndSettle();
 
       expect(find.byType(PlaceholderPage), findsOneWidget);
@@ -17,14 +18,14 @@ void main() {
     testWidgets('should render Arabic app title when app starts', (
       tester,
     ) async {
-      await tester.pumpWidget(const App());
+      await tester.pumpWidget(const App(flavor: Flavor.prod));
       await tester.pumpAndSettle();
 
       expect(find.text('هيكا'), findsOneWidget);
     });
 
     testWidgets('should lay out right-to-left when app starts', (tester) async {
-      await tester.pumpWidget(const App());
+      await tester.pumpWidget(const App(flavor: Flavor.prod));
       await tester.pumpAndSettle();
 
       final context = tester.element(find.byType(Scaffold));
diff --git a/test/core/dev/design_gallery/design_gallery_page_test.dart b/test/core/dev/design_gallery/design_gallery_page_test.dart
new file mode 100644
index 0000000..b2370be
--- /dev/null
+++ b/test/core/dev/design_gallery/design_gallery_page_test.dart
@@ -0,0 +1,42 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/dev/design_gallery/design_gallery_page.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+
+void main() {
+  group('DesignGalleryPage', () {
+    testWidgets(
+      'should render every section without overflow when width is 360 and font scale is 130%',
+      (tester) async {
+        // Arrange: smallest supported width, largest supported font scale
+        tester.view.physicalSize = const Size(360, 2400);
+        tester.view.devicePixelRatio = 1;
+        addTearDown(tester.view.reset);
+
+        // Act
+        await tester.pumpWidget(
+          MaterialApp(
+            theme: HikaTheme.light(),
+            home: const MediaQuery(
+              data: MediaQueryData(
+                size: Size(360, 2400),
+                textScaler: TextScaler.linear(1.3),
+              ),
+              child: Directionality(
+                textDirection: TextDirection.rtl,
+                child: DesignGalleryPage(),
+              ),
+            ),
+          ),
+        );
+
+        // The list is lazy: scroll to the last section so all get laid out.
+        await tester.scrollUntilVisible(find.text('Shadows'), 500);
+
+        // Assert: an overflow is reported as an exception
+        expect(tester.takeException(), isNull);
+        expect(find.text('Shadows'), findsOneWidget);
+      },
+    );
+  });
+}
diff --git a/test/core/router/app_router_test.dart b/test/core/router/app_router_test.dart
index 33092e4..e7200a4 100644
--- a/test/core/router/app_router_test.dart
+++ b/test/core/router/app_router_test.dart
@@ -1,35 +1,37 @@
 import 'package:flutter/material.dart';
 import 'package:flutter_test/flutter_test.dart';
 import 'package:go_router/go_router.dart';
+import 'package:hika_app/core/config/flavor.dart';
+import 'package:hika_app/core/dev/design_gallery/design_gallery_page.dart';
 import 'package:hika_app/core/l10n/generated/app_localizations.dart';
 import 'package:hika_app/core/router/app_router.dart';
+import 'package:hika_app/core/router/app_routes.dart';
 import 'package:hika_app/core/router/not_found_page.dart';
 import 'package:hika_app/core/router/placeholder_page.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
 
 void main() {
-  late GoRouter router;
-
-  setUp(() => router = createRouter());
-
-  tearDown(() => router.dispose());
-
-  Future<void> pumpRouter(WidgetTester tester) async {
+  Future<GoRouter> pumpRouter(WidgetTester tester, Flavor flavor) async {
+    final router = createRouter(flavor: flavor);
+    addTearDown(router.dispose);
     await tester.pumpWidget(
       MaterialApp.router(
         locale: const Locale('ar'),
         localizationsDelegates: AppLocalizations.localizationsDelegates,
         supportedLocales: AppLocalizations.supportedLocales,
+        theme: HikaTheme.light(),
         routerConfig: router,
       ),
     );
     await tester.pumpAndSettle();
+    return router;
   }
 
   group('createRouter', () {
-    testWidgets('should show placeholder page when location is home', (
+    testWidgets('should show placeholder page when flavor is prod', (
       tester,
     ) async {
-      await pumpRouter(tester);
+      await pumpRouter(tester, Flavor.prod);
 
       expect(find.byType(PlaceholderPage), findsOneWidget);
     });
@@ -37,7 +39,7 @@ void main() {
     testWidgets('should show not-found page when location is unknown', (
       tester,
     ) async {
-      await pumpRouter(tester);
+      final router = await pumpRouter(tester, Flavor.prod);
 
       router.go('/nope');
       await tester.pumpAndSettle();
@@ -45,5 +47,26 @@ void main() {
       expect(find.byType(NotFoundPage), findsOneWidget);
       expect(find.text('الصفحة غير موجودة'), findsOneWidget);
     });
+
+    testWidgets('should open design gallery when flavor is dev', (
+      tester,
+    ) async {
+      await pumpRouter(tester, Flavor.dev);
+
+      expect(find.byType(DesignGalleryPage), findsOneWidget);
+    });
+
+    testWidgets(
+      'should show not-found page when gallery path is opened in prod',
+      (tester) async {
+        final router = await pumpRouter(tester, Flavor.prod);
+
+        router.go(AppRoutes.devGallery);
+        await tester.pumpAndSettle();
+
+        expect(find.byType(NotFoundPage), findsOneWidget);
+        expect(find.byType(DesignGalleryPage), findsNothing);
+      },
+    );
   });
 }
````

### 8ff09b0 — fix(design-system): address tokens review nits (only this task's files)

````diff
diff --git a/lib/core/dev/design_gallery/token_sections.dart b/lib/core/dev/design_gallery/token_sections.dart
index eb1c8f1..f8d4526 100644
--- a/lib/core/dev/design_gallery/token_sections.dart
+++ b/lib/core/dev/design_gallery/token_sections.dart
@@ -70,11 +70,13 @@ class _Swatch extends StatelessWidget {
 
   @override
   Widget build(BuildContext context) {
-    final hex = color
+    final argb = color
         .toARGB32()
         .toRadixString(16)
         .toUpperCase()
         .padLeft(8, '0');
+    // Same format as M1-Colors: 6 digits, alpha only when not opaque.
+    final hex = argb.startsWith('FF') ? argb.substring(2) : argb;
     return Padding(
       padding: const EdgeInsets.only(bottom: HikaSpacing.sm),
       child: Row(
diff --git a/test/core/dev/design_gallery/design_gallery_page_test.dart b/test/core/dev/design_gallery/design_gallery_page_test.dart
index b2370be..fe1df03 100644
--- a/test/core/dev/design_gallery/design_gallery_page_test.dart
+++ b/test/core/dev/design_gallery/design_gallery_page_test.dart
@@ -5,38 +5,45 @@ import 'package:hika_app/core/theme/hika_theme.dart';
 
 void main() {
   group('DesignGalleryPage', () {
-    testWidgets(
-      'should render every section without overflow when width is 360 and font scale is 130%',
-      (tester) async {
-        // Arrange: smallest supported width, largest supported font scale
-        tester.view.physicalSize = const Size(360, 2400);
-        tester.view.devicePixelRatio = 1;
-        addTearDown(tester.view.reset);
+    const sections = ['Colors', 'Type', 'Spacing', 'Radii', 'Shadows'];
 
-        // Act
-        await tester.pumpWidget(
-          MaterialApp(
-            theme: HikaTheme.light(),
-            home: const MediaQuery(
-              data: MediaQueryData(
-                size: Size(360, 2400),
-                textScaler: TextScaler.linear(1.3),
-              ),
-              child: Directionality(
-                textDirection: TextDirection.rtl,
-                child: DesignGalleryPage(),
+    // Smallest and largest supported widths, at the largest supported font scale.
+    for (final width in [360.0, 430.0]) {
+      testWidgets(
+        'should render every section without overflow when width is ${width.toInt()} and font scale is 130%',
+        (tester) async {
+          // Arrange
+          final size = Size(width, 800);
+          tester.view.physicalSize = size;
+          tester.view.devicePixelRatio = 1;
+          addTearDown(tester.view.reset);
+
+          // Act
+          await tester.pumpWidget(
+            MaterialApp(
+              theme: HikaTheme.light(),
+              home: MediaQuery(
+                data: MediaQueryData(
+                  size: size,
+                  textScaler: const TextScaler.linear(1.3),
+                ),
+                child: const Directionality(
+                  textDirection: TextDirection.rtl,
+                  child: DesignGalleryPage(),
+                ),
               ),
             ),
-          ),
-        );
-
-        // The list is lazy: scroll to the last section so all get laid out.
-        await tester.scrollUntilVisible(find.text('Shadows'), 500);
+          );
 
-        // Assert: an overflow is reported as an exception
-        expect(tester.takeException(), isNull);
-        expect(find.text('Shadows'), findsOneWidget);
-      },
-    );
+          // Assert: the list is lazy, so scroll to each section in turn.
+          // A missing section fails the find; an overflow is reported as an exception.
+          for (final title in sections) {
+            await tester.scrollUntilVisible(find.text(title), 300);
+            expect(find.text(title), findsOneWidget);
+            expect(tester.takeException(), isNull, reason: title);
+          }
+        },
+      );
+    }
   });
 }
````
