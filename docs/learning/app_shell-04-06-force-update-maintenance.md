# app_shell-04-06 — Force update + maintenance screens

## Problem
- SplashBloc already navigates to `/force-update` and `/maintenance` but those routes had no pages behind them. Task adds the two dead-end/retry screens.

## Assumptions
- `forceUpdateButton` calls `onPressed: () {}` — store URL is not known yet, placeholder until store listing exists. No `url_launcher` added (not needed for a no-op).
- `maintenanceReturnTime` from `AppConfig` is a pre-formatted string from the backend; we wrap it with the ARB key `maintenanceReturnTime` which provides the label prefix "متوقع العودة {time}".
- `MaintenancePage` reads from `AppConfigBloc` via `BlocBuilder` — the Bloc is a global `lazySingleton` already in the widget tree. No need to pass data through the route.
- Retry on maintenance navigates with `context.go(AppRoutes.splash)` (not `pop`) because splash was entered with `go`, leaving nothing to pop to.
- Skipped `maintenanceRetry` ARB key (plan listed it) — `retry: "إعادة المحاولة"` already exists and covers the same text; adding a duplicate would violate the smallest-change rule.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `PopScope(canPop: false)` on ForceUpdatePage | No PopScope (rely on no back route in GoRouter) | GoRouter still allows `Navigator.pop` from the OS back gesture; `PopScope` is the explicit, correct way to block it | Slightly more widget nesting |
| Read AppConfig from `AppConfigBloc` via `BlocBuilder` in MaintenancePage | Pass config via GoRouter `extra` from splash | Bloc is already global — no route parameter needed; cleaner than passing data through navigation | Maintenance page is now coupled to AppConfigBloc |
| `IntrinsicWidth` on the primary buttons | `SizedBox.expand` / fills width | Same pattern as `ErrorFullScreen` / `OfflineFullScreen`; buttons on these screens should hug their label, not stretch | Button text must be short or it clips on small screens |

## Thinking steps
1. ForceUpdatePage needs: illustration (`appUpdate`) + title + message + update button — no back (dead end).
2. `PopScope(canPop: false)` is the correct Flutter mechanism for a dead-end screen.
3. MaintenancePage needs: illustration (`maintenance`) + title + optional message + optional return time + retry + call link.
4. Data comes from `AppConfigBloc` state — already in tree, `BlocBuilder` is the idiomatic read.
5. `retry` ARB key already exists; reuse it for the retry button.
6. Add routes to `app_router.dart` — both are simple `GoRoute`s outside the shell with no Bloc wrapping.
7. Add 6 ARB keys; run `flutter gen-l10n`.

## Files
- `lib/features/app_config/presentation/pages/force_update_page.dart` — dead-end screen: illustration, title, message, update button, `PopScope(canPop: false)`
- `lib/features/app_config/presentation/pages/maintenance_page.dart` — retry screen: reads `AppConfigBloc`, shows optional message + return time, retry → splash, call link
- `lib/core/router/app_router.dart` — adds `/force-update` and `/maintenance` `GoRoute`s outside the shell
- `lib/core/l10n/app_ar.arb` — 6 new keys: `forceUpdateTitle`, `forceUpdateMessage`, `forceUpdateButton`, `maintenanceTitle`, `maintenanceCall`, `maintenanceReturnTime`
- `test/features/app_config/presentation/pages/force_update_page_test.dart` — 2 widget tests
- `test/features/app_config/presentation/pages/maintenance_page_test.dart` — 4 widget tests (mock `AppConfigBloc`)

## Principles & patterns
- **PopScope** — wraps `ForceUpdatePage`'s Scaffold to block OS back gesture — overkill on screens where the user has an explicit "continue" action (optional-update dialog)
- **BlocBuilder for snapshot display** — `MaintenancePage` uses `BlocBuilder` to read the loaded config once; `buildWhen` not set because AppConfigBloc state won't change while the user is on this screen — overkill for simple data screens that have a stable upstream state
- **IntrinsicWidth on hugging buttons** — same pattern as `ErrorFullScreen` / `OfflineFullScreen` — overkill if the button label is always the same length

## Tests
- `should show update button` — verifies `HikaButton` is rendered (page does not crash on build)
- `should not have back navigation` — reads `PopScope.canPop` from the tree, asserts `false`; proves the dead-end contract
- `should show retry button` — verifies `HikaButton` is rendered on MaintenancePage
- `should navigate to splash on retry` — taps the button, checks `router.routeInformationProvider.value.uri.path == '/splash'`; proves the retry flow ends at splash
- `should show return time when available` — provides `AppConfig` with `maintenanceReturnTime: '9:30 م'`, checks `find.textContaining('9:30 م')`
- `should hide return time when null` — provides `AppConfig` without `maintenanceReturnTime`, checks `find.textContaining('متوقع العودة')` finds nothing
- Not tested: call button behavior — it's a no-op placeholder; tapping it does nothing, nothing to assert

