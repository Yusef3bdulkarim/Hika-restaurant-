# foundation-05-01 — Router config

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- The app needs declarative routing (deep links from push, guards for guest/session, 5-tab shell later). Routes must be defined in one place and reachable by name, with a safe screen for unknown links.

## Assumptions
- `go_router` 18.1.4 (latest stable at `flutter pub add`).
- `app.dart` still has its own inline placeholder until task 02 wires the router — short-lived duplication between the two tasks.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `go_router` | Navigator 2.0 by hand, `auto_route` (codegen) | Architecture decision; official package; guards via `redirect`; `StatefulShellRoute` for tabs; no codegen | — |
| `createRouter()` factory | Global `final appRouter = GoRouter(...)` | Each test gets a fresh router (no leaked location between tests); `App` controls lifetime and `dispose` | Caller must dispose |
| `AppRoutes` with `abstract final class` + `static const` | Strings in each screen; enum | One source of paths/names; `abstract final` = cannot be instantiated or extended | — |
| Navigate by **name** | Navigate by path | Paths can change (e.g. `/menu/:id`) without touching callers | Two constants per route |
| `errorBuilder` → `NotFoundPage` (l10n text) | Default go_router error screen | Default shows an English technical message; broken deep links must show Arabic UI | — |
| Placeholder moved to `core/router/` | Keep in `app.dart` | Router needs a widget to build; temporary until E2 splash | — |

## Thinking steps
1. Add package → define constants → define the router as a function.
2. Unknown route must never show technical text → `errorBuilder` + l10n key.
3. Test with a real `MaterialApp.router` + l10n delegates; navigate with `router.go('/nope')`.
4. Dispose router in `tearDown` (it is a `ChangeNotifier`).

## Files
- `lib/core/router/app_routes.dart` — paths + names.
- `lib/core/router/app_router.dart` — `createRouter()`.
- `lib/core/router/placeholder_page.dart` — temporary start screen.
- `lib/core/router/not_found_page.dart` — unknown route screen.
- `lib/core/l10n/app_ar.arb` (+ generated) — `routeNotFound`.
- `test/core/router/app_router_test.dart` — 2 widget tests.
- `pubspec.yaml` / `.lock` — `go_router`.

## Principles & patterns
- **Declarative routing** — the URL describes the screen; enables deep links — overkill for a 2-screen app with no links.
- **Factory function for stateful objects** — fresh instance per owner/test.
- **No technical text in UI** — even error routes are localized.

## Tests
- `should show placeholder page when location is home` — default start location works.
- `should show not-found page when location is unknown` — broken deep link shows the Arabic not-found page (type + text).

## Quiz
1. Why a `createRouter()` function instead of a global router variable?
2. What is the benefit of `goNamed` over `go('/path')`?
3. What would a user see on a broken deep link without `errorBuilder`?
4. Why must the router be disposed?
5. What does `abstract final class` prevent?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Backfilled from commit(s): 7ea4366 5e131ed. -->

### 7ea4366 — feat(router): add go_router config with not-found page

````diff
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index 3c1b661..1a9fdd9 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -3,5 +3,9 @@
   "appTitle": "هيكا",
   "@appTitle": {
     "description": "App name shown in the OS task switcher and the placeholder screen"
+  },
+  "routeNotFound": "الصفحة غير موجودة",
+  "@routeNotFound": {
+    "description": "Shown when the app is opened on an unknown route (e.g. a broken deep link)"
   }
 }
