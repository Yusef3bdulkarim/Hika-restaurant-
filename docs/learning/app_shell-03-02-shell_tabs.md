# app_shell-03-02 — StatefulShellRoute + ShellPage

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- The app had a single placeholder page at `/`. This task replaces it with a 5-tab shell using `StatefulShellRoute`, wires `HikaBottomNav` + `OfflineBar`, and adds placeholders for each tab.

## Assumptions
- None beyond the plan. The `ConnectivityBloc` is already in the widget tree (wired in task 02-01).

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `StatefulShellRoute.indexedStack` | `StatefulShellRoute` with custom navigator | `indexedStack` keeps all 5 tab navigators alive in a single `IndexedStack` — switching tabs preserves scroll and state | All 5 navigators are mounted even when hidden (memory) |
| `ShellPage` reads `ConnectivityBloc` from context | Pass state as param | Bloc is already in the tree; no prop drilling needed | `ShellPage` has an implicit dependency on `ConnectivityBloc` being above it |
| `OfflineBar` above `HikaBottomNav` (D4-a) | Inside each tab's scaffold | One widget at shell level vs duplicating it in every screen; design spec says it sits between content and nav | — |
| `l10n.navHome` etc. as `PlaceholderTabPage` title | Hardcoded string | ARB key already exists; placeholder will be removed in E3+ | — |
| Tab switch via `shell.goBranch` | `context.go(path)` | `goBranch` is the correct go_router API for `StatefulShellRoute` — it switches the active branch without pushing a new route | — |
| `initialLocation: index == shell.currentIndex` on `goBranch` | Always false | Tapping the already-active tab resets its navigator to the branch's initial route — expected UX | — |

## Thinking steps
1. Add all route paths/names to `AppRoutes` (5 tabs + 4 gate routes for task 04).
2. Rewrite `createRouter` with `StatefulShellRoute.indexedStack` + 5 `StatefulShellBranch`es. Dev gallery stays as a top-level `GoRoute` outside the shell.
3. Create `ShellPage` — `Scaffold` with a `Column`: `Expanded(shell)` → conditional `OfflineBar` via `BlocBuilder` → `HikaBottomNav`.
4. Create `PlaceholderTabPage` — minimal `Scaffold` with `HikaAppBar` + centered title.
5. Add go-home button to `NotFoundPage` using `HikaButton.secondary` + `context.go(AppRoutes.home)`.
6. Add `notFoundGoHome` ARB key; run `flutter gen-l10n`.
7. Update `app_test.dart` — `PlaceholderPage` is gone, now `ShellPage` + multiple `Scaffold`s → use `.first` or find `ShellPage` directly.
8. Write 3 new test files; rewrite `app_router_test.dart`.

## Files
- `lib/core/router/app_routes.dart` — route paths + names for all 5 tabs and the 4 gate routes (task 04)
- `lib/core/router/app_router.dart` — `StatefulShellRoute.indexedStack`, 5 branches, gallery outside shell
- `lib/core/router/shell_page.dart` — root shell widget: tab body + `OfflineBar` + `HikaBottomNav`
- `lib/core/router/placeholder_tab_page.dart` — temporary per-tab scaffold (removed in E3+)
- `lib/core/router/not_found_page.dart` — added go-home `HikaButton.secondary`
- `lib/core/l10n/app_ar.arb` — `notFoundGoHome` ARB key
- `test/core/router/app_router_test.dart` — rewrote for new 5-tab router
- `test/core/router/shell_page_test.dart` — OfflineBar show/hide, tab switch
- `test/core/router/not_found_page_test.dart` — go-home navigation

## Principles & patterns
- **StatefulShellRoute** — go_router's way to keep multiple navigators alive simultaneously (tab pattern). Overkill for a single linear flow with no tabs.
- **Shell pattern** — Chrome (nav, bars, global UI) lives in one parent widget; children are pure content. Overkill when there's only one screen.
- **BlocBuilder with buildWhen** — rebuilds only when the state *changes*, not on every parent rebuild. Overkill when the state never changes fast.

## Tests
- `should show home tab when navigating to /` — proves the shell and home branch render on the initial route
- `should show menu tab when navigating to /menu` — proves branch routing works
- `should keep home state when switching to menu and back` — proves `IndexedStack` keeps the home branch alive
- `should show dev gallery in dev flavor` — proves the gallery route is reachable from dev
- `should show not-found page when path is invalid` — proves the error builder fires
- `should show not-found page when gallery path is opened in prod` — proves dev-only guard
- `should hide / show OfflineBar` — proves the BlocBuilder wires correctly to `ConnectivityBloc`
- `should highlight correct tab when switching tabs` — proves `goBranch` changes the route path
- `should navigate home when go-home button tapped` — proves NotFoundPage go-home button

