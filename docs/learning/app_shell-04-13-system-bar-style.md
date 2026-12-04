# app_shell-04-13 — System bar style outside the shell (F4)

## Problem
- Pages outside the shell (splash, welcome, force update, maintenance) had no `AppBar`, so nothing told the OS how to draw the status bar → gray bar on device. Shell pages were fine because Material `AppBar` sets the style itself

## Assumptions
- Status bar only: the navigation bar is left as the OS draws it (same as Material `AppBar`). F5 (native launch) handles the launch screen bars
- `systemStatusBarContrastEnforced: false` removes the gray scrim Android 10+ draws over a transparent bar — copied from `SystemUiOverlayStyle.dark/light`, which `AppBar` uses

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `AnnotatedRegion<SystemUiOverlayStyle>` per page | `SystemChrome.setSystemUIOverlayStyle` in `initState` · global style in `MaterialApp` | Declarative: the region at the top of the screen wins, so the style follows the visible page on push / pop with no cleanup | One wrapper per page; a page without it gets whatever was last set |
| Two `const` styles in `core/theme/hika_system_bars.dart` | Inline style in each page · `SystemUiOverlayStyle.dark` | Used on 4 pages (5 states) → `core/`; `.dark` also paints the nav bar black | One more theme file |
| Splash: `onPrimary` on brand, `onLight` on problem views | One style for the whole splash | The background changes per state (red ↔ cream), so the icon color must too | Region sits inside each private view, not on the page |
| Test reads the widget value (shared `systemBarStyle` helper) | `SystemChrome.latestStyle` | Static `latestStyle` carries over between tests → false passes | Does not prove the OS got it — the device check does |

## Thinking steps
1. Why is home right and the rest gray? → home has `HikaAppBar` (Material `AppBar`), the others have none
2. Read `AppBar._systemOverlayStyleForBrightness` in the SDK → status fields only, transparent, contrast off
3. Same style as const tokens, light icons for the red splash, dark for cream pages
4. Wrap the `Scaffold` of each page / splash state; test each state's value; mutation check

## Files
- `lib/core/theme/hika_system_bars.dart` — `onLight` / `onPrimary` status bar styles
- `lib/features/app_config/presentation/pages/{splash,welcome,force_update,maintenance}_page.dart` — wrap `Scaffold` in `AnnotatedRegion`
- `test/helpers/system_bars.dart` — `systemBarStyle(tester)` reads the page's region
- 4 page tests — one status bar test per page (splash: brand + problem)
- Not in this commit: `lib/core/firebase/firestore_provider.dart` (line endings only, was already modified before this task)

## Principles & patterns
- **Declarative system UI (`AnnotatedRegion`)** — style lives with the page that draws the background — overkill for an app with one fixed bar style (set it once in `main`)
- **Design tokens for platform styles** — const styles next to colors — overkill if used in one place
- **Match the framework** — copy `AppBar`'s fields so in-shell and out-of-shell bars behave the same

## Tests
- `should ask for light status bar icons when loading` (splash) — red background needs white icons; mutation (`onPrimary` → `onLight`) fails it
- `should ask for dark status bar icons when problem shows` (splash) — the same page switches style per state
- `should ask for dark status bar icons when shown` (welcome, force update, maintenance) — each page sets its own style
- Not tested: what the OS draws (gray scrim) — needs the device; user checks it
- Note: `dart format` reflowed a few old lines in welcome / maintenance tests (format only)

## Quiz
1. Why did home show the right bar color without any code from us?
2. Two `AnnotatedRegion`s are on screen at once — which one does Flutter use for the status bar?
3. Why not use `SystemUiOverlayStyle.dark` directly?
4. What do `statusBarIconBrightness` and `statusBarBrightness` each control, and why do they look reversed?
5. Why does the test not check `SystemChrome.latestStyle`?

## Diff