diff --git a/lib/core/router/app_router.dart b/lib/core/router/app_router.dart
new file mode 100644
index 0000000..c1fad5f
--- /dev/null
+++ b/lib/core/router/app_router.dart
@@ -0,0 +1,18 @@
+import 'package:go_router/go_router.dart';
+
+import 'app_routes.dart';
+import 'not_found_page.dart';
+import 'placeholder_page.dart';
+
+/// Called once by `App`, which owns and disposes the router.
+GoRouter createRouter() => GoRouter(
+  initialLocation: AppRoutes.home,
+  routes: [
+    GoRoute(
+      path: AppRoutes.home,
+      name: AppRoutes.homeName,
+      builder: (context, state) => const PlaceholderPage(),
+    ),
+  ],
+  errorBuilder: (context, state) => const NotFoundPage(),
+);
diff --git a/lib/core/router/app_routes.dart b/lib/core/router/app_routes.dart
new file mode 100644
index 0000000..402b40e
--- /dev/null
+++ b/lib/core/router/app_routes.dart
@@ -0,0 +1,5 @@
+/// Route paths and names. Navigate by name: `context.goNamed(AppRoutes.homeName)`.
+abstract final class AppRoutes {
+  static const home = '/';
+  static const homeName = 'home';
+}
diff --git a/lib/core/router/not_found_page.dart b/lib/core/router/not_found_page.dart
new file mode 100644
index 0000000..8516271
--- /dev/null
+++ b/lib/core/router/not_found_page.dart
@@ -0,0 +1,14 @@
+import 'package:flutter/material.dart';
+
+import '../l10n/generated/app_localizations.dart';
+
+class NotFoundPage extends StatelessWidget {
+  const NotFoundPage({super.key});
+
+  @override
+  Widget build(BuildContext context) {
+    return Scaffold(
+      body: Center(child: Text(AppLocalizations.of(context).routeNotFound)),
+    );
+  }
+}
diff --git a/lib/core/router/placeholder_page.dart b/lib/core/router/placeholder_page.dart
new file mode 100644
index 0000000..b00fb4f
--- /dev/null
+++ b/lib/core/router/placeholder_page.dart
@@ -0,0 +1,15 @@
+import 'package:flutter/material.dart';
+
+import '../l10n/generated/app_localizations.dart';
+
+/// Temporary start screen until E2 adds splash and the tab shell.
+class PlaceholderPage extends StatelessWidget {
+  const PlaceholderPage({super.key});
+
+  @override
+  Widget build(BuildContext context) {
+    return Scaffold(
+      body: Center(child: Text(AppLocalizations.of(context).appTitle)),
+    );
+  }
+}
diff --git a/pubspec.yaml b/pubspec.yaml
index 4537c5c..cd71541 100644
--- a/pubspec.yaml
+++ b/pubspec.yaml
@@ -41,6 +41,7 @@ dependencies:
   shared_preferences: ^2.5.6
   get_it: ^9.3.0
   firebase_core: ^5.2.0
+  go_router: ^18.1.4
 
 dev_dependencies:
   flutter_test:
diff --git a/test/core/router/app_router_test.dart b/test/core/router/app_router_test.dart
new file mode 100644
index 0000000..33092e4
--- /dev/null
+++ b/test/core/router/app_router_test.dart
@@ -0,0 +1,49 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:go_router/go_router.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/router/app_router.dart';
+import 'package:hika_app/core/router/not_found_page.dart';
+import 'package:hika_app/core/router/placeholder_page.dart';
+
+void main() {
+  late GoRouter router;
+
+  setUp(() => router = createRouter());
+
+  tearDown(() => router.dispose());
+
+  Future<void> pumpRouter(WidgetTester tester) async {
+    await tester.pumpWidget(
+      MaterialApp.router(
+        locale: const Locale('ar'),
+        localizationsDelegates: AppLocalizations.localizationsDelegates,
+        supportedLocales: AppLocalizations.supportedLocales,
+        routerConfig: router,
+      ),
+    );
+    await tester.pumpAndSettle();
+  }
+
+  group('createRouter', () {
+    testWidgets('should show placeholder page when location is home', (
+      tester,
+    ) async {
+      await pumpRouter(tester);
+
+      expect(find.byType(PlaceholderPage), findsOneWidget);
+    });
+
+    testWidgets('should show not-found page when location is unknown', (
+      tester,
+    ) async {
+      await pumpRouter(tester);
+
+      router.go('/nope');
+      await tester.pumpAndSettle();
+
+      expect(find.byType(NotFoundPage), findsOneWidget);
+      expect(find.text('الصفحة غير موجودة'), findsOneWidget);
+    });
+  });
+}
````

Generated / asset files (not shown):

```text
 pubspec.lock | 34 +++++++++++++++++++++++++++++++++-
 1 file changed, 33 insertions(+), 1 deletion(-)
```

### 5e131ed — fix(router): pin Flutter SDK floor and log review follow-ups (only this task's files)

````diff
diff --git a/pubspec.yaml b/pubspec.yaml
index cd71541..26c6e47 100644
--- a/pubspec.yaml
+++ b/pubspec.yaml
@@ -20,6 +20,7 @@ version: 1.0.0+1
 
 environment:
   sdk: ^3.13.5
+  flutter: ">=3.47.0" # go_router 18 needs it; local toolchain = 3.47.7
 
 # Dependencies specify other packages that your package needs in order to work.
 # To automatically upgrade your package dependencies to the latest versions
````