## Quiz
1. `StatefulShellRoute.indexedStack` vs a plain `GoRoute` with a `Scaffold` + `IndexedStack` you manage yourself — what does go_router give you for free with the first option?
2. Why does `goBranch(index, initialLocation: index == shell.currentIndex)` pass `true` only when the tapped tab is already active?
3. The `BlocBuilder` in `ShellPage` has `buildWhen: (prev, curr) => prev != curr`. Connectivity states use `Equatable`. What does this prevent?
4. Why does the `OfflineBar` sit between the tab content and `HikaBottomNav` instead of above the app bar?
5. The `PlaceholderTabPage` will be replaced feature by feature in E3+. What is the advantage of making it a separate named class over inlining the `Scaffold` directly in each `GoRoute` builder?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Backfilled from commit(s): TBD -->

````diff
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index 0e70a1d..61ea491 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -221,5 +221,9 @@
   "offlineTitle": "لا يوجد اتصال بالإنترنت",
   "@offlineTitle": {
     "description": "Title of the full-screen offline state (no saved data)."
+  },
+  "notFoundGoHome": "العودة للرئيسية",
+  "@notFoundGoHome": {
+    "description": "Button on the 404 page that navigates back to the home tab."
   }
 }
diff --git a/lib/core/router/app_router.dart b/lib/core/router/app_router.dart
index f6feb54..c20df24 100644
--- a/lib/core/router/app_router.dart
+++ b/lib/core/router/app_router.dart
@@ -1,22 +1,82 @@
+// go = shell tab switch (context.go / context.goNamed)
+// push = detail pages opened on top of a tab (context.push — back button works)
+// goNamed = preferred for named shell-level destinations
+
 import 'package:go_router/go_router.dart';
 
 import '../config/flavor.dart';
 import '../dev/design_gallery/design_gallery_page.dart';
+import '../l10n/generated/app_localizations.dart';
 import 'app_routes.dart';
 import 'not_found_page.dart';
-import 'placeholder_page.dart';
+import 'placeholder_tab_page.dart';
+import 'shell_page.dart';
 