````diff
diff --git a/lib/core/theme/hika_system_bars.dart b/lib/core/theme/hika_system_bars.dart
new file mode 100644
index 0000000..d370c09
--- /dev/null
+++ b/lib/core/theme/hika_system_bars.dart
@@ -0,0 +1,22 @@
+import 'package:flutter/services.dart';
+
+/// Status bar styles for pages without a `HikaAppBar` (the app bar sets its
+/// own). Status bar fields only, like Material `AppBar`, so the navigation bar
+/// is left as it is.
+abstract final class HikaSystemBars {
+  /// Dark icons over a light page (`background`, `surface`).
+  static const onLight = SystemUiOverlayStyle(
+    statusBarColor: Color(0x00000000),
+    statusBarIconBrightness: Brightness.dark, // Android
+    statusBarBrightness: Brightness.light, // iOS
+    systemStatusBarContrastEnforced: false,
+  );
+
+  /// Light icons over a `primary` page (splash brand).
+  static const onPrimary = SystemUiOverlayStyle(
+    statusBarColor: Color(0x00000000),
+    statusBarIconBrightness: Brightness.light, // Android
+    statusBarBrightness: Brightness.dark, // iOS
+    systemStatusBarContrastEnforced: false,
+  );
+}
diff --git a/lib/features/app_config/presentation/pages/force_update_page.dart b/lib/features/app_config/presentation/pages/force_update_page.dart
index 3d281b7..ab2945c 100644
--- a/lib/features/app_config/presentation/pages/force_update_page.dart
+++ b/lib/features/app_config/presentation/pages/force_update_page.dart
@@ -2,6 +2,7 @@ import 'package:flutter/material.dart';
 
 import '../../../../core/l10n/generated/app_localizations.dart';
 import '../../../../core/theme/hika_spacing.dart';
+import '../../../../core/theme/hika_system_bars.dart';
 import '../../../../core/theme/theme_context.dart';
 import '../../../../core/widgets/hika_button.dart';
 import '../../../../core/widgets/hika_illustration.dart';
