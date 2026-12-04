# app_shell-03-03 — Navigation pattern

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Need a documented routing convention: `go` for tab switches, `push` for detail pages (so back button works)
- Known issue "context.go pages have no back" — `push` is the fix for detail pages

## Assumptions
- The `/detail` sub-route under home is a placeholder until real feature detail routes are added in E3+
- `HikaAppBar` already implements the correct back-button logic (`ModalRoute.canPop` + `maybePop`) — no change needed there

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Add `/detail` sub-route under home branch to enable push tests | Test push with a sibling branch route (e.g., push `/menu` from `/`) | Sibling branches in `StatefulShellRoute` don't create a poppable stack entry — a true sub-route is needed | Adds a placeholder route that E3+ will replace with real detail routes |
| `unawaited(router.push(...))` in tests | `await router.push(...)` | `router.push` resolves when the pushed page is popped; awaiting it would block the test before assertions | Lint warning suppressed intentionally |

## Thinking steps
1. Comment block at top of `app_router.dart` was already in place from task 03-02 — only tests were missing
2. `ModalRoute.canPop` returns `true` when there is a page below on the same `Navigator` — requires a real sub-route, not a sibling branch
3. Added `/detail` as a child of the home `GoRoute` — full path becomes `/detail`
4. `router.push('/detail')` pushes `/detail` onto the home branch's navigator; `HikaAppBar` on the resulting page sees `canPop = true`
5. Back tap calls `Navigator.of(context).maybePop()` → pops the detail page → router path returns to `/`

## Files
- `lib/core/router/app_router.dart` — added `/detail` sub-route under home branch + existing nav-pattern comment
- `test/core/router/app_router_test.dart` — 2 new tests for push navigation + back button

## Principles & patterns
- **Navigator ownership** — each `StatefulShellBranch` has its own `Navigator`; sub-routes push onto that navigator, sibling branches do not — overkill to explain unless someone asks why push of a sibling doesn't add a back button
- **ModalRoute.canPop** — the route checks its own modal route, not the navigator; a sheet on top of the first page does not add a spurious back button

## Tests
- `should show back button when page is pushed` — proves `ModalRoute.canPop` is `true` after `push('/detail')`, so `HikaAppBar` renders the back icon
- `should pop pushed page when back is tapped` — proves tapping «رجوع» calls `maybePop` and the router returns to `/`

## Quiz
1. ليه `router.push('/menu')` من `/` مش بيخلي الـ back button يظهر في صفحة الـ menu، لكن `router.push('/detail')` بيخليه يظهر في صفحة الـ detail؟
2. لو استخدمنا `await router.push('/detail')` بدل `unawaited(...)` في الـ test، إيه اللي هيحصل؟
3. `ModalRoute.of(context)?.canPop` بتعمل إيه بالظبط؟ وإيه الفرق بين `canPop` على الـ `ModalRoute` وعلى الـ `Navigator`؟

## Diff

````diff
diff --git a/lib/core/router/app_router.dart b/lib/core/router/app_router.dart
index c20df24..1d5214d 100644
--- a/lib/core/router/app_router.dart
+++ b/lib/core/router/app_router.dart
@@ -29,6 +29,16 @@ GoRouter createRouter({required Flavor flavor}) {
                 builder: (context, state) => PlaceholderTabPage(
                   title: AppLocalizations.of(context).navHome,
                 ),
+                routes: [
+                  // Placeholder detail route — real feature sub-routes added in E3+.
+                  // Demonstrates the push pattern: context.push('/detail') shows back button.
+                  GoRoute(
+                    path: 'detail',
+                    builder: (context, state) => PlaceholderTabPage(
+                      title: AppLocalizations.of(context).navHome,
+                    ),
+                  ),
+                ],
               ),
             ],
           ),
diff --git a/test/core/router/app_router_test.dart b/test/core/router/app_router_test.dart
index fe18eb7..28b8cc1 100644
--- a/test/core/router/app_router_test.dart
+++ b/test/core/router/app_router_test.dart
@@ -1,3 +1,5 @@
+import 'dart:async';
+
 import 'package:flutter/material.dart';
 import 'package:flutter_bloc/flutter_bloc.dart';
 import 'package:flutter_test/flutter_test.dart';
@@ -110,5 +112,28 @@ void main() {
         expect(find.byType(DesignGalleryPage), findsNothing);
       },
     );
+
+    testWidgets('should show back button when page is pushed', (tester) async {
+      final router = await pumpRouter(tester, Flavor.prod);
+
+      unawaited(router.push('/detail'));
+      await tester.pumpAndSettle();
+
+      // HikaAppBar shows the back button when ModalRoute.canPop is true.
+      expect(find.bySemanticsLabel('رجوع'), findsOneWidget);
+    });
+
+    testWidgets('should pop pushed page when back is tapped', (tester) async {
+      final router = await pumpRouter(tester, Flavor.prod);
+
+      unawaited(router.push('/detail'));
+      await tester.pumpAndSettle();
+
+      await tester.tap(find.bySemanticsLabel('رجوع'));
+      await tester.pumpAndSettle();
+
+      expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
+      expect(find.bySemanticsLabel('رجوع'), findsNothing);
+    });
   });
 }
````