-/// Called once by `App`, which owns and disposes the router.
-/// Dev opens on the design gallery until E2 adds the splash; prod has no gallery route.
+/// Called once by `App`, which owns and disposes the router.
 GoRouter createRouter({required Flavor flavor}) {
   final isDev = flavor == Flavor.dev;
   return GoRouter(
-    initialLocation: isDev ? AppRoutes.devGallery : AppRoutes.home,
+    initialLocation: AppRoutes.home,
     routes: [
-      GoRoute(
-        path: AppRoutes.home,
-        name: AppRoutes.homeName,
-        builder: (context, state) => const PlaceholderPage(),
+      StatefulShellRoute.indexedStack(
+        builder: (context, state, shell) => ShellPage(shell: shell),
+        branches: [
+          StatefulShellBranch(routes: [GoRoute(path: AppRoutes.home, name: AppRoutes.homeName, builder: (context, state) => PlaceholderTabPage(title: AppLocalizations.of(context).navHome))]),
+          StatefulShellBranch(routes: [GoRoute(path: AppRoutes.menu, name: AppRoutes.menuName, builder: (context, state) => PlaceholderTabPage(title: AppLocalizations.of(context).navMenu))]),
+          StatefulShellBranch(routes: [GoRoute(path: AppRoutes.cart, name: AppRoutes.cartName, builder: (context, state) => PlaceholderTabPage(title: AppLocalizations.of(context).navCart))]),
+          StatefulShellBranch(routes: [GoRoute(path: AppRoutes.orders, name: AppRoutes.ordersName, builder: (context, state) => PlaceholderTabPage(title: AppLocalizations.of(context).navOrders))]),
+          StatefulShellBranch(routes: [GoRoute(path: AppRoutes.account, name: AppRoutes.accountName, builder: (context, state) => PlaceholderTabPage(title: AppLocalizations.of(context).navAccount))]),
+        ],
       ),
       if (isDev)
         GoRoute(
diff --git a/lib/core/router/app_routes.dart b/lib/core/router/app_routes.dart
index 87ea07b..7f9faa3 100644
--- a/lib/core/router/app_routes.dart
+++ b/lib/core/router/app_routes.dart
@@ -3,6 +3,31 @@ abstract final class AppRoutes {
   static const home = '/';
   static const homeName = 'home';
 
+  static const menu = '/menu';
+  static const menuName = 'menu';
+
+  static const cart = '/cart';
+  static const cartName = 'cart';
+
+  static const orders = '/orders';
+  static const ordersName = 'orders';
+
+  static const account = '/account';
+  static const accountName = 'account';
+
+  static const splash = '/splash';
+  static const splashName = 'splash';
+
+  static const welcome = '/welcome';
+  static const welcomeName = 'welcome';
+
+  static const forceUpdate = '/force-update';
+  static const forceUpdateName = 'forceUpdate';
+
+  static const maintenance = '/maintenance';
+  static const maintenanceName = 'maintenance';
+
   static const devGallery = '/dev/gallery';
   static const devGalleryName = 'devGallery';
 }
diff --git a/lib/core/router/not_found_page.dart b/lib/core/router/not_found_page.dart
index 8516271..d3a2c18 100644
--- a/lib/core/router/not_found_page.dart
+++ b/lib/core/router/not_found_page.dart
@@ -1,14 +1,32 @@
 import 'package:flutter/material.dart';
+import 'package:go_router/go_router.dart';
 
 import '../l10n/generated/app_localizations.dart';
+import '../widgets/hika_button.dart';
+import 'app_routes.dart';
 
 class NotFoundPage extends StatelessWidget {
   const NotFoundPage({super.key});
 
   @override
   Widget build(BuildContext context) {
+    final l10n = AppLocalizations.of(context);
     return Scaffold(
-      body: Center(child: Text(AppLocalizations.of(context).routeNotFound)),
+      body: Center(
+        child: Column(
+          mainAxisSize: MainAxisSize.min,
+          children: [
+            Text(l10n.routeNotFound),
+            const SizedBox(height: 16),
+            IntrinsicWidth(
+              child: HikaButton.secondary(
+                label: l10n.notFoundGoHome,
+                onPressed: () => context.go(AppRoutes.home),
+              ),
+            ),
+          ],
+        ),
+      ),
     );
   }
 }
diff --git a/lib/core/router/placeholder_tab_page.dart b/lib/core/router/placeholder_tab_page.dart
new file mode 100644
index 0000000..16cdc61
--- /dev/null
+++ b/lib/core/router/placeholder_tab_page.dart
@@ -0,0 +1,18 @@
+import 'package:flutter/material.dart';
+
+import '../widgets/hika_app_bar.dart';
+
+/// Temporary page used by each shell tab until the real feature is built (E3+).
+class PlaceholderTabPage extends StatelessWidget {
+  const PlaceholderTabPage({required this.title, super.key});
+
+  final String title;
+
+  @override
+  Widget build(BuildContext context) {
+    return Scaffold(
+      appBar: HikaAppBar(title: title),
+      body: Center(child: Text(title)),
+    );
+  }
+}
diff --git a/lib/core/router/shell_page.dart b/lib/core/router/shell_page.dart
new file mode 100644
index 0000000..de2e533
--- /dev/null
+++ b/lib/core/router/shell_page.dart
@@ -0,0 +1,49 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_bloc/flutter_bloc.dart';
+import 'package:go_router/go_router.dart';
+
+import '../../features/connectivity/presentation/bloc/connectivity_bloc.dart';
+import '../l10n/generated/app_localizations.dart';
+import '../widgets/hika_bottom_nav.dart';
+import '../widgets/offline_bar.dart';
+
+class ShellPage extends StatelessWidget {
+  const ShellPage({required this.shell, super.key});
+
+  final StatefulNavigationShell shell;
+
+  @override
+  Widget build(BuildContext context) {
+    return Scaffold(
+      body: Column(
+        children: [
+          Expanded(child: shell),
+          BlocBuilder<ConnectivityBloc, ConnectivityState>(
+            buildWhen: (prev, curr) => prev != curr,
+            builder: (context, state) {
+              if (state is ConnectivityOffline) {
+                return OfflineBar(
+                  message: AppLocalizations.of(context).offlineTitle,
+                );
+              }
+              return const SizedBox.shrink();
+            },
+          ),
+          HikaBottomNav(
+            currentTab: HikaNavTab.values[shell.currentIndex],
+            onTap: (tab) {
+              final index = HikaNavTab.values.indexOf(tab);
+              shell.goBranch(
+                index,
+                initialLocation: index == shell.currentIndex,
+              );
+            },
+          ),
+        ],
+      ),
+    );
+  }
+}
diff --git a/test/app_test.dart b/test/app_test.dart
index d82726c..2345b30 100644
--- a/test/app_test.dart
+++ b/test/app_test.dart
@@ -4,7 +4,7 @@ import 'package:flutter_test/flutter_test.dart';
 import 'package:hika_app/app.dart';
 import 'package:hika_app/core/config/flavor.dart';
 import 'package:hika_app/core/di/injection.dart';
-import 'package:hika_app/core/router/placeholder_page.dart';
+import 'package:hika_app/core/router/shell_page.dart';
 import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
 import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
 import 'package:mocktail/mocktail.dart';
@@ -47,13 +47,10 @@ void main() {
     tearDown(() => sl.reset());
 
-    testWidgets('should start on placeholder page when app starts', ...
-      expect(find.byType(PlaceholderPage), findsOneWidget);
+    testWidgets('should start on shell page when app starts', ...
+      expect(find.byType(ShellPage), findsOneWidget);
 
-    testWidgets('should render Arabic app title when app starts', ...
-      expect(find.text('هيكا'), findsOneWidget);
+    testWidgets('should show home tab on start', ...
+      expect(find.text('الرئيسية'), findsWidgets);
 
-      final context = tester.element(find.byType(Scaffold));
+      final context = tester.element(find.byType(Scaffold).first);
       expect(Directionality.of(context), TextDirection.rtl);

-      final context = tester.element(find.byType(Scaffold));
+      final context = tester.element(find.byType(ShellPage));
       expect(context.read<AppConfigBloc>(), isA<AppConfigBloc>());

-      final context = tester.element(find.byType(Scaffold));
+      final context = tester.element(find.byType(Scaffold).first);
       final scaler = MediaQuery.textScalerOf(context);
````
