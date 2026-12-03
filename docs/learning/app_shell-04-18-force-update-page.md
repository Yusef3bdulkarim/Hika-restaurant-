# app_shell-04-18 — Force update page per design (F3, F7, F8)

## Problem
- Force update page did not follow `M8-33-General` (F3), its button did nothing (F7) and the copy missed the hamza (F8)

## Assumptions
- Store links come from `AppConfigBloc` state; when it is not `AppConfigLoaded` the page passes `null` links and the service returns a failure → snackbar (no silent no-op)
- Button sits at the bottom, full width, as in the design; text scrolls above it on small screens / big fonts
- Copy taken from the design: «إصدار جديد من هيكا» + «هذا الإصدار لم يعد مدعوما ويستغرق التحديث دقيقة واحدة» (no tashkeel, no punctuation, hamza kept)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `launcher` as a constructor param, router passes `sl<UrlLauncherService>()` | `sl` inside the page | Page stays testable with a mock, no service locator in widgets | 1 line in `app_router.dart`, outside the plan's file list |
| Read config with `context.read` in the tap handler | `BlocBuilder` around the button | Links are only needed at tap time; no rebuilds | Page reads the state shape (`is AppConfigLoaded`) itself |
| Snackbar on `ApiFailure` with `storeOpenFailed` | dialog / ignore | Light, user can tap again; matches the app's error tone | No detail on why it failed (by design, no config values in UI) |
| `Column` → `Expanded(Center(SingleChildScrollView))` + bottom button | everything inside one scroll view | Button pinned like the design; content centered and still scrolls | Two nested columns |

## Thinking steps
1. Pull `M8-33-General` force variant: illustration, title, message, full-width primary button at the bottom
2. Button → `openStore(android, ios)` from 04-17 with links from config (04-16)
3. Failure → snackbar; `context.mounted` check after the `await`
4. Keep `PopScope(canPop: false)` and the system bar style from 04-13
5. Test copy, the call with the right links, failure, not-loaded config, back blocked, bar style, overflow at 360 px / 130 %

## Files
- `lib/features/app_config/presentation/pages/force_update_page.dart` — layout per design + store tap + snackbar
- `lib/core/router/app_router.dart` — passes the launcher from DI
- `lib/core/l10n/app_ar.arb` — new title / message, `storeOpenFailed`
- `test/features/app_config/presentation/pages/force_update_page_test.dart` — 7 tests

## Principles & patterns
- **Constructor injection into widgets** — `launcher` param — overkill for widgets with no outside dependency
- **Async gap guard** — `context.mounted` before using `context` after `await` — not needed when nothing runs after the await
- **Explicit error path** — not-loaded config still reaches the service and ends in a visible failure — overkill only if the state can never happen

## Tests
- `should show design copy when shown` — title, message and button text match the design
- `should open store with config links when update is tapped` — the exact config links reach the service; no snackbar on success
- `should show snackbar when store cannot be opened` — failure is visible to the user
- `should pass no links when config is not loaded` — the not-loaded path is explicit and ends in a snackbar
- `should not have back navigation` / `should ask for dark status bar icons when shown` — kept from before
- `should not overflow when narrow with large font` — 360 × 640, 130 % font
- Not tested: the real store opening (plugin) — checked on device (Play Store opened, `http` link → snackbar)

## Quiz
1. Why is `context.mounted` checked after `await launcher.openStore(...)` and what could go wrong without it?
2. Why does the page get the launcher from its constructor and not from `sl` directly?
3. What happens if the user taps update before the config is loaded? Why is that better than doing nothing?
4. Why `context.read` and not `context.watch` / `BlocBuilder` in `_openStore`?
5. How does the layout keep the button at the bottom while the text can still scroll at a big font?

## Diff
````diff
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index baf00d4..166ca84 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -258,11 +258,11 @@
   "@comingSoon": {
     "description": "Body of a placeholder page whose feature is not built yet."
   },
-  "forceUpdateTitle": "يجب تحديث التطبيق",
+  "forceUpdateTitle": "إصدار جديد من هيكا",
   "@forceUpdateTitle": {
     "description": "Title on the force update screen."
   },
