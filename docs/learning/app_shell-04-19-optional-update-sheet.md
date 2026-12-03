# app_shell-04-19 — Optional update as bottom sheet (F3, F7, F8)

## Problem
- Optional update was a dialog (off design `M8-33-Optional`, F3), «تحديث» did nothing (F7), copy missed the hamza (F8)

## Assumptions
- Every way out of the sheet except «تحديث» (ليس الآن, back, drag down, scrim) means "later" → `DismissOptionalUpdate`
- «تحديث» keeps the sheet open: the user comes back from the store and can still choose «ليس الآن»
- Store links come from `AppConfigBloc` like in 04-18; not loaded → `null` links → failure line (not silent)
- Copy from the design: «يتوفر إصدار جديد» + fixed ARB line + «ليس الآن» (hamza kept, no tashkeel, no punctuation)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `showHikaBottomSheet(title:)` nullable → no header, no close button | local sheet in the page · keep the header | One sheet style in `core/`; matches the design | Core API gets a second mode; the child must draw its own header semantics |
| `HikaIllustrationSize.sheet` (96) + gallery sizes row | reuse `inline` (120) | Matches the design height | One more enum value |
| Failure = error line inside the sheet (live region) | snackbar · close and continue | Snackbar shows under the sheet + scrim; a `Scaffold` inside the sheet crashes in its scroll view | Different error UI from the force page |
| Shared `openStore(context, launcher)` → `bool` in `app_config/presentation/utils/` | copy the lines in both pages · put it in `core/` | 2 callers in one feature; it reads `AppConfigBloc`, so it is feature code, not core | A top-level function reading a Bloc from `context` |
| `_OptionalUpdateSheet` is a `StatefulWidget` (`_openFailed`) | a Bloc event / state | Local UI flag of one widget → `setState` per the rules | Not visible to `SplashBloc` (does not need to be) |

## Thinking steps
1. Compare the core sheet with the design → header + close are extra → ask before changing core (decision 1)
2. 19a: core first — nullable title, `sheet` size, gallery row, their tests
3. 19b: move the store call from the force page into `openStore` → force page reuses it, no behavior change
4. Splash: `SplashPage(launcher:)` from the router, dialog → sheet, `await` the sheet then `DismissOptionalUpdate` once for every exit
5. Error line: first tried a snackbar → hidden under the scrim → moved to a line inside the sheet (plan decision 3 updated)
6. Tests for copy, each exit, store call, failure line, overflow; `app_test` registers a launcher mock

## Files
- `lib/core/widgets/hika_bottom_sheet.dart` — `title` nullable; no title → no header row and no close button
- `lib/core/widgets/hika_illustration.dart` — `sheet(96)` size
- `lib/core/dev/design_gallery/asset_sections.dart` — row with one illustration at every size
- `lib/features/app_config/presentation/utils/open_store.dart` — reads config links, calls the launcher, returns `bool`
- `lib/features/app_config/presentation/pages/force_update_page.dart` — uses `openStore`
- `lib/features/app_config/presentation/pages/splash_page.dart` — `launcher` param, `_OptionalUpdateSheet`
- `lib/core/router/app_router.dart` — passes `sl<UrlLauncherService>()` to the splash
- `lib/core/l10n/app_ar.arb` — sheet title / line / «ليس الآن» with hamza
- `test/core/widgets/hika_bottom_sheet_test.dart`, `hika_illustration_test.dart`, `splash_page_test.dart`, `test/app_test.dart`

## Principles & patterns
- **Optional slot instead of a new widget** — `title: null` hides the header — overkill to keep adding flags; a 3rd mode would mean a new widget
- **Extract on the 2nd use** — `openStore` — overkill with one caller
- **Return a value, let the caller show the error** — `bool` instead of showing UI inside the helper — keeps each screen's error style its own
- **Single exit point** — `await showHikaBottomSheet(...)` then one `add(DismissOptionalUpdate())` covers all exits — breaks if the sheet ever returns different results that need different handling
- **Live region** — the failure line is read out by screen readers when it appears

## Tests
- `should show no close button when the title is null` — the no-title mode really drops the header
- `should put the body right under the handle when the title is null` — no empty header space left behind
- `should close when back is pressed and the title is null` — without a close button, back is the a11y way out
- `should render at 96 when size is sheet` — new size value
- `should show sheet copy when optional update is available` — title, line, both buttons
- `should continue to home when later is tapped` / `... back is pressed` — both exits fire `DismissOptionalUpdate`
- `should open store with config links and keep sheet open when update is tapped` — exact links, sheet stays
- `should show store error line when store cannot open` — failure visible
- `should not overflow when sheet shows with error at 360 px and 130 % font` — worst-case layout
- Not tested: drag down and scrim tap (same `await` path as back) · real store opening (device check)