@@ -14,44 +15,47 @@ class ForceUpdatePage extends StatelessWidget {
     final l10n = AppLocalizations.of(context);
     return PopScope(
       canPop: false,
-      child: Scaffold(
-        backgroundColor: context.colors.background,
-        body: SafeArea(
-          child: Center(
-            child: SingleChildScrollView(
-              padding: const EdgeInsets.symmetric(
-                horizontal: HikaSpacing.xl,
-                vertical: HikaSpacing.xxl,
-              ),
-              child: Column(
-                mainAxisSize: MainAxisSize.min,
-                children: [
-                  const HikaIllustration(HikaIllustrations.appUpdate),
-                  const SizedBox(height: HikaSpacing.lg),
-                  Semantics(
-                    header: true,
-                    child: Text(
-                      l10n.forceUpdateTitle,
-                      style: context.textStyles.h1,
-                      textAlign: TextAlign.center,
+      child: AnnotatedRegion(
+        value: HikaSystemBars.onLight,
+        child: Scaffold(
+          backgroundColor: context.colors.background,
+          body: SafeArea(
+            child: Center(
+              child: SingleChildScrollView(
+                padding: const EdgeInsets.symmetric(
+                  horizontal: HikaSpacing.xl,
+                  vertical: HikaSpacing.xxl,
+                ),
+                child: Column(
+                  mainAxisSize: MainAxisSize.min,
+                  children: [
+                    const HikaIllustration(HikaIllustrations.appUpdate),
+                    const SizedBox(height: HikaSpacing.lg),
+                    Semantics(
+                      header: true,
+                      child: Text(
+                        l10n.forceUpdateTitle,
+                        style: context.textStyles.h1,
+                        textAlign: TextAlign.center,
+                      ),
                     ),
-                  ),
-                  const SizedBox(height: HikaSpacing.lg),
-                  Text(
-                    l10n.forceUpdateMessage,
-                    style: context.textStyles.body.copyWith(
-                      color: context.colors.textSecondary,
+                    const SizedBox(height: HikaSpacing.lg),
+                    Text(
+                      l10n.forceUpdateMessage,
+                      style: context.textStyles.body.copyWith(
+                        color: context.colors.textSecondary,
+                      ),
+                      textAlign: TextAlign.center,
                     ),
-                    textAlign: TextAlign.center,
-                  ),
-                  const SizedBox(height: HikaSpacing.xl),
-                  IntrinsicWidth(
-                    child: HikaButton.primary(
-                      label: l10n.forceUpdateButton,
-                      onPressed: () {},
+                    const SizedBox(height: HikaSpacing.xl),
+                    IntrinsicWidth(
+                      child: HikaButton.primary(
+                        label: l10n.forceUpdateButton,
+                        onPressed: () {},
+                      ),
                     ),
-                  ),
-                ],
+                  ],
+                ),
               ),
             ),
           ),
diff --git a/lib/features/app_config/presentation/pages/maintenance_page.dart b/lib/features/app_config/presentation/pages/maintenance_page.dart
index 1638905..0385fc9 100644
--- a/lib/features/app_config/presentation/pages/maintenance_page.dart
+++ b/lib/features/app_config/presentation/pages/maintenance_page.dart
@@ -5,6 +5,7 @@ import 'package:go_router/go_router.dart';
 import '../../../../core/l10n/generated/app_localizations.dart';
 import '../../../../core/router/app_routes.dart';
 import '../../../../core/theme/hika_spacing.dart';
+import '../../../../core/theme/hika_system_bars.dart';
 import '../../../../core/theme/theme_context.dart';
 import '../../../../core/widgets/hika_button.dart';
 import '../../../../core/widgets/hika_illustration.dart';
@@ -17,71 +18,73 @@ class MaintenancePage extends StatelessWidget {
   @override
   Widget build(BuildContext context) {
     final l10n = AppLocalizations.of(context);
-    return Scaffold(
-      backgroundColor: context.colors.background,
-      body: SafeArea(
-        child: BlocBuilder<AppConfigBloc, AppConfigState>(
-          builder: (context, state) {
-            final config =
-                state is AppConfigLoaded ? state.config : null;
-            return Center(
-              child: SingleChildScrollView(
-                padding: const EdgeInsets.symmetric(
-                  horizontal: HikaSpacing.xl,
-                  vertical: HikaSpacing.xxl,
-                ),
-                child: Column(
-                  mainAxisSize: MainAxisSize.min,
-                  children: [
-                    const HikaIllustration(HikaIllustrations.maintenance),
-                    const SizedBox(height: HikaSpacing.lg),
-                    Semantics(
-                      header: true,
-                      child: Text(
-                        l10n.maintenanceTitle,
-                        style: context.textStyles.h1,
-                        textAlign: TextAlign.center,
-                      ),
-                    ),
-                    if (config?.maintenanceMessage != null) ...[
+    return AnnotatedRegion(
+      value: HikaSystemBars.onLight,
+      child: Scaffold(
+        backgroundColor: context.colors.background,
+        body: SafeArea(
+          child: BlocBuilder<AppConfigBloc, AppConfigState>(
+            builder: (context, state) {
+              final config = state is AppConfigLoaded ? state.config : null;
+              return Center(
+                child: SingleChildScrollView(
+                  padding: const EdgeInsets.symmetric(
+                    horizontal: HikaSpacing.xl,
+                    vertical: HikaSpacing.xxl,
+                  ),
+                  child: Column(
+                    mainAxisSize: MainAxisSize.min,
+                    children: [
+                      const HikaIllustration(HikaIllustrations.maintenance),
                       const SizedBox(height: HikaSpacing.lg),
-                      Text(
-                        config!.maintenanceMessage!,
-                        style: context.textStyles.body.copyWith(
-                          color: context.colors.textSecondary,
+                      Semantics(
+                        header: true,
+                        child: Text(
+                          l10n.maintenanceTitle,
+                          style: context.textStyles.h1,
+                          textAlign: TextAlign.center,
                         ),
-                        textAlign: TextAlign.center,
                       ),
-                    ],
-                    if (config?.maintenanceReturnTime != null) ...[
-                      const SizedBox(height: HikaSpacing.sm),
-                      Text(
-                        l10n.maintenanceReturnTime(
-                          config!.maintenanceReturnTime!,
+                      if (config?.maintenanceMessage != null) ...[
+                        const SizedBox(height: HikaSpacing.lg),
+                        Text(
+                          config!.maintenanceMessage!,
+                          style: context.textStyles.body.copyWith(
+                            color: context.colors.textSecondary,
+                          ),
+                          textAlign: TextAlign.center,
                         ),
-                        style: context.textStyles.bodySmall.copyWith(
-                          color: context.colors.textSecondary,
+                      ],
+                      if (config?.maintenanceReturnTime != null) ...[
+                        const SizedBox(height: HikaSpacing.sm),
+                        Text(
+                          l10n.maintenanceReturnTime(
+                            config!.maintenanceReturnTime!,
+                          ),
+                          style: context.textStyles.bodySmall.copyWith(
+                            color: context.colors.textSecondary,
+                          ),
+                          textAlign: TextAlign.center,
+                        ),
+                      ],
+                      const SizedBox(height: HikaSpacing.xl),
+                      IntrinsicWidth(
+                        child: HikaButton.primary(
+                          label: l10n.retry,
+                          onPressed: () => context.go(AppRoutes.splash),
                         ),
-                        textAlign: TextAlign.center,
                       ),
-                    ],
-                    const SizedBox(height: HikaSpacing.xl),
-                    IntrinsicWidth(
-                      child: HikaButton.primary(
-                        label: l10n.retry,
-                        onPressed: () => context.go(AppRoutes.splash),
+                      const SizedBox(height: HikaSpacing.sm),
+                      HikaLinkButton(
+                        label: l10n.maintenanceCall,
+                        onPressed: () {},
                       ),
-                    ),
-                    const SizedBox(height: HikaSpacing.sm),
-                    HikaLinkButton(
-                      label: l10n.maintenanceCall,
-                      onPressed: () {},
-                    ),
-                  ],
+                    ],
+                  ),
                 ),
-              ),
-            );
-          },
+              );
+            },
+          ),
         ),
       ),
     );
diff --git a/lib/features/app_config/presentation/pages/splash_page.dart b/lib/features/app_config/presentation/pages/splash_page.dart
index ad43c13..4e2fa92 100644
--- a/lib/features/app_config/presentation/pages/splash_page.dart
+++ b/lib/features/app_config/presentation/pages/splash_page.dart
@@ -7,6 +7,7 @@ import 'package:go_router/go_router.dart';
 import '../../../../core/l10n/generated/app_localizations.dart';
 import '../../../../core/router/app_routes.dart';
 import '../../../../core/theme/hika_spacing.dart';
+import '../../../../core/theme/hika_system_bars.dart';
 import '../../../../core/theme/theme_context.dart';
 import '../../../../core/widgets/hika_button.dart';
 import '../../../../core/widgets/hika_dialog.dart';
@@ -95,23 +96,26 @@ class _SplashBrand extends StatelessWidget {
   @override
   Widget build(BuildContext context) {
     final colors = context.colors;
-    return Scaffold(
-      backgroundColor: colors.primary,
-      body: Stack(
-        children: [
-          Center(
-            child: Padding(
-              padding: const EdgeInsets.only(bottom: _logoLift),
-              child: HikaLogo(
-                width: _logoWidth,
-                color: colors.onPrimary,
-                semanticLabel: AppLocalizations.of(context).appTitle,
+    return AnnotatedRegion(
+      value: HikaSystemBars.onPrimary,
+      child: Scaffold(
+        backgroundColor: colors.primary,
+        body: Stack(
+          children: [
+            Center(
+              child: Padding(
+                padding: const EdgeInsets.only(bottom: _logoLift),
+                child: HikaLogo(
+                  width: _logoWidth,
+                  color: colors.onPrimary,
+                  semanticLabel: AppLocalizations.of(context).appTitle,
+                ),
               ),
             ),
-          ),
-          if (isSlow)
-            const Align(alignment: _slowAlignment, child: _SlowLine()),
-        ],
+            if (isSlow)
+              const Align(alignment: _slowAlignment, child: _SlowLine()),
+          ],
+        ),
       ),
     );
   }
@@ -170,56 +174,59 @@ class _SplashProblemView extends StatelessWidget {
       ),
     };
 
-    return Scaffold(
-      backgroundColor: colors.background,
-      body: SafeArea(
-        child: Padding(
-          padding: const EdgeInsets.fromLTRB(
-            HikaSpacing.xl,
-            HikaSpacing.lg,
-            HikaSpacing.xl,
-            HikaSpacing.xl,
-          ),
-          child: Column(
-            children: [
-              const HikaLogoBadge(),
-              Expanded(
-                child: Center(
-                  child: SingleChildScrollView(
-                    child: Semantics(
-                      liveRegion: true,
-                      child: Column(
-                        children: [
-                          HikaIllustration(illustration),
-                          const SizedBox(height: HikaSpacing.md),
-                          Semantics(
-                            header: true,
-                            child: Text(
-                              title,
-                              style: textStyles.h1,
-                              textAlign: TextAlign.center,
+    return AnnotatedRegion(
+      value: HikaSystemBars.onLight,
+      child: Scaffold(
+        backgroundColor: colors.background,
+        body: SafeArea(
+          child: Padding(
+            padding: const EdgeInsets.fromLTRB(
+              HikaSpacing.xl,
+              HikaSpacing.lg,
+              HikaSpacing.xl,
+              HikaSpacing.xl,
+            ),
+            child: Column(
+              children: [
+                const HikaLogoBadge(),
+                Expanded(
+                  child: Center(
+                    child: SingleChildScrollView(
+                      child: Semantics(
+                        liveRegion: true,
+                        child: Column(
+                          children: [
+                            HikaIllustration(illustration),
+                            const SizedBox(height: HikaSpacing.md),
+                            Semantics(
+                              header: true,
+                              child: Text(
+                                title,
+                                style: textStyles.h1,
+                                textAlign: TextAlign.center,
+                              ),
                             ),
-                          ),
-                          const SizedBox(height: HikaSpacing.md),
-                          Text(
-                            message,
-                            style: textStyles.body.copyWith(
-                              color: colors.textSecondary,
+                            const SizedBox(height: HikaSpacing.md),
+                            Text(
+                              message,
+                              style: textStyles.body.copyWith(
+                                color: colors.textSecondary,
+                              ),
+                              textAlign: TextAlign.center,
                             ),
-                            textAlign: TextAlign.center,
-                          ),
-                        ],
+                          ],
+                        ),
                       ),
                     ),
                   ),
                 ),
-              ),
-              HikaButton.primary(
-                label: l10n.retry,
-                onPressed: () =>
-                    context.read<SplashBloc>().add(const RetrySplash()),
-              ),
-            ],
+                HikaButton.primary(
+                  label: l10n.retry,
+                  onPressed: () =>
+                      context.read<SplashBloc>().add(const RetrySplash()),
+                ),
+              ],
+            ),
           ),
         ),
       ),
diff --git a/lib/features/app_config/presentation/pages/welcome_page.dart b/lib/features/app_config/presentation/pages/welcome_page.dart
index 106caf8..011e3e6 100644
--- a/lib/features/app_config/presentation/pages/welcome_page.dart
+++ b/lib/features/app_config/presentation/pages/welcome_page.dart
@@ -5,6 +5,7 @@ import 'package:go_router/go_router.dart';
 import '../../../../core/l10n/generated/app_localizations.dart';
 import '../../../../core/router/app_routes.dart';
 import '../../../../core/theme/hika_spacing.dart';
+import '../../../../core/theme/hika_system_bars.dart';
 import '../../../../core/theme/theme_context.dart';
 import '../../../../core/widgets/hika_button.dart';
 import '../../../../core/widgets/hika_logo.dart';
@@ -22,38 +23,41 @@ class WelcomePage extends StatelessWidget {
           context.go(AppRoutes.home);
         }
       },
-      child: Scaffold(
-        backgroundColor: context.colors.background,
-        body: SafeArea(
-          child: Padding(
-            padding: const EdgeInsets.symmetric(
-              horizontal: HikaSpacing.screenMargin,
-            ),
-            child: Column(
-              crossAxisAlignment: CrossAxisAlignment.stretch,
-              children: [
-                const Spacer(),
-                const Center(child: HikaLogo(width: 120)),
-                const SizedBox(height: HikaSpacing.xl),
-                Text(
-                  l10n.welcomeTitle,
-                  style: context.textStyles.h1,
-                  textAlign: TextAlign.center,
-                ),
-                const SizedBox(height: HikaSpacing.sm),
-                Text(
-                  l10n.welcomeSubtitle,
-                  style: context.textStyles.body,
-                  textAlign: TextAlign.center,
-                ),
-                const Spacer(),
-                HikaButton.primary(
-                  label: l10n.welcomeStart,
-                  onPressed: () =>
-                      context.read<WelcomeBloc>().add(const StartApp()),
-                ),
-                const SizedBox(height: HikaSpacing.lg),
-              ],
+      child: AnnotatedRegion(
+        value: HikaSystemBars.onLight,
+        child: Scaffold(
+          backgroundColor: context.colors.background,
+          body: SafeArea(
+            child: Padding(
+              padding: const EdgeInsets.symmetric(
+                horizontal: HikaSpacing.screenMargin,
+              ),
+              child: Column(
+                crossAxisAlignment: CrossAxisAlignment.stretch,
+                children: [
+                  const Spacer(),
+                  const Center(child: HikaLogo(width: 120)),
+                  const SizedBox(height: HikaSpacing.xl),
+                  Text(
+                    l10n.welcomeTitle,
+                    style: context.textStyles.h1,
+                    textAlign: TextAlign.center,
+                  ),
+                  const SizedBox(height: HikaSpacing.sm),
+                  Text(
+                    l10n.welcomeSubtitle,
+                    style: context.textStyles.body,
+                    textAlign: TextAlign.center,
+                  ),
+                  const Spacer(),
+                  HikaButton.primary(
+                    label: l10n.welcomeStart,
+                    onPressed: () =>
+                        context.read<WelcomeBloc>().add(const StartApp()),
+                  ),
+                  const SizedBox(height: HikaSpacing.lg),
+                ],
+              ),
             ),
           ),
         ),
diff --git a/test/features/app_config/presentation/pages/force_update_page_test.dart b/test/features/app_config/presentation/pages/force_update_page_test.dart
index 8bbbce7..f07aa75 100644
--- a/test/features/app_config/presentation/pages/force_update_page_test.dart
+++ b/test/features/app_config/presentation/pages/force_update_page_test.dart
@@ -3,10 +3,13 @@ import 'package:flutter_test/flutter_test.dart';
 import 'package:go_router/go_router.dart';
 import 'package:hika_app/core/l10n/generated/app_localizations.dart';
 import 'package:hika_app/core/router/app_routes.dart';
+import 'package:hika_app/core/theme/hika_system_bars.dart';
 import 'package:hika_app/core/theme/hika_theme.dart';
 import 'package:hika_app/core/widgets/hika_button.dart';
 import 'package:hika_app/features/app_config/presentation/pages/force_update_page.dart';
 
+import '../../../../helpers/system_bars.dart';
+
 GoRouter _buildRouter() {
   return GoRouter(
     initialLocation: AppRoutes.forceUpdate,
@@ -48,5 +51,13 @@ void main() {
       final popScope = tester.widget<PopScope>(find.byType(PopScope));
       expect(popScope.canPop, isFalse);
     });
+
+    testWidgets('should ask for dark status bar icons when shown', (
+      tester,
+    ) async {
+      await _pump(tester);
+
+      expect(systemBarStyle(tester), HikaSystemBars.onLight);
+    });
   });
 }
diff --git a/test/features/app_config/presentation/pages/maintenance_page_test.dart b/test/features/app_config/presentation/pages/maintenance_page_test.dart
index 211dbcf..79000b7 100644
--- a/test/features/app_config/presentation/pages/maintenance_page_test.dart
+++ b/test/features/app_config/presentation/pages/maintenance_page_test.dart
@@ -4,6 +4,7 @@ import 'package:flutter_test/flutter_test.dart';
 import 'package:go_router/go_router.dart';
 import 'package:hika_app/core/l10n/generated/app_localizations.dart';
 import 'package:hika_app/core/router/app_routes.dart';
+import 'package:hika_app/core/theme/hika_system_bars.dart';
 import 'package:hika_app/core/theme/hika_theme.dart';
 import 'package:hika_app/core/widgets/hika_button.dart';
 import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
@@ -11,6 +12,8 @@ import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.d
 import 'package:hika_app/features/app_config/presentation/pages/maintenance_page.dart';
 import 'package:mocktail/mocktail.dart';
 
+import '../../../../helpers/system_bars.dart';
+
 class _MockAppConfigBloc extends Mock implements AppConfigBloc {
   _MockAppConfigBloc(this._state);
 
@@ -77,34 +80,25 @@ Future<GoRouter> _pump(WidgetTester tester, _MockAppConfigBloc bloc) async {
 void main() {
   group('MaintenancePage', () {
     testWidgets('should show retry button', (tester) async {
-      final bloc = _MockAppConfigBloc(
-        AppConfigLoaded(_makeConfig()),
-      );
+      final bloc = _MockAppConfigBloc(AppConfigLoaded(_makeConfig()));
       await _pump(tester, bloc);
 
       expect(find.byType(HikaButton), findsOneWidget);
     });
 
     testWidgets('should navigate to splash on retry', (tester) async {
-      final bloc = _MockAppConfigBloc(
-        AppConfigLoaded(_makeConfig()),
-      );
+      final bloc = _MockAppConfigBloc(AppConfigLoaded(_makeConfig()));
       final router = await _pump(tester, bloc);
 
       await tester.tap(find.byType(HikaButton));
       await tester.pumpAndSettle();
 
-      expect(
-        router.routeInformationProvider.value.uri.path,
-        AppRoutes.splash,
-      );
+      expect(router.routeInformationProvider.value.uri.path, AppRoutes.splash);
     });
 
     testWidgets('should show return time when available', (tester) async {
       final bloc = _MockAppConfigBloc(
-        AppConfigLoaded(
-          _makeConfig(maintenanceReturnTime: '9:30 م'),
-        ),
+        AppConfigLoaded(_makeConfig(maintenanceReturnTime: '9:30 م')),
       );
       await _pump(tester, bloc);
 
@@ -112,12 +106,18 @@ void main() {
     });
 
     testWidgets('should hide return time when null', (tester) async {
-      final bloc = _MockAppConfigBloc(
-        AppConfigLoaded(_makeConfig()),
-      );
+      final bloc = _MockAppConfigBloc(AppConfigLoaded(_makeConfig()));
       await _pump(tester, bloc);
 
       expect(find.textContaining('متوقع العودة'), findsNothing);
     });
+
+    testWidgets('should ask for dark status bar icons when shown', (
+      tester,
+    ) async {
+      await _pump(tester, _MockAppConfigBloc(AppConfigLoaded(_makeConfig())));
+
+      expect(systemBarStyle(tester), HikaSystemBars.onLight);
+    });
   });
 }
diff --git a/test/features/app_config/presentation/pages/splash_page_test.dart b/test/features/app_config/presentation/pages/splash_page_test.dart
index 8c3fa88..cddea84 100644
--- a/test/features/app_config/presentation/pages/splash_page_test.dart
+++ b/test/features/app_config/presentation/pages/splash_page_test.dart
@@ -7,6 +7,7 @@ import 'package:go_router/go_router.dart';
 import 'package:hika_app/core/l10n/generated/app_localizations.dart';
 import 'package:hika_app/core/router/app_routes.dart';
 import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_system_bars.dart';
 import 'package:hika_app/core/theme/hika_theme.dart';
 import 'package:hika_app/core/widgets/hika_button.dart';
 import 'package:hika_app/core/widgets/hika_illustration.dart';
@@ -16,6 +17,8 @@ import 'package:hika_app/features/app_config/presentation/bloc/splash_bloc.dart'
 import 'package:hika_app/features/app_config/presentation/pages/splash_page.dart';
 import 'package:mocktail/mocktail.dart';
 
+import '../../../../helpers/system_bars.dart';
+
 class _MockSplashBloc extends Mock implements SplashBloc {
   _MockSplashBloc(this._state);
 
@@ -163,6 +166,14 @@ void main() {
         expect(find.text(l10n.splashSlow), findsOneWidget);
         expect(find.byType(HikaSpinner), findsOneWidget);
       });
+
+      testWidgets('should ask for light status bar icons when loading', (
+        tester,
+      ) async {
+        await _pump(tester, _MockSplashBloc(const SplashLoading()));
+
+        expect(systemBarStyle(tester), HikaSystemBars.onPrimary);
+      });
     });
 
     group('problem states', () {
@@ -215,6 +226,17 @@ void main() {
 
         verify(() => bloc.add(const RetrySplash())).called(1);
       });
+
+      testWidgets('should ask for dark status bar icons when problem shows', (
+        tester,
+      ) async {
+        await _pump(
+          tester,
+          _MockSplashBloc(const SplashProblem(SplashProblemKind.offline)),
+        );
+
+        expect(systemBarStyle(tester), HikaSystemBars.onLight);
+      });
     });
 
     group('layout', () {
diff --git a/test/features/app_config/presentation/pages/welcome_page_test.dart b/test/features/app_config/presentation/pages/welcome_page_test.dart
index c754e49..fb6c93a 100644
--- a/test/features/app_config/presentation/pages/welcome_page_test.dart
+++ b/test/features/app_config/presentation/pages/welcome_page_test.dart
@@ -4,6 +4,7 @@ import 'package:flutter_test/flutter_test.dart';
 import 'package:go_router/go_router.dart';
 import 'package:hika_app/core/l10n/generated/app_localizations.dart';
 import 'package:hika_app/core/router/app_routes.dart';
+import 'package:hika_app/core/theme/hika_system_bars.dart';
 import 'package:hika_app/core/theme/hika_theme.dart';
 import 'package:hika_app/core/widgets/hika_button.dart';
 import 'package:hika_app/core/widgets/hika_logo.dart';
@@ -11,6 +12,8 @@ import 'package:hika_app/features/app_config/presentation/bloc/welcome_bloc.dart
 import 'package:hika_app/features/app_config/presentation/pages/welcome_page.dart';
 import 'package:mocktail/mocktail.dart';
 
+import '../../../../helpers/system_bars.dart';
+
 class _MockWelcomeBloc extends Mock implements WelcomeBloc {
   _MockWelcomeBloc(this._state);
 
@@ -75,19 +78,26 @@ void main() {
       expect(find.byType(HikaButton), findsOneWidget);
     });
 
-    testWidgets('should navigate to home when WelcomeBloc emits home',
-        (tester) async {
+    testWidgets('should ask for dark status bar icons when shown', (
+      tester,
+    ) async {
+      await _pump(tester, _MockWelcomeBloc(const WelcomeInitial()));
+
+      expect(systemBarStyle(tester), HikaSystemBars.onLight);
+    });
+
+    testWidgets('should navigate to home when WelcomeBloc emits home', (
+      tester,
+    ) async {
       final bloc = _MockWelcomeBloc(const WelcomeNavigateHome());
       final router = await _pump(tester, bloc);
 
-      expect(
-        router.routeInformationProvider.value.uri.path,
-        AppRoutes.home,
-      );
+      expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
     });
 
-    testWidgets('should mark first launch done when start tapped',
-        (tester) async {
+    testWidgets('should mark first launch done when start tapped', (
+      tester,
+    ) async {
       final bloc = _MockWelcomeBloc(const WelcomeInitial());
       when(() => bloc.add(any())).thenReturn(null);
       await _pump(tester, bloc);
diff --git a/test/helpers/system_bars.dart b/test/helpers/system_bars.dart
new file mode 100644
index 0000000..d6930c6
--- /dev/null
+++ b/test/helpers/system_bars.dart
@@ -0,0 +1,10 @@
+import 'package:flutter/services.dart';
+import 'package:flutter/widgets.dart';
+import 'package:flutter_test/flutter_test.dart';
+
+/// The status bar style the page asks for (fails if the page has none).
+SystemUiOverlayStyle systemBarStyle(WidgetTester tester) => tester
+    .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
+      find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
+    )
+    .value;
````