-  "forceUpdateMessage": "هذا الاصدار لا يعمل بعد الان الرجاء تحديث التطبيق للاستمرار",
+  "forceUpdateMessage": "هذا الإصدار لم يعد مدعوما ويستغرق التحديث دقيقة واحدة",
   "@forceUpdateMessage": {
     "description": "Body message on the force update screen."
   },
@@ -270,6 +270,10 @@
   "@forceUpdateButton": {
     "description": "Button on the force update screen that opens the store listing."
   },
+  "storeOpenFailed": "تعذر فتح المتجر",
+  "@storeOpenFailed": {
+    "description": "Snackbar when the store page for an app update cannot be opened."
+  },
   "maintenanceTitle": "التطبيق في صيانة مؤقتة",
   "@maintenanceTitle": {
     "description": "Title on the maintenance screen."
diff --git a/lib/core/router/app_router.dart b/lib/core/router/app_router.dart
index ee36f45..007d9c2 100644
--- a/lib/core/router/app_router.dart
+++ b/lib/core/router/app_router.dart
@@ -15,6 +15,7 @@ import '../config/flavor.dart';
 import '../dev/design_gallery/design_gallery_page.dart';
 import '../di/injection.dart';
 import '../l10n/generated/app_localizations.dart';
+import '../launcher/url_launcher_service.dart';
 import 'app_routes.dart';
 import 'not_found_page.dart';
 import 'placeholder_tab_page.dart';
@@ -49,7 +50,8 @@ GoRouter createRouter({
       GoRoute(
         path: AppRoutes.forceUpdate,
         name: AppRoutes.forceUpdateName,
-        builder: (context, state) => const ForceUpdatePage(),
+        builder: (context, state) =>
+            ForceUpdatePage(launcher: sl<UrlLauncherService>()),
       ),
       GoRoute(
         path: AppRoutes.maintenance,
diff --git a/lib/features/app_config/presentation/pages/force_update_page.dart b/lib/features/app_config/presentation/pages/force_update_page.dart
index ab2945c..c52b6b3 100644
--- a/lib/features/app_config/presentation/pages/force_update_page.dart
+++ b/lib/features/app_config/presentation/pages/force_update_page.dart
@@ -1,61 +1,94 @@
 import 'package:flutter/material.dart';
+import 'package:flutter_bloc/flutter_bloc.dart';
 
 import '../../../../core/l10n/generated/app_localizations.dart';
+import '../../../../core/launcher/url_launcher_service.dart';
+import '../../../../core/result/api_result.dart';
 import '../../../../core/theme/hika_spacing.dart';
 import '../../../../core/theme/hika_system_bars.dart';
 import '../../../../core/theme/theme_context.dart';
 import '../../../../core/widgets/hika_button.dart';
 import '../../../../core/widgets/hika_illustration.dart';
+import '../../../../core/widgets/hika_snackbar.dart';
+import '../bloc/app_config_bloc.dart';
 
+/// `M8-33-General` force variant: the installed version is no longer
+/// supported, so the only way forward is the store.
 class ForceUpdatePage extends StatelessWidget {
-  const ForceUpdatePage({super.key});
+  const ForceUpdatePage({super.key, required this.launcher});
+
+  final UrlLauncherService launcher;
+
+  Future<void> _openStore(BuildContext context) async {
+    final state = context.read<AppConfigBloc>().state;
+    final config = state is AppConfigLoaded ? state.config : null;
+    final result = await launcher.openStore(
+      androidUrl: config?.androidStoreUrl,
+      iosUrl: config?.iosStoreUrl,
+    );
+    if (result is ApiFailure && context.mounted) {
+      showHikaSnackbar(
+        context,
+        AppLocalizations.of(context).storeOpenFailed,
+        tone: HikaSnackbarTone.error,
+      );
+    }
+  }
 
   @override
   Widget build(BuildContext context) {
     final l10n = AppLocalizations.of(context);
+    final colors = context.colors;
+    final textStyles = context.textStyles;
     return PopScope(
       canPop: false,
       child: AnnotatedRegion(
         value: HikaSystemBars.onLight,
         child: Scaffold(
-          backgroundColor: context.colors.background,
+          backgroundColor: colors.background,
           body: SafeArea(
-            child: Center(
-              child: SingleChildScrollView(
-                padding: const EdgeInsets.symmetric(
-                  horizontal: HikaSpacing.xl,
-                  vertical: HikaSpacing.xxl,
-                ),
-                child: Column(
-                  mainAxisSize: MainAxisSize.min,
-                  children: [
-                    const HikaIllustration(HikaIllustrations.appUpdate),
-                    const SizedBox(height: HikaSpacing.lg),
-                    Semantics(
-                      header: true,
-                      child: Text(
-                        l10n.forceUpdateTitle,
-                        style: context.textStyles.h1,
-                        textAlign: TextAlign.center,
-                      ),
-                    ),
-                    const SizedBox(height: HikaSpacing.lg),
-                    Text(
-                      l10n.forceUpdateMessage,
-                      style: context.textStyles.body.copyWith(
-                        color: context.colors.textSecondary,
-                      ),
-                      textAlign: TextAlign.center,
-                    ),
-                    const SizedBox(height: HikaSpacing.xl),
-                    IntrinsicWidth(
-                      child: HikaButton.primary(
-                        label: l10n.forceUpdateButton,
-                        onPressed: () {},
+            child: Padding(
+              padding: const EdgeInsets.fromLTRB(
+                HikaSpacing.xl,
+                HikaSpacing.lg,
+                HikaSpacing.xl,
+                HikaSpacing.xl,
+              ),
+              child: Column(
+                children: [
+                  Expanded(
+                    child: Center(
+                      child: SingleChildScrollView(
+                        child: Column(
+                          children: [
+                            const HikaIllustration(HikaIllustrations.appUpdate),
+                            const SizedBox(height: HikaSpacing.lg),
+                            Semantics(
+                              header: true,
+                              child: Text(
+                                l10n.forceUpdateTitle,
+                                style: textStyles.h1,
+                                textAlign: TextAlign.center,
+                              ),
+                            ),
+                            const SizedBox(height: HikaSpacing.lg),
+                            Text(
+                              l10n.forceUpdateMessage,
+                              style: textStyles.body.copyWith(
+                                color: colors.textSecondary,
+                              ),
+                              textAlign: TextAlign.center,
+                            ),
+                          ],
+                        ),
                       ),
                     ),
-                  ],
-                ),
+                  ),
+                  HikaButton.primary(
+                    label: l10n.forceUpdateButton,
+                    onPressed: () => _openStore(context),
+                  ),
+                ],
               ),
             ),
           ),
diff --git a/test/features/app_config/presentation/pages/force_update_page_test.dart b/test/features/app_config/presentation/pages/force_update_page_test.dart
index f07aa75..8acd5a5 100644
--- a/test/features/app_config/presentation/pages/force_update_page_test.dart
+++ b/test/features/app_config/presentation/pages/force_update_page_test.dart
@@ -1,29 +1,69 @@
 import 'package:flutter/material.dart';
+import 'package:flutter_bloc/flutter_bloc.dart';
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
+import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
+import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
 import 'package:hika_app/features/app_config/presentation/pages/force_update_page.dart';
+import 'package:mocktail/mocktail.dart';
 
 import '../../../../helpers/system_bars.dart';
 
-GoRouter _buildRouter() {
-  return GoRouter(
+class _MockAppConfigBloc extends Mock implements AppConfigBloc {
+  _MockAppConfigBloc(this._state);
+
+  final AppConfigState _state;
+
+  @override
+  AppConfigState get state => _state;
+
+  @override
+  Stream<AppConfigState> get stream => Stream.value(_state);
+
+  @override
+  Future<void> close() async {}
+}
+
+class _MockUrlLauncherService extends Mock implements UrlLauncherService {}
+
+const _androidUrl =
+    'https://play.google.com/store/apps/details?id=com.hika.app';
+const _iosUrl = 'https://apps.apple.com/app/id1';
+
+const _loaded = AppConfigLoaded(
+  AppConfig(
+    minSupportedVersion: '2.0.0',
+    latestVersion: '2.0.0',
+    isUnderMaintenance: false,
+    androidStoreUrl: _androidUrl,
+    iosStoreUrl: _iosUrl,
+  ),
+);
+
+Future<void> _pump(
+  WidgetTester tester, {
+  required UrlLauncherService launcher,
+  AppConfigState state = _loaded,
+}) async {
+  final router = GoRouter(
     initialLocation: AppRoutes.forceUpdate,
     routes: [
       GoRoute(
         path: AppRoutes.forceUpdate,
-        builder: (context, state) => const ForceUpdatePage(),
+        builder: (context, _) => BlocProvider<AppConfigBloc>.value(
+          value: _MockAppConfigBloc(state),
+          child: ForceUpdatePage(launcher: launcher),
+        ),
       ),
     ],
   );
-}
-
-Future<void> _pump(WidgetTester tester) async {
-  final router = _buildRouter();
   addTearDown(router.dispose);
   await tester.pumpWidget(
     MaterialApp.router(
@@ -37,16 +77,76 @@ Future<void> _pump(WidgetTester tester) async {
   await tester.pumpAndSettle();
 }
 
+void _stubOpenStore(_MockUrlLauncherService launcher, ApiResult<void> result) {
+  when(
+    () => launcher.openStore(
+      androidUrl: any(named: 'androidUrl'),
+      iosUrl: any(named: 'iosUrl'),
+    ),
+  ).thenAnswer((_) async => result);
+}
+
 void main() {
+  late _MockUrlLauncherService launcher;
+
+  setUp(() {
+    launcher = _MockUrlLauncherService();
+  });
+
   group('ForceUpdatePage', () {
-    testWidgets('should show update button', (tester) async {
-      await _pump(tester);
+    testWidgets('should show design copy when shown', (tester) async {
+      await _pump(tester, launcher: launcher);
 
-      expect(find.byType(HikaButton), findsOneWidget);
+      expect(find.text('إصدار جديد من هيكا'), findsOneWidget);
+      expect(
+        find.text('هذا الإصدار لم يعد مدعوما ويستغرق التحديث دقيقة واحدة'),
+        findsOneWidget,
+      );
+      expect(find.text('تحديث التطبيق'), findsOneWidget);
+    });
+
+    testWidgets('should open store with config links when update is tapped', (
+      tester,
+    ) async {
+      _stubOpenStore(launcher, const ApiSuccess(null));
+      await _pump(tester, launcher: launcher);
+
+      await tester.tap(find.text('تحديث التطبيق'));
+      await tester.pumpAndSettle();
+
+      verify(() => launcher.openStore(androidUrl: _androidUrl, iosUrl: _iosUrl))
+          .called(1);
+      expect(find.text('تعذر فتح المتجر'), findsNothing);
+    });
+
+    testWidgets('should show snackbar when store cannot be opened', (
+      tester,
+    ) async {
+      _stubOpenStore(launcher, const ApiFailure(LaunchFailure()));
+      await _pump(tester, launcher: launcher);
+
+      await tester.tap(find.text('تحديث التطبيق'));
+      await tester.pumpAndSettle();
+
+      expect(find.text('تعذر فتح المتجر'), findsOneWidget);
+    });
+
+    testWidgets('should pass no links when config is not loaded', (
+      tester,
+    ) async {
+      _stubOpenStore(launcher, const ApiFailure(LaunchFailure()));
+      await _pump(tester, launcher: launcher, state: const AppConfigLoading());
+
+      await tester.tap(find.text('تحديث التطبيق'));
+      await tester.pumpAndSettle();
+
+      verify(() => launcher.openStore(androidUrl: null, iosUrl: null))
+          .called(1);
+      expect(find.text('تعذر فتح المتجر'), findsOneWidget);
     });
 
     testWidgets('should not have back navigation', (tester) async {
-      await _pump(tester);
+      await _pump(tester, launcher: launcher);
 
       final popScope = tester.widget<PopScope>(find.byType(PopScope));
       expect(popScope.canPop, isFalse);
@@ -55,9 +155,23 @@ void main() {
     testWidgets('should ask for dark status bar icons when shown', (
       tester,
     ) async {
-      await _pump(tester);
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
+      await _pump(tester, launcher: launcher);
+
+      expect(tester.takeException(), isNull);
+    });
   });
 }
````