## Quiz
1. Why does one `DismissOptionalUpdate` after `await showHikaBottomSheet` cover later, back, drag and scrim?
2. Why did the snackbar not work for the store error inside the sheet, and why not put a `Scaffold` in the sheet?
3. Why is `openStore` in `app_config/presentation/utils/` and not in `core/`?
4. Why is `_openFailed` a `setState` flag and not Bloc state?
5. Without a title the sheet has no close button — how does a screen reader user leave it?

## Diff

````diff
diff --git a/lib/core/dev/design_gallery/asset_sections.dart b/lib/core/dev/design_gallery/asset_sections.dart
index 9069ad8..f620fce 100644
--- a/lib/core/dev/design_gallery/asset_sections.dart
+++ b/lib/core/dev/design_gallery/asset_sections.dart
@@ -34,7 +34,7 @@ class LogoSection extends StatelessWidget {
   }
 }
 
-/// Every illustration at the inline size (120).
+/// Every illustration at the inline size (120), then one at every size.
 class IllustrationsSection extends StatelessWidget {
   const IllustrationsSection({super.key});
 
@@ -42,26 +42,52 @@ class IllustrationsSection extends StatelessWidget {
   Widget build(BuildContext context) {
     return GallerySection(
       title: 'Illustrations',
-      child: Wrap(
-        spacing: HikaSpacing.md,
-        runSpacing: HikaSpacing.md,
+      child: Column(
+        crossAxisAlignment: CrossAxisAlignment.start,
         children: [
-          for (final illustration in HikaIllustrations.values)
-            Column(
-              mainAxisSize: MainAxisSize.min,
-              children: [
-                HikaIllustration(
-                  illustration,
-                  size: HikaIllustrationSize.inline,
+          Wrap(
+            spacing: HikaSpacing.md,
+            runSpacing: HikaSpacing.md,
+            children: [
+              for (final illustration in HikaIllustrations.values)
+                Column(
+                  mainAxisSize: MainAxisSize.min,
+                  children: [
+                    HikaIllustration(
+                      illustration,
+                      size: HikaIllustrationSize.inline,
+                    ),
+                    Text(
+                      illustration.name,
+                      style: context.textStyles.micro.copyWith(
+                        color: context.colors.textSecondary,
+                      ),
+                    ),
+                  ],
                 ),
-                Text(
-                  illustration.name,
-                  style: context.textStyles.micro.copyWith(
-                    color: context.colors.textSecondary,
-                  ),
+            ],
+          ),
+          const SizedBox(height: HikaSpacing.lg),
+          Wrap(
+            spacing: HikaSpacing.md,
+            runSpacing: HikaSpacing.md,
+            crossAxisAlignment: WrapCrossAlignment.end,
+            children: [
+              for (final size in HikaIllustrationSize.values)
+                Column(
+                  mainAxisSize: MainAxisSize.min,
+                  children: [
+                    HikaIllustration(HikaIllustrations.appUpdate, size: size),
+                    Text(
+                      '${size.name} ${size.dimension.toInt()}',
+                      style: context.textStyles.micro.copyWith(
+                        color: context.colors.textSecondary,
+                      ),
+                    ),
+                  ],
                 ),
-              ],
-            ),
+            ],
+          ),
         ],
       ),
     );
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index 166ca84..6bfa0eb 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -292,21 +292,21 @@
       }
     }
   },
-  "optionalUpdateTitle": "يوجد تحديث جديد",
+  "optionalUpdateTitle": "يتوفر إصدار جديد",
   "@optionalUpdateTitle": {
-    "description": "Title of the optional update dialog."
+    "description": "Title of the optional update sheet (M8-33-General optional)."
   },
-  "optionalUpdateMessage": "يوجد اصدار احدث من التطبيق يمكنك تحميله الان",
+  "optionalUpdateMessage": "يوجد إصدار أحدث من التطبيق يمكنك تحميله الآن",
   "@optionalUpdateMessage": {
-    "description": "Body message of the optional update dialog."
+    "description": "Fixed line under the optional update sheet title."
   },
   "optionalUpdateButton": "تحديث",
   "@optionalUpdateButton": {
-    "description": "Confirm button in the optional update dialog that opens the store."
+    "description": "Optional update sheet button that opens the store and keeps the sheet open."
   },
-  "optionalUpdateLater": "لاحقا",
+  "optionalUpdateLater": "ليس الآن",
   "@optionalUpdateLater": {
-    "description": "Cancel button in the optional update dialog to skip the update."
+    "description": "Optional update sheet text button that closes it and continues."
   },
   "splashSlow": "جار تجهيز القائمة",
   "@splashSlow": {
diff --git a/lib/core/router/app_router.dart b/lib/core/router/app_router.dart
index 007d9c2..19f52cf 100644
--- a/lib/core/router/app_router.dart
+++ b/lib/core/router/app_router.dart
@@ -36,7 +36,7 @@ GoRouter createRouter({
         name: AppRoutes.splashName,
         builder: (context, state) => BlocProvider(
           create: (_) => sl<SplashBloc>(),
-          child: const SplashPage(),
+          child: SplashPage(launcher: sl<UrlLauncherService>()),
         ),
       ),
       GoRoute(
diff --git a/lib/core/widgets/hika_bottom_sheet.dart b/lib/core/widgets/hika_bottom_sheet.dart
index 99a7371..f0763e2 100644
--- a/lib/core/widgets/hika_bottom_sheet.dart
+++ b/lib/core/widgets/hika_bottom_sheet.dart
@@ -12,12 +12,15 @@ import 'hika_icon_button.dart';
 /// Shows a modal sheet with a handle, a [title], a close button and a
 /// scrolling [child] (design `HO-C-Overlays`).
 ///
+/// Without a [title] there is no header row and no close button: [child]
+/// draws its own title as a header (design `M8-33-Optional`).
+///
 /// It is at most 90 % of the screen high. [bottom] (usually a large
 /// `HikaButton`) stays fixed in a bar under the body. Closes by the close
 /// button, a drag down, a scrim tap or back, and returns what the sheet pops.
 Future<T?> showHikaBottomSheet<T>(
   BuildContext context, {
-  required String title,
+  String? title,
   required Widget child,
   Widget? bottom,
 }) => showModalBottomSheet<T>(
@@ -51,7 +54,7 @@ class _HikaBottomSheet extends StatelessWidget {
     required this.child,
   });
 
-  final String title;
+  final String? title;
   final Widget? bottom;
   final Widget child;
 
@@ -62,6 +65,7 @@ class _HikaBottomSheet extends StatelessWidget {
   Widget build(BuildContext context) {
     final c = context.colors;
     final bottom = this.bottom;
+    final title = this.title;
 
     return DecoratedBox(
       decoration: BoxDecoration(
@@ -79,7 +83,7 @@ class _HikaBottomSheet extends StatelessWidget {
           children: [
             const SizedBox(height: HikaSpacing.sm),
             // Decorative: drag works on the whole sheet, and screen readers
-            // use the close button.
+            // use the close button or back.
             Center(
               child: Container(
                 width: _handleWidth,
@@ -90,30 +94,31 @@ class _HikaBottomSheet extends StatelessWidget {
                 ),
               ),
             ),
-            Padding(
-              padding: const EdgeInsetsDirectional.only(
-                start: HikaSpacing.lg,
-                end: HikaSpacing.xs,
-                top: HikaSpacing.sm,
-                bottom: HikaSpacing.xs,
-              ),
-              child: Row(
-                children: [
-                  Expanded(
-                    child: Semantics(
-                      header: true,
-                      namesRoute: true,
-                      child: Text(title, style: context.textStyles.h2),
+            if (title != null)
+              Padding(
+                padding: const EdgeInsetsDirectional.only(
+                  start: HikaSpacing.lg,
+                  end: HikaSpacing.xs,
+                  top: HikaSpacing.sm,
+                  bottom: HikaSpacing.xs,
+                ),
+                child: Row(
+                  children: [
+                    Expanded(
+                      child: Semantics(
+                        header: true,
+                        namesRoute: true,
+                        child: Text(title, style: context.textStyles.h2),
+                      ),
                     ),
-                  ),
-                  HikaIconButton.bare(
-                    icon: HikaIcons.close,
-                    semanticLabel: AppLocalizations.of(context).sheetClose,
-                    onPressed: () => Navigator.of(context).pop(),
-                  ),
-                ],
+                    HikaIconButton.bare(
+                      icon: HikaIcons.close,
+                      semanticLabel: AppLocalizations.of(context).sheetClose,
+                      onPressed: () => Navigator.of(context).pop(),
+                    ),
+                  ],
+                ),
               ),
-            ),
             Flexible(child: SingleChildScrollView(child: child)),
             if (bottom != null)
               Container(
diff --git a/lib/core/widgets/hika_illustration.dart b/lib/core/widgets/hika_illustration.dart
index ea07936..1be84fc 100644
--- a/lib/core/widgets/hika_illustration.dart
+++ b/lib/core/widgets/hika_illustration.dart
@@ -27,8 +27,11 @@ enum HikaIllustrations {
   String get asset => 'assets/illustrations/ill_$_file.svg';
 }
 
-/// The two sizes in the design.
+/// The sizes in the design.
 enum HikaIllustrationSize {
+  /// Above the title inside a bottom sheet (`M8-33-Optional`).
+  sheet(96),
+
   /// Empty-state template inside a screen.
   inline(120),
 
diff --git a/lib/features/app_config/presentation/pages/force_update_page.dart b/lib/features/app_config/presentation/pages/force_update_page.dart
index c52b6b3..a8471b1 100644
--- a/lib/features/app_config/presentation/pages/force_update_page.dart
+++ b/lib/features/app_config/presentation/pages/force_update_page.dart
@@ -1,16 +1,14 @@
 import 'package:flutter/material.dart';
-import 'package:flutter_bloc/flutter_bloc.dart';
 
 import '../../../../core/l10n/generated/app_localizations.dart';
 import '../../../../core/launcher/url_launcher_service.dart';
-import '../../../../core/result/api_result.dart';
 import '../../../../core/theme/hika_spacing.dart';
 import '../../../../core/theme/hika_system_bars.dart';
 import '../../../../core/theme/theme_context.dart';
 import '../../../../core/widgets/hika_button.dart';
 import '../../../../core/widgets/hika_illustration.dart';
 import '../../../../core/widgets/hika_snackbar.dart';
-import '../bloc/app_config_bloc.dart';
+import '../utils/open_store.dart';
 
 /// `M8-33-General` force variant: the installed version is no longer
 /// supported, so the only way forward is the store.
@@ -20,13 +18,8 @@ class ForceUpdatePage extends StatelessWidget {
   final UrlLauncherService launcher;
 
   Future<void> _openStore(BuildContext context) async {
-    final state = context.read<AppConfigBloc>().state;
-    final config = state is AppConfigLoaded ? state.config : null;
-    final result = await launcher.openStore(
-      androidUrl: config?.androidStoreUrl,
-      iosUrl: config?.iosStoreUrl,
-    );
-    if (result is ApiFailure && context.mounted) {
+    final opened = await openStore(context, launcher);
+    if (!opened && context.mounted) {
       showHikaSnackbar(
         context,
         AppLocalizations.of(context).storeOpenFailed,
diff --git a/lib/features/app_config/presentation/pages/splash_page.dart b/lib/features/app_config/presentation/pages/splash_page.dart
index 4e2fa92..b057cbd 100644
--- a/lib/features/app_config/presentation/pages/splash_page.dart
+++ b/lib/features/app_config/presentation/pages/splash_page.dart
@@ -5,19 +5,24 @@ import 'package:flutter_bloc/flutter_bloc.dart';
 import 'package:go_router/go_router.dart';
 
 import '../../../../core/l10n/generated/app_localizations.dart';
+import '../../../../core/launcher/url_launcher_service.dart';
 import '../../../../core/router/app_routes.dart';
 import '../../../../core/theme/hika_spacing.dart';
 import '../../../../core/theme/hika_system_bars.dart';
 import '../../../../core/theme/theme_context.dart';
+import '../../../../core/widgets/hika_bottom_sheet.dart';
 import '../../../../core/widgets/hika_button.dart';
-import '../../../../core/widgets/hika_dialog.dart';
 import '../../../../core/widgets/hika_illustration.dart';
 import '../../../../core/widgets/hika_logo.dart';
 import '../../../../core/widgets/hika_spinner.dart';
 import '../bloc/splash_bloc.dart';
+import '../utils/open_store.dart';
 
 class SplashPage extends StatefulWidget {
-  const SplashPage({super.key});
+  const SplashPage({super.key, required this.launcher});
+
+  /// Opens the store from the optional update sheet.
+  final UrlLauncherService launcher;
 
   @override
   State<SplashPage> createState() => _SplashPageState();
@@ -61,24 +66,103 @@ class _SplashPageState extends State<SplashPage> {
       case SplashRoute.maintenance:
         context.go(AppRoutes.maintenance);
       case SplashRoute.optionalUpdate:
-        unawaited(_showOptionalUpdateDialog(context));
+        unawaited(_showOptionalUpdateSheet(context));
     }
   }
 
-  Future<void> _showOptionalUpdateDialog(BuildContext context) async {
-    final l10n = AppLocalizations.of(context);
-    await showHikaDialog(
+  /// Every way out of the sheet (later, back, drag down, scrim) continues
+  /// the gate checks; update keeps it open.
+  Future<void> _showOptionalUpdateSheet(BuildContext context) async {
+    await showHikaBottomSheet<void>(
       context,
-      title: l10n.optionalUpdateTitle,
-      message: l10n.optionalUpdateMessage,
-      actionLabel: l10n.optionalUpdateButton,
-      cancelLabel: l10n.optionalUpdateLater,
+      child: _OptionalUpdateSheet(launcher: widget.launcher),
     );
     if (!context.mounted) return;
     context.read<SplashBloc>().add(const DismissOptionalUpdate());
   }
 }
 
+/// `M8-33-General` optional variant: update opens the store and keeps the
+/// sheet open; a failure shows a line under the buttons.
+class _OptionalUpdateSheet extends StatefulWidget {
+  const _OptionalUpdateSheet({required this.launcher});
+
+  final UrlLauncherService launcher;
+
+  @override
+  State<_OptionalUpdateSheet> createState() => _OptionalUpdateSheetState();
+}
+
+class _OptionalUpdateSheetState extends State<_OptionalUpdateSheet> {
+  bool _openFailed = false;
+
+  Future<void> _update() async {
+    final opened = await openStore(context, widget.launcher);
+    if (!mounted) return;
+    setState(() => _openFailed = !opened);
+  }
+
+  @override
+  Widget build(BuildContext context) {
+    final l10n = AppLocalizations.of(context);
+    final colors = context.colors;
+    final textStyles = context.textStyles;
+    return Padding(
+      padding: const EdgeInsets.all(HikaSpacing.lg),
+      child: Column(
+        children: [
+          const HikaIllustration(
+            HikaIllustrations.appUpdate,
+            size: HikaIllustrationSize.sheet,
+          ),
+          const SizedBox(height: HikaSpacing.md),
+          Semantics(
+            header: true,
+            namesRoute: true,
+            child: Text(
+              l10n.optionalUpdateTitle,
+              style: textStyles.h2,
+              textAlign: TextAlign.center,
+            ),
+          ),
+          const SizedBox(height: HikaSpacing.md),
+          Text(
+            l10n.optionalUpdateMessage,
+            style: textStyles.body.copyWith(color: colors.textSecondary),
+            textAlign: TextAlign.center,
+          ),
+          const SizedBox(height: HikaSpacing.lg),
+          HikaButton.primary(
+            label: l10n.optionalUpdateButton,
+            size: HikaButtonSize.large,
+            onPressed: _update,
+          ),
+          const SizedBox(height: HikaSpacing.sm),
+          HikaButton.text(
+            label: l10n.optionalUpdateLater,
+            onPressed: () => Navigator.of(context).pop(),
+          ),
+          Semantics(
+            liveRegion: true,
+            child: _openFailed
+                ? Padding(
+                    padding: const EdgeInsets.only(top: HikaSpacing.sm),
+                    child: Text(
+                      l10n.storeOpenFailed,
+                      style: textStyles.bodySmall.copyWith(
+                        color: colors.errorFg,
+                      ),
+                      textAlign: TextAlign.center,
+                    ),
+                  )
+                : const SizedBox.shrink(),
+          ),
+        ],
+      ),
+    );
+  }
+}
+
 /// `M2-01-Splash` normal + slow: white logo on `primary`.
 class _SplashBrand extends StatelessWidget {
   const _SplashBrand({required this.isSlow});
diff --git a/lib/features/app_config/presentation/utils/open_store.dart b/lib/features/app_config/presentation/utils/open_store.dart
new file mode 100644
index 0000000..644acb3
--- /dev/null
+++ b/lib/features/app_config/presentation/utils/open_store.dart
@@ -0,0 +1,26 @@
+import 'package:flutter/widgets.dart';
+import 'package:flutter_bloc/flutter_bloc.dart';
+
+import '../../../../core/launcher/url_launcher_service.dart';
+import '../../../../core/result/api_result.dart';
+import '../bloc/app_config_bloc.dart';
+
+/// Opens this platform's store page from the loaded config.
+///
+/// Returns false when the store cannot open; each caller shows that its own
+/// way (a page uses a snackbar, a sheet a line inside it).
+Future<bool> openStore(
+  BuildContext context,
+  UrlLauncherService launcher,
+) async {
+  final state = context.read<AppConfigBloc>().state;
+  final config = state is AppConfigLoaded ? state.config : null;
+  final result = await launcher.openStore(
+    androidUrl: config?.androidStoreUrl,
+    iosUrl: config?.iosStoreUrl,
+  );
+  return switch (result) {
+    ApiSuccess() => true,
+    ApiFailure() => false,
+  };
+}
diff --git a/test/app_test.dart b/test/app_test.dart
index 3f77f90..31ddb33 100644
--- a/test/app_test.dart
+++ b/test/app_test.dart
@@ -4,6 +4,7 @@ import 'package:flutter_test/flutter_test.dart';
 import 'package:hika_app/app.dart';
 import 'package:hika_app/core/config/flavor.dart';
 import 'package:hika_app/core/di/injection.dart';
+import 'package:hika_app/core/launcher/url_launcher_service.dart';
 import 'package:hika_app/core/router/shell_page.dart';
 import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
 import 'package:hika_app/features/app_config/presentation/bloc/splash_bloc.dart';
@@ -33,6 +34,8 @@ class _MockConnectivityBloc extends Mock implements ConnectivityBloc {
   Future<void> close() async {}
 }
 
+class _MockUrlLauncherService extends Mock implements UrlLauncherService {}
+
 class _MockSplashBloc extends Mock implements SplashBloc {
   @override
   SplashState get state => const SplashNavigate(SplashRoute.home);
@@ -54,7 +57,10 @@ void main() {
       sl
         ..registerLazySingleton<AppConfigBloc>(_MockAppConfigBloc.new)
         ..registerLazySingleton<ConnectivityBloc>(() => mockConnectivityBloc)
-        ..registerFactory<SplashBloc>(_MockSplashBloc.new);
+        ..registerFactory<SplashBloc>(_MockSplashBloc.new)
+        ..registerLazySingleton<UrlLauncherService>(
+          _MockUrlLauncherService.new,
+        );
     });
 
     tearDown(() => sl.reset());
diff --git a/test/core/widgets/hika_bottom_sheet_test.dart b/test/core/widgets/hika_bottom_sheet_test.dart
index 444671e..8b9c44f 100644
--- a/test/core/widgets/hika_bottom_sheet_test.dart
+++ b/test/core/widgets/hika_bottom_sheet_test.dart
@@ -51,6 +51,11 @@ void main() {
     child: child ?? const SizedBox(height: 100, child: Text(body)),
   );
 
+  Future<Object?> showUntitled() => showHikaBottomSheet(
+    context,
+    child: const SizedBox(height: 100, child: Text(body)),
+  );
+
   // A body taller than the screen.
   const tallBody = Column(
     children: [Text(body), SizedBox(height: 2000), Text('آخر السطر')],
@@ -285,6 +290,56 @@ void main() {
       expect(find.text(title), findsNothing);
     });
 
+    testWidgets('should show no close button when the title is null', (
+      tester,
+    ) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+      await pump(tester);
+
+      // Act
+      showUntitled().ignore();
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(find.text(body), findsOneWidget);
+      expect(find.bySemanticsLabel('إغلاق'), findsNothing);
+      semantics.dispose();
+    });
+
+    testWidgets('should put the body right under the handle when the title '
+        'is null', (tester) async {
+      // Arrange
+      await pump(tester);
+
+      // Act
+      showUntitled().ignore();
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(
+        tester.getTopLeft(find.text(body)).dy,
+        tester.getBottomLeft(handle()).dy,
+      );
+    });
+
+    testWidgets('should close when back is pressed and the title is null', (
+      tester,
+    ) async {
+      // Arrange
+      await pump(tester);
+      final result = showUntitled();
+      await tester.pumpAndSettle();
+
+      // Act
+      await tester.binding.handlePopRoute();
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(find.text(body), findsNothing);
+      expect(await result, isNull);
+    });
+
     testWidgets('should not animate when animations are disabled', (
       tester,
     ) async {
diff --git a/test/core/widgets/hika_illustration_test.dart b/test/core/widgets/hika_illustration_test.dart
index 6a9be5a..19c3ab6 100644
--- a/test/core/widgets/hika_illustration_test.dart
+++ b/test/core/widgets/hika_illustration_test.dart
@@ -41,6 +41,18 @@ void main() {
       expect((picture.width, picture.height), (120, 120));
     });
 
+    testWidgets('should render at 96 when size is sheet', (tester) async {
+      final picture = await pumpPicture(
+        tester,
+        const HikaIllustration(
+          HikaIllustrations.appUpdate,
+          size: HikaIllustrationSize.sheet,
+        ),
+      );
+
+      expect((picture.width, picture.height), (96, 96));
+    });
+
     testWidgets('should render at 140 when size is screen', (tester) async {
       final picture = await pumpPicture(
         tester,
diff --git a/test/features/app_config/presentation/pages/splash_page_test.dart b/test/features/app_config/presentation/pages/splash_page_test.dart
index cddea84..70cc8c4 100644
--- a/test/features/app_config/presentation/pages/splash_page_test.dart
+++ b/test/features/app_config/presentation/pages/splash_page_test.dart
@@ -4,15 +4,19 @@ import 'package:flutter/material.dart';
 import 'package:flutter_bloc/flutter_bloc.dart';
 import 'package:flutter_test/flutter_test.dart';
 import 'package:go_router/go_router.dart';
+import 'package:hika_app/core/error/failure.dart';
 import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/launcher/url_launcher_service.dart';
+import 'package:hika_app/core/result/api_result.dart';
 import 'package:hika_app/core/router/app_routes.dart';
 import 'package:hika_app/core/theme/hika_colors.dart';
 import 'package:hika_app/core/theme/hika_system_bars.dart';
 import 'package:hika_app/core/theme/hika_theme.dart';
-import 'package:hika_app/core/widgets/hika_button.dart';
 import 'package:hika_app/core/widgets/hika_illustration.dart';
 import 'package:hika_app/core/widgets/hika_logo.dart';
 import 'package:hika_app/core/widgets/hika_spinner.dart';
+import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
+import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
 import 'package:hika_app/features/app_config/presentation/bloc/splash_bloc.dart';
 import 'package:hika_app/features/app_config/presentation/pages/splash_page.dart';
 import 'package:mocktail/mocktail.dart';
@@ -52,7 +56,43 @@ class _MockStreamSplashBloc extends Mock implements SplashBloc {
   Future<void> close() async => _controller.close();
 }
 
-GoRouter _buildRouter(SplashBloc bloc) {
+class _MockAppConfigBloc extends Mock implements AppConfigBloc {
+  @override
+  AppConfigState get state => _loaded;
+
+  @override
+  Stream<AppConfigState> get stream => const Stream.empty();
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
+    minSupportedVersion: '1.0.0',
+    latestVersion: '2.0.0',
+    isUnderMaintenance: false,
+    androidStoreUrl: _androidUrl,
+    iosStoreUrl: _iosUrl,
+  ),
+);
+
+void _stubOpenStore(_MockUrlLauncherService launcher, ApiResult<void> result) {
+  when(
+    () => launcher.openStore(
+      androidUrl: any(named: 'androidUrl'),
+      iosUrl: any(named: 'iosUrl'),
+    ),
+  ).thenAnswer((_) async => result);
+}
+
+GoRouter _buildRouter(SplashBloc bloc, UrlLauncherService launcher) {
   return GoRouter(
     initialLocation: AppRoutes.splash,
     routes: [
@@ -60,7 +100,7 @@ GoRouter _buildRouter(SplashBloc bloc) {
         path: AppRoutes.splash,
         builder: (context, state) => BlocProvider<SplashBloc>.value(
           value: bloc,
-          child: const SplashPage(),
+          child: SplashPage(launcher: launcher),
         ),
       ),
       GoRoute(
@@ -89,20 +129,25 @@ Future<GoRouter> _pump(
   SplashBloc bloc, {
   bool settle = true,
   double textScale = 1,
+  UrlLauncherService? launcher,
 }) async {
-  final router = _buildRouter(bloc);
+  final router = _buildRouter(bloc, launcher ?? _MockUrlLauncherService());
   addTearDown(router.dispose);
+  // Above the router like in `App`: the sheet route reads it.
   await tester.pumpWidget(
-    MaterialApp.router(
-      locale: const Locale('ar'),
-      localizationsDelegates: AppLocalizations.localizationsDelegates,
-      supportedLocales: AppLocalizations.supportedLocales,
-      theme: HikaTheme.light(),
-      routerConfig: router,
-      builder: (context, child) => MediaQuery(
-        data: MediaQuery.of(context)
-            .copyWith(textScaler: TextScaler.linear(textScale)),
-        child: child!,
+    BlocProvider<AppConfigBloc>.value(
+      value: _MockAppConfigBloc(),
+      child: MaterialApp.router(
+        locale: const Locale('ar'),
+        localizationsDelegates: AppLocalizations.localizationsDelegates,
+        supportedLocales: AppLocalizations.supportedLocales,
+        theme: HikaTheme.light(),
+        routerConfig: router,
+        builder: (context, child) => MediaQuery(
+          data: MediaQuery.of(context)
+              .copyWith(textScaler: TextScaler.linear(textScale)),
+          child: child!,
+        ),
       ),
     ),
   );
@@ -292,61 +337,122 @@ void main() {
       },
     );
 
-    group('optional update dialog', () {
-      testWidgets('should show dialog when optional update available', (
-        tester,
-      ) async {
-        final bloc = _MockStreamSplashBloc();
-        addTearDown(bloc.close);
-        await _pump(tester, bloc);
+    group('optional update sheet', () {
+      late _MockUrlLauncherService launcher;
 
-        bloc.emitState(const SplashNavigate(SplashRoute.optionalUpdate));
-        await tester.pumpAndSettle();
-
-        expect(find.byType(Dialog), findsOneWidget);
+      setUp(() {
+        launcher = _MockUrlLauncherService();
       });
 
-      testWidgets('should continue to home when dialog dismissed', (
-        tester,
-      ) async {
+      /// Pumps the splash, opens the sheet, and makes a dismiss go home.
+      Future<(_MockStreamSplashBloc, GoRouter)> openSheet(
+        WidgetTester tester, {
+        double textScale = 1,
+      }) async {
         final bloc = _MockStreamSplashBloc();
         addTearDown(bloc.close);
         when(() => bloc.add(const DismissOptionalUpdate())).thenAnswer((_) {
           bloc.emitState(const SplashNavigate(SplashRoute.home));
         });
-
-        final router = await _pump(tester, bloc);
-
+        final router = await _pump(
+          tester,
+          bloc,
+          launcher: launcher,
+          textScale: textScale,
+        );
         bloc.emitState(const SplashNavigate(SplashRoute.optionalUpdate));
         await tester.pumpAndSettle();
+        return (bloc, router);
+      }
 
-        await tester.tap(find.byType(HikaButton).last);
+      testWidgets('should show sheet copy when optional update is available', (
+        tester,
+      ) async {
+        await openSheet(tester);
+
+        final illustration = tester.widget<HikaIllustration>(
+          find.byType(HikaIllustration),
+        );
+        expect(find.byType(BottomSheet), findsOneWidget);
+        expect(illustration.illustration, HikaIllustrations.appUpdate);
+        expect(illustration.size, HikaIllustrationSize.sheet);
+        expect(find.text(l10n.optionalUpdateTitle), findsOneWidget);
+        expect(find.text(l10n.optionalUpdateMessage), findsOneWidget);
+        expect(find.text(l10n.optionalUpdateButton), findsOneWidget);
+        expect(find.text(l10n.optionalUpdateLater), findsOneWidget);
+        expect(find.text(l10n.storeOpenFailed), findsNothing);
+      });
+
+      testWidgets('should continue to home when later is tapped', (
+        tester,
+      ) async {
+        final (bloc, router) = await openSheet(tester);
+
+        await tester.tap(find.text(l10n.optionalUpdateLater));
         await tester.pumpAndSettle();
 
         verify(() => bloc.add(const DismissOptionalUpdate())).called(1);
         expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
       });
 
-      testWidgets('should dispatch DismissOptionalUpdate when confirmed', (
+      testWidgets('should continue to home when back is pressed', (
         tester,
       ) async {
-        final bloc = _MockStreamSplashBloc();
-        addTearDown(bloc.close);
-        when(() => bloc.add(const DismissOptionalUpdate())).thenAnswer((_) {
-          bloc.emitState(const SplashNavigate(SplashRoute.home));
-        });
-
-        final router = await _pump(tester, bloc);
+        final (bloc, router) = await openSheet(tester);
 
-        bloc.emitState(const SplashNavigate(SplashRoute.optionalUpdate));
-        await tester.pumpAndSettle();
-
-        await tester.tap(find.byType(HikaButton).first);
+        await tester.binding.handlePopRoute();
         await tester.pumpAndSettle();
 
         verify(() => bloc.add(const DismissOptionalUpdate())).called(1);
         expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
       });
+
+      testWidgets(
+        'should open store with config links and keep sheet open when update is tapped',
+        (tester) async {
+          _stubOpenStore(launcher, const ApiSuccess(null));
+          final (bloc, _) = await openSheet(tester);
+
+          await tester.tap(find.text(l10n.optionalUpdateButton));
+          await tester.pumpAndSettle();
+
+          verify(
+            () => launcher.openStore(androidUrl: _androidUrl, iosUrl: _iosUrl),
+          ).called(1);
+          verifyNever(() => bloc.add(const DismissOptionalUpdate()));
+          expect(find.byType(BottomSheet), findsOneWidget);
+          expect(find.text(l10n.storeOpenFailed), findsNothing);
+        },
+      );
+
+      testWidgets('should show store error line when store cannot open', (
+        tester,
+      ) async {
+        _stubOpenStore(launcher, const ApiFailure(LaunchFailure()));
+        await openSheet(tester);
+
+        await tester.tap(find.text(l10n.optionalUpdateButton));
+        await tester.pumpAndSettle();
+
+        expect(find.byType(BottomSheet), findsOneWidget);
+        expect(find.text(l10n.storeOpenFailed), findsOneWidget);
+      });
+
+      testWidgets(
+        'should not overflow when sheet shows with error at 360 px and 130 % font',
+        (tester) async {
+          tester.view.physicalSize = const Size(360, 640);
+          tester.view.devicePixelRatio = 1;
+          addTearDown(tester.view.reset);
+          _stubOpenStore(launcher, const ApiFailure(LaunchFailure()));
+          await openSheet(tester, textScale: 1.3);
+
+          await tester.tap(find.text(l10n.optionalUpdateButton));
+          await tester.pumpAndSettle();
+
+          expect(tester.takeException(), isNull);
+        },
+      );
     });
   });
 }
````