## Quiz
1. `PopScope(canPop: false)` prevents back navigation — but what would happen if you used `WillPopScope` instead on modern Flutter?
2. `BlocBuilder` rebuilds when the bloc emits a new state. If `AppConfigBloc` never re-emits while on `MaintenancePage`, does `BlocBuilder` cause any extra work?
3. The retry button uses `context.go(AppRoutes.splash)` instead of `context.pop()`. When would `context.pop()` be the correct choice instead?
4. `IntrinsicWidth` forces the Column to calculate the intrinsic width of its children. What is the performance cost of `IntrinsicWidth` and when should you avoid it?
5. `maintenanceReturnTime` in the ARB file is a parameterized string. What Dart method does `flutter gen-l10n` generate for it, and how do you call it in code?

## Diff
<!-- Only task-06 files. Other uncommitted changes (task 05) are from prior tasks. -->

````diff
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
+  "forceUpdateTitle": "يجب تحديث التطبيق",
+  "@forceUpdateTitle": { "description": "Title on the force update screen." },
+  "forceUpdateMessage": "هذا الاصدار لا يعمل بعد الان الرجاء تحديث التطبيق للاستمرار",
+  "@forceUpdateMessage": { "description": "Body message on the force update screen." },
+  "forceUpdateButton": "تحديث التطبيق",
+  "@forceUpdateButton": { "description": "Button on the force update screen that opens the store listing." },
+  "maintenanceTitle": "التطبيق في صيانة مؤقتة",
+  "@maintenanceTitle": { "description": "Title on the maintenance screen." },
+  "maintenanceCall": "اتصل بنا",
+  "@maintenanceCall": { "description": "Link button on the maintenance screen to call the restaurant." },
+  "maintenanceReturnTime": "متوقع العودة {time}",
+  "@maintenanceReturnTime": {
+    "description": "Return time label on the maintenance screen.",
+    "placeholders": { "time": { "type": "String", "example": "9:30 م" } }
+  }

diff --git a/lib/core/router/app_router.dart b/lib/core/router/app_router.dart
+import '../../features/app_config/presentation/pages/force_update_page.dart';
+import '../../features/app_config/presentation/pages/maintenance_page.dart';
+      GoRoute(
+        path: AppRoutes.forceUpdate,
+        name: AppRoutes.forceUpdateName,
+        builder: (context, state) => const ForceUpdatePage(),
+      ),
+      GoRoute(
+        path: AppRoutes.maintenance,
+        name: AppRoutes.maintenanceName,
+        builder: (context, state) => const MaintenancePage(),
+      ),

diff --git a/lib/features/app_config/presentation/pages/force_update_page.dart b/lib/features/app_config/presentation/pages/force_update_page.dart
new file mode 100644
+class ForceUpdatePage extends StatelessWidget {
+  @override
+  Widget build(BuildContext context) {
+    return PopScope(
+      canPop: false,
+      child: Scaffold(
+        body: SafeArea(child: Center(child: SingleChildScrollView(
+          child: Column(children: [
+            HikaIllustration(HikaIllustrations.appUpdate),
+            Text(l10n.forceUpdateTitle, style: h1),
+            Text(l10n.forceUpdateMessage, style: body),
+            IntrinsicWidth(child: HikaButton.primary(label: l10n.forceUpdateButton, onPressed: () {})),
+          ]),
+        ))),
+      ),
+    );
+  }
+}

diff --git a/lib/features/app_config/presentation/pages/maintenance_page.dart b/lib/features/app_config/presentation/pages/maintenance_page.dart
new file mode 100644
+class MaintenancePage extends StatelessWidget {
+  @override
+  Widget build(BuildContext context) {
+    return Scaffold(body: SafeArea(child: BlocBuilder<AppConfigBloc, AppConfigState>(
+      builder: (context, state) {
+        final config = state is AppConfigLoaded ? state.config : null;
+        return Column(children: [
+          HikaIllustration(HikaIllustrations.maintenance),
+          Text(l10n.maintenanceTitle, style: h1),
+          if (config?.maintenanceMessage != null) Text(config!.maintenanceMessage!),
+          if (config?.maintenanceReturnTime != null)
+            Text(l10n.maintenanceReturnTime(config!.maintenanceReturnTime!)),
+          IntrinsicWidth(child: HikaButton.primary(label: l10n.retry, onPressed: () => context.go(AppRoutes.splash))),
+          HikaLinkButton(label: l10n.maintenanceCall, onPressed: () {}),
+        ]);
+      },
+    )));
+  }
+}

diff --git a/test/features/app_config/presentation/pages/force_update_page_test.dart b/test/.../force_update_page_test.dart
new file mode 100644
+  testWidgets('should show update button', ...);       // HikaButton renders
+  testWidgets('should not have back navigation', ...); // PopScope.canPop == false

diff --git a/test/features/app_config/presentation/pages/maintenance_page_test.dart b/test/.../maintenance_page_test.dart
new file mode 100644
+  testWidgets('should show retry button', ...);              // HikaButton renders
+  testWidgets('should navigate to splash on retry', ...);    // tap → router path == /splash
+  testWidgets('should show return time when available', ...); // text contains '9:30 م'
+  testWidgets('should hide return time when null', ...);     // 'متوقع العودة' finds nothing
````
