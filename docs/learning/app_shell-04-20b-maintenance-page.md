# app_shell-04-20b — Maintenance page per design + dialer

## Problem
- The maintenance page was not built from `M8-33-General` (maintenance variant): old title, plain return-time text, small centered buttons
- «اتصل بنا» did nothing (`onPressed: () {}`, F7) → now dials `restaurantPhone` from the config

## Assumptions
- No phone in the config (or config not loaded) → the call button is hidden, not disabled (plan 20)
- Buttons use `HikaButtonSize.large` (52, as in the design). `ForceUpdatePage` still uses the default 48 → check it in the retest
- Phone format validation stays in `UrlLauncherService.dial` (04-17); the page only shows the failure

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `HikaButton.secondary(icon:)` in core | Local button in the page · no icon | `_ButtonBody` already draws an icon; one param, no copied style | Core API grows by one optional param |
| Dial failure → error snackbar `callOpenFailed` | Error line under the buttons (like the optional sheet) | The page has its own `Scaffold`, so the snackbar shows; same as `ForceUpdatePage` | A snackbar disappears; fine for a retryable action |
| Return-time chip as a private widget in the page | New `core/` chip · reuse `HikaBadge` | Used in one place only; `HikaBadge` is a different style (24 high, radius `sm`, `micro`) | Move to `core/` on the first reuse |
| `MaintenancePage(launcher:)` from the router | `sl<UrlLauncherService>()` inside the page | Same as `ForceUpdatePage`; tests pass a mock without `get_it` | Router line is longer |

## Thinking steps
1. Compare design vs page: title, gaps (16), chip, bottom full-width buttons, phone icon
2. Reuse the `ForceUpdatePage` layout (`Expanded` + `Center` + scroll, buttons at the bottom)
3. Missing pieces: icon on secondary (core), chip (local), dial + failure message
4. Hide what has no data: message, chip, call button each behind its own `null` check

## Files
- `core/widgets/hika_button.dart` — `secondary` takes an optional `icon`
- `core/dev/design_gallery/control_sections.dart` — secondary with phone icon row
- `core/router/app_router.dart` — passes the launcher
- `core/l10n/app_ar.arb` — title, call label, chip text, `callOpenFailed`
- `app_config/presentation/pages/maintenance_page.dart` — page per design, `_MaintenanceInfo`, `_ReturnTimeChip`, `_call`
- tests: `hika_button_test.dart` (+1), `maintenance_page_test.dart` (rewritten, 11)

## Principles & patterns
- **Constructor injection** — launcher passed in, mocked in tests — overkill for a widget with no side effects
- **Open / closed on a core widget** — new optional param, old calls unchanged — overkill if only one screen will ever need it and a local widget is simple
- **Hide over disable when there is no data** — no phone = no button — wrong when the user must know the action exists (then disable + reason)

## Tests
- `should show leading icon when secondary has an icon` — new core param, icon in `textPrimary`
- `should dial restaurant phone when call is tapped` — the F7 bug fix
- `should show snackbar when dialer cannot be opened` — failure is not silent
- `should hide call button when phone is null` / `when config is not loaded` — no dead button
- `should show formatted return time when available` / `should hide return time when null` — chip text + its null path
- `should not overflow when narrow with large font` — all optional parts shown at 360 px / 130 %
- Mutations checked: phone guard removed, snackbar removed, icon forced to `null` → each makes a test fail
- Not tested: real dialer opening — device check (plan «Done when»)

## Quiz
1. Why is the chip a private widget and not in `core/`? When would that change?
2. Why hide the call button instead of disabling it with a reason?
3. Why does the page take `launcher` in its constructor instead of reading `get_it`?
4. Why `minHeight` on the chip and not a fixed height?
5. The optional sheet shows its error as a line, this page as a snackbar. Why the difference?

## Diff

````diff
diff --git a/lib/core/dev/design_gallery/control_sections.dart b/lib/core/dev/design_gallery/control_sections.dart
index 476d52d..fb0e933 100644
--- a/lib/core/dev/design_gallery/control_sections.dart
+++ b/lib/core/dev/design_gallery/control_sections.dart
@@ -68,6 +68,13 @@ class ButtonsSection extends StatelessWidget {
             disabledReason: 'لا يوجد اتصال بالإنترنت بعد',
           ),
           gap,
+          HikaButton.secondary(
+            label: 'الاتصال بالمطعم',
+            size: HikaButtonSize.large,
+            icon: HikaIcons.phone,
+            onPressed: _noop,
+          ),
+          gap,
           HikaButton.text(label: 'تغيير العنوان', onPressed: _noop),
           HikaButton.text(label: 'تغيير العنوان', onPressed: null),
           HikaButton.text(
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index 6bfa0eb..f93893f 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -274,17 +274,21 @@
   "@storeOpenFailed": {
     "description": "Snackbar when the store page for an app update cannot be opened."
   },
-  "maintenanceTitle": "التطبيق في صيانة مؤقتة",
+  "maintenanceTitle": "نعمل على تحسين التطبيق",
   "@maintenanceTitle": {
     "description": "Title on the maintenance screen."
   },
-  "maintenanceCall": "اتصل بنا",
+  "maintenanceCall": "الاتصال بالمطعم",
   "@maintenanceCall": {
-    "description": "Link button on the maintenance screen to call the restaurant."
+    "description": "Secondary button on the maintenance screen that opens the dialer with the restaurant phone."
   },
-  "maintenanceReturnTime": "متوقع العودة {time}",
+  "callOpenFailed": "تعذر فتح الاتصال",
+  "@callOpenFailed": {
+    "description": "Snackbar when the dialer cannot be opened."
+  },
+  "maintenanceReturnTime": "موعد العودة حوالي {time}",
   "@maintenanceReturnTime": {
-    "description": "Return time label on the maintenance screen. time is a pre-formatted time string from the backend.",
+    "description": "Return time chip on the maintenance screen. time is the return time formatted with l10n.time().",
     "placeholders": {
       "time": {
         "type": "String",
diff --git a/lib/core/router/app_router.dart b/lib/core/router/app_router.dart
index 19f52cf..21ff5b9 100644
--- a/lib/core/router/app_router.dart
+++ b/lib/core/router/app_router.dart
@@ -56,7 +56,8 @@ GoRouter createRouter({
       GoRoute(
         path: AppRoutes.maintenance,
         name: AppRoutes.maintenanceName,
-        builder: (context, state) => const MaintenancePage(),
+        builder: (context, state) =>
+            MaintenancePage(launcher: sl<UrlLauncherService>()),
       ),
       // Auth placeholders until E3.
       GoRoute(
diff --git a/lib/core/widgets/hika_button.dart b/lib/core/widgets/hika_button.dart
index 15d1c44..5ef70df 100644
--- a/lib/core/widgets/hika_button.dart
+++ b/lib/core/widgets/hika_button.dart
@@ -32,6 +32,8 @@ enum HikaButtonSize {
 /// A null `onPressed` disables it. A [disabledReason] is then shown under it
 /// and read by screen readers as the button's hint.
 ///
+/// [HikaButton.secondary] and [HikaButton.danger] can lead with an [icon].
+///
 /// [isLoading] swaps the label for a spinner at the same width and ignores taps.
 /// [HikaButton.primary] can show a [price] (already formatted with `l10n.money`)
 /// after the label. A price change fades over [HikaMotion.base].
@@ -51,11 +53,11 @@ class HikaButton extends StatelessWidget {
     required this.label,
     required this.onPressed,
     this.size = HikaButtonSize.medium,
+    this.icon,
     this.isLoading = false,
     this.disabledReason,
     super.key,
   }) : variant = HikaButtonVariant.secondary,
-       icon = null,
        price = null;
 
   const HikaButton.text({
diff --git a/lib/features/app_config/presentation/pages/maintenance_page.dart b/lib/features/app_config/presentation/pages/maintenance_page.dart
index 57f04b7..a6154d6 100644
--- a/lib/features/app_config/presentation/pages/maintenance_page.dart
+++ b/lib/features/app_config/presentation/pages/maintenance_page.dart
@@ -3,18 +3,39 @@ import 'package:flutter_bloc/flutter_bloc.dart';
 import 'package:go_router/go_router.dart';
 
 import '../../../../core/l10n/generated/app_localizations.dart';
+import '../../../../core/launcher/url_launcher_service.dart';
+import '../../../../core/result/api_result.dart';
 import '../../../../core/router/app_routes.dart';
+import '../../../../core/theme/hika_radii.dart';
 import '../../../../core/theme/hika_spacing.dart';
 import '../../../../core/theme/hika_system_bars.dart';
 import '../../../../core/theme/theme_context.dart';
 import '../../../../core/utils/formatters.dart';
 import '../../../../core/widgets/hika_button.dart';
+import '../../../../core/widgets/hika_icon.dart';
 import '../../../../core/widgets/hika_illustration.dart';
-import '../../../../core/widgets/hika_link_button.dart';
+import '../../../../core/widgets/hika_snackbar.dart';
+import '../../domain/entities/app_config.dart';
 import '../bloc/app_config_bloc.dart';
 
+/// `M8-33-General` maintenance variant: the admin closed the app for a while.
+/// Retry goes back to the splash (it reloads the config); the call button
+/// dials the restaurant and hides when the config has no phone.
 class MaintenancePage extends StatelessWidget {
-  const MaintenancePage({super.key});
+  const MaintenancePage({super.key, required this.launcher});
+
+  final UrlLauncherService launcher;
+
+  Future<void> _call(BuildContext context, String phone) async {
+    final result = await launcher.dial(phone);
+    if (result is ApiFailure && context.mounted) {
+      showHikaSnackbar(
+        context,
+        AppLocalizations.of(context).callOpenFailed,
+        tone: HikaSnackbarTone.error,
+      );
+    }
+  }
 
   @override
   Widget build(BuildContext context) {
@@ -27,61 +48,38 @@ class MaintenancePage extends StatelessWidget {
           child: BlocBuilder<AppConfigBloc, AppConfigState>(
             builder: (context, state) {
               final config = state is AppConfigLoaded ? state.config : null;
-              return Center(
-                child: SingleChildScrollView(
-                  padding: const EdgeInsets.symmetric(
-                    horizontal: HikaSpacing.xl,
-                    vertical: HikaSpacing.xxl,
-                  ),
-                  child: Column(
-                    mainAxisSize: MainAxisSize.min,
-                    children: [
-                      const HikaIllustration(HikaIllustrations.maintenance),
-                      const SizedBox(height: HikaSpacing.lg),
-                      Semantics(
-                        header: true,
-                        child: Text(
-                          l10n.maintenanceTitle,
-                          style: context.textStyles.h1,
-                          textAlign: TextAlign.center,
-                        ),
-                      ),
-                      if (config?.maintenanceMessage != null) ...[
-                        const SizedBox(height: HikaSpacing.lg),
-                        Text(
-                          config!.maintenanceMessage!,
-                          style: context.textStyles.body.copyWith(
-                            color: context.colors.textSecondary,
-                          ),
-                          textAlign: TextAlign.center,
-                        ),
-                      ],
-                      if (config?.maintenanceReturnTime != null) ...[
-                        const SizedBox(height: HikaSpacing.sm),
-                        Text(
-                          l10n.maintenanceReturnTime(
-                            l10n.time(config!.maintenanceReturnTime!),
-                          ),
-                          style: context.textStyles.bodySmall.copyWith(
-                            color: context.colors.textSecondary,
-                          ),
-                          textAlign: TextAlign.center,
-                        ),
-                      ],
-                      const SizedBox(height: HikaSpacing.xl),
-                      IntrinsicWidth(
-                        child: HikaButton.primary(
-                          label: l10n.retry,
-                          onPressed: () => context.go(AppRoutes.splash),
+              final phone = config?.restaurantPhone;
+              return Padding(
+                padding: const EdgeInsets.fromLTRB(
+                  HikaSpacing.xl,
+                  HikaSpacing.lg,
+                  HikaSpacing.xl,
+                  HikaSpacing.xl,
+                ),
+                child: Column(
+                  children: [
+                    Expanded(
+                      child: Center(
+                        child: SingleChildScrollView(
+                          child: _MaintenanceInfo(config: config),
                         ),
                       ),
+                    ),
+                    HikaButton.primary(
+                      label: l10n.retry,
+                      size: HikaButtonSize.large,
+                      onPressed: () => context.go(AppRoutes.splash),
+                    ),
+                    if (phone != null) ...[
                       const SizedBox(height: HikaSpacing.sm),
-                      HikaLinkButton(
+                      HikaButton.secondary(
                         label: l10n.maintenanceCall,
-                        onPressed: () {},
+                        size: HikaButtonSize.large,
+                        icon: HikaIcons.phone,
+                        onPressed: () => _call(context, phone),
                       ),
                     ],
-                  ),
+                  ],
                 ),
               );
             },
@@ -91,3 +89,86 @@ class MaintenancePage extends StatelessWidget {
     );
   }
 }
+
+class _MaintenanceInfo extends StatelessWidget {
+  const _MaintenanceInfo({required this.config});
+
+  final AppConfig? config;
+
+  @override
+  Widget build(BuildContext context) {
+    final l10n = AppLocalizations.of(context);
+    final message = config?.maintenanceMessage;
+    final returnTime = config?.maintenanceReturnTime;
+    return Column(
+      children: [
+        const HikaIllustration(HikaIllustrations.maintenance),
+        const SizedBox(height: HikaSpacing.lg),
+        Semantics(
+          header: true,
+          child: Text(
+            l10n.maintenanceTitle,
+            style: context.textStyles.h1,
+            textAlign: TextAlign.center,
+          ),
+        ),
+        if (message != null) ...[
+          const SizedBox(height: HikaSpacing.lg),
+          Text(
+            message,
+            style: context.textStyles.body.copyWith(
+              color: context.colors.textSecondary,
+            ),
+            textAlign: TextAlign.center,
+          ),
+        ],
+        if (returnTime != null) ...[
+          const SizedBox(height: HikaSpacing.lg),
+          _ReturnTimeChip(
+            label: l10n.maintenanceReturnTime(l10n.time(returnTime)),
+          ),
+        ],
+      ],
+    );
+  }
+}
+
+/// Blue pill with a clock (`info` tokens: waiting).
+class _ReturnTimeChip extends StatelessWidget {
+  const _ReturnTimeChip({required this.label});
+
+  final String label;
+
+  static const _minHeight = 32.0;
+  static const _iconSize = 16.0;
+
+  @override
+  Widget build(BuildContext context) {
+    final colors = context.colors;
+    return Container(
+      // minHeight, not height: the text grows with the font scale.
+      constraints: const BoxConstraints(minHeight: _minHeight),
+      padding: const EdgeInsets.symmetric(
+        horizontal: HikaSpacing.md,
+        vertical: HikaSpacing.xs,
+      ),
+      decoration: BoxDecoration(
+        color: colors.infoBg,
+        borderRadius: BorderRadius.circular(HikaRadii.full),
+      ),
+      child: Row(
+        mainAxisSize: MainAxisSize.min,
+        children: [
+          HikaIcon(HikaIcons.clock, size: _iconSize, color: colors.infoFg),
+          const SizedBox(width: HikaSpacing.inline),
+          Flexible(
+            child: Text(
+              label,
+              style: context.textStyles.label.copyWith(color: colors.infoFg),
+            ),
+          ),
+        ],
+      ),
+    );
+  }
+}
diff --git a/test/core/widgets/hika_button_test.dart b/test/core/widgets/hika_button_test.dart
index 24240e0..27a4950 100644
--- a/test/core/widgets/hika_button_test.dart
+++ b/test/core/widgets/hika_button_test.dart
@@ -432,6 +432,24 @@ void main() {
       expect((icon.icon, icon.color), (HikaIcons.trash, colors.errorFg));
     });
 
+    testWidgets('should show leading icon when secondary has an icon', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaButton.secondary(
+          label: label,
+          icon: HikaIcons.phone,
+          onPressed: noop,
+        ),
+      );
+
+      // Assert
+      final icon = tester.widget<HikaIcon>(find.byType(HikaIcon));
+      expect((icon.icon, icon.color), (HikaIcons.phone, colors.textPrimary));
+    });
+
     testWidgets('should call onPressed when tapped', (tester) async {
       // Arrange
       var taps = 0;
diff --git a/test/features/app_config/presentation/pages/maintenance_page_test.dart b/test/features/app_config/presentation/pages/maintenance_page_test.dart
index 13ba1be..4f22079 100644
--- a/test/features/app_config/presentation/pages/maintenance_page_test.dart
+++ b/test/features/app_config/presentation/pages/maintenance_page_test.dart
@@ -2,11 +2,13 @@ import 'package:flutter/material.dart';
 import 'package:flutter_bloc/flutter_bloc.dart';
 import 'package:flutter_test/flutter_test.dart';
 import 'package:go_router/go_router.dart';
+import 'package:hika_app/core/error/failure.dart';
 import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/launcher/url_launcher_service.dart';
+import 'package:hika_app/core/result/api_result.dart';
 import 'package:hika_app/core/router/app_routes.dart';
 import 'package:hika_app/core/theme/hika_system_bars.dart';
 import 'package:hika_app/core/theme/hika_theme.dart';
-import 'package:hika_app/core/widgets/hika_button.dart';
 import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
 import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
 import 'package:hika_app/features/app_config/presentation/pages/maintenance_page.dart';
@@ -29,40 +31,52 @@ class _MockAppConfigBloc extends Mock implements AppConfigBloc {
   Future<void> close() async {}
 }
 
-AppConfig _makeConfig({
+class _MockUrlLauncherService extends Mock implements UrlLauncherService {}
+
+const _phone = '+201000000000';
+const _title = 'نعمل على تحسين التطبيق';
+const _call = 'الاتصال بالمطعم';
+const _callFailed = 'تعذر فتح الاتصال';
+
+AppConfigLoaded _loaded({
   String? maintenanceMessage,
   DateTime? maintenanceReturnTime,
+  String? restaurantPhone = _phone,
 }) {
-  return AppConfig(
-    minSupportedVersion: '1.0.0',
-    latestVersion: '1.0.0',
-    isUnderMaintenance: true,
-    maintenanceMessage: maintenanceMessage,
-    maintenanceReturnTime: maintenanceReturnTime,
+  return AppConfigLoaded(
+    AppConfig(
+      minSupportedVersion: '1.0.0',
+      latestVersion: '1.0.0',
+      isUnderMaintenance: true,
+      maintenanceMessage: maintenanceMessage,
+      maintenanceReturnTime: maintenanceReturnTime,
+      restaurantPhone: restaurantPhone,
+    ),
   );
 }
 
-GoRouter _buildRouter(_MockAppConfigBloc bloc) {
-  return GoRouter(
+Future<GoRouter> _pump(
+  WidgetTester tester, {
+  required UrlLauncherService launcher,
+  AppConfigState? state,
+}) async {
+  final bloc = _MockAppConfigBloc(state ?? _loaded());
+  final router = GoRouter(
     initialLocation: AppRoutes.maintenance,
     routes: [
       GoRoute(
         path: AppRoutes.maintenance,
-        builder: (context, state) => BlocProvider<AppConfigBloc>.value(
+        builder: (context, _) => BlocProvider<AppConfigBloc>.value(
           value: bloc,
-          child: const MaintenancePage(),
+          child: MaintenancePage(launcher: launcher),
         ),
       ),
       GoRoute(
         path: AppRoutes.splash,
-        builder: (context, state) => const Scaffold(key: Key('splash')),
+        builder: (context, _) => const Scaffold(key: Key('splash')),
       ),
     ],
   );
-}
-
-Future<GoRouter> _pump(WidgetTester tester, _MockAppConfigBloc bloc) async {
-  final router = _buildRouter(bloc);
   addTearDown(router.dispose);
   await tester.pumpWidget(
     MaterialApp.router(
@@ -77,49 +91,134 @@ Future<GoRouter> _pump(WidgetTester tester, _MockAppConfigBloc bloc) async {
   return router;
 }
 
+void _stubDial(_MockUrlLauncherService launcher, ApiResult<void> result) {
+  when(() => launcher.dial(any())).thenAnswer((_) async => result);
+}
+
 void main() {
+  late _MockUrlLauncherService launcher;
+
+  setUp(() => launcher = _MockUrlLauncherService());
+
   group('MaintenancePage', () {
-    testWidgets('should show retry button', (tester) async {
-      final bloc = _MockAppConfigBloc(AppConfigLoaded(_makeConfig()));
-      await _pump(tester, bloc);
+    testWidgets('should show design copy when shown', (tester) async {
+      await _pump(tester, launcher: launcher);
+
+      expect(find.text(_title), findsOneWidget);
+      expect(find.text('إعادة المحاولة'), findsOneWidget);
+      expect(find.text(_call), findsOneWidget);
+    });
+
+    testWidgets('should show admin message when available', (tester) async {
+      await _pump(
+        tester,
+        launcher: launcher,
+        state: _loaded(maintenanceMessage: 'نحدث نظام الطلبات'),
+      );
 
-      expect(find.byType(HikaButton), findsOneWidget);
+      expect(find.text('نحدث نظام الطلبات'), findsOneWidget);
     });
 
-    testWidgets('should navigate to splash on retry', (tester) async {
-      final bloc = _MockAppConfigBloc(AppConfigLoaded(_makeConfig()));
-      final router = await _pump(tester, bloc);
+    testWidgets('should navigate to splash when retry is tapped', (
+      tester,
+    ) async {
+      final router = await _pump(tester, launcher: launcher);
 
-      await tester.tap(find.byType(HikaButton));
+      await tester.tap(find.text('إعادة المحاولة'));
       await tester.pumpAndSettle();
 
       expect(router.routeInformationProvider.value.uri.path, AppRoutes.splash);
     });
 
-    testWidgets('should show return time when available', (tester) async {
-      final bloc = _MockAppConfigBloc(
-        AppConfigLoaded(
-          _makeConfig(maintenanceReturnTime: DateTime(2026, 12, 1, 21, 30)),
-        ),
+    testWidgets('should show formatted return time when available', (
+      tester,
+    ) async {
+      await _pump(
+        tester,
+        launcher: launcher,
+        state: _loaded(maintenanceReturnTime: DateTime(2026, 12, 1, 21, 30)),
       );
-      await _pump(tester, bloc);
 
-      expect(find.textContaining('9:30\u00A0م'), findsOneWidget);
+      expect(find.text('موعد العودة حوالي 9:30 م'), findsOneWidget);
     });
 
     testWidgets('should hide return time when null', (tester) async {
-      final bloc = _MockAppConfigBloc(AppConfigLoaded(_makeConfig()));
-      await _pump(tester, bloc);
+      await _pump(tester, launcher: launcher);
+
+      expect(find.textContaining('موعد العودة'), findsNothing);
+    });
+
+    testWidgets('should dial restaurant phone when call is tapped', (
+      tester,
+    ) async {
+      _stubDial(launcher, const ApiSuccess(null));
+      await _pump(tester, launcher: launcher);
+
+      await tester.tap(find.text(_call));
+      await tester.pumpAndSettle();
+
+      verify(() => launcher.dial(_phone)).called(1);
+      expect(find.text(_callFailed), findsNothing);
+    });
+
+    testWidgets('should show snackbar when dialer cannot be opened', (
+      tester,
+    ) async {
+      _stubDial(launcher, const ApiFailure(LaunchFailure()));
+      await _pump(tester, launcher: launcher);
+
+      await tester.tap(find.text(_call));
+      await tester.pumpAndSettle();
+
+      expect(find.text(_callFailed), findsOneWidget);
+    });
+
+    testWidgets('should hide call button when phone is null', (tester) async {
+      await _pump(
+        tester,
+        launcher: launcher,
+        state: _loaded(restaurantPhone: null),
+      );
 
-      expect(find.textContaining('متوقع العودة'), findsNothing);
+      expect(find.text(_call), findsNothing);
+    });
+
+    testWidgets('should hide call button when config is not loaded', (
+      tester,
+    ) async {
+      await _pump(tester, launcher: launcher, state: const AppConfigLoading());
+
+      expect(find.text(_title), findsOneWidget);
+      expect(find.text(_call), findsNothing);
     });
 
     testWidgets('should ask for dark status bar icons when shown', (
       tester,
     ) async {
-      await _pump(tester, _MockAppConfigBloc(AppConfigLoaded(_makeConfig())));
+      await _pump(tester, launcher: launcher);
 
       expect(systemBarStyle(tester), HikaSystemBars.onLight);
     });
+
+    testWidgets('should not overflow when narrow with large font', (
+      tester,
+    ) async {
+      tester.view.physicalSize = const Size(360, 640);
+      tester.view.devicePixelRatio = 1;
+      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
+      addTearDown(tester.view.reset);
+      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
+
+      await _pump(
+        tester,
+        launcher: launcher,
+        state: _loaded(
+          maintenanceMessage: 'نحدث نظام الطلبات لتجربة أسرع',
+          maintenanceReturnTime: DateTime(2026, 12, 1, 21, 30),
+        ),
+      );
+
+      expect(tester.takeException(), isNull);
+    });
   });
 }
````
