# app_shell-04-12 — Splash UI per design

## Problem
- Splash showed a plain logo on `background`; design `M2-01-Splash` has 4 looks: brand (red), slow, offline, error (F3, F6)
- Bloc already emits `SplashLoading(isSlow)` and `SplashProblem(kind)` (04-10 / 04-11) — this task only draws them

## Assumptions
- `HikaLogoBadge.logoRatio = 0.7` — design PNG of the 56 circle logo not available, ratio picked to stay in the app icon safe zone
- Slow line position `Alignment(0, 0.39)` = design y 520 of 812, logo lift 40 above center — taken from the design frame
- Error message reuses `errorScreenMessage`, offline title reuses `offlineTitle` (same copy as the shared state views)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `HikaLogoBadge` in `core/widgets/hika_logo.dart` (user) | private widget in splash page | reused later in welcome (15) and maintenance / update (20) → `core/` rule | one extra file outside the plan list |
| `BlocBuilder` with `buildWhen: state is! SplashNavigate` | rebuild on every state | navigate state keeps the last look until the next page shows → no brand flash over a problem view | first build still needs a `SplashNavigate` case (exhaustive `switch`) |
| `switch` on sealed state in `builder` | `if` chain | compiler forces every state to have a look | none |
| Own problem layout, not `OfflineFullScreen` / `ErrorFullScreen` | reuse the 06-09 state views | design adds the logo badge on top and a full-width retry at the bottom | some layout code is close to 06-09 |
| Problem body in `Expanded` + `Center` + `SingleChildScrollView` | plain `Column` | 360 px × 130 % font overflowed without it (mutation checked) | none |
| `liveRegion` on slow line and problem body | no announcement | screen reader hears the change without focus moving | none |

## Thinking steps
1. Map each bloc state to a design frame (`M2-01-Splash`, `-Slow`, `-Offline`, `-Error`)
2. Check which logo fits: white 148 = `HikaLogo(color: onPrimary)`; 56 circle = no variant → raised it, user chose a `core` badge
3. Brand look: `Stack` with centered logo + aligned slow line, so the logo does not jump when the line appears
4. Problem look: badge top, scrollable centered content, retry pinned at the bottom
5. Tests per state + overflow matrix (2 widths × 3 states at 130 %)

## Files
- `lib/core/widgets/hika_logo.dart` — new `HikaLogoBadge` (primary circle + white full logo)
- `lib/features/app_config/presentation/pages/splash_page.dart` — `BlocBuilder` + private `_SplashBrand`, `_SlowLine`, `_SplashProblemView`
- `lib/core/l10n/app_ar.arb` — `splashSlow`, `splashOfflineMessage`, `splashErrorTitle`
- `test/core/widgets/hika_logo_test.dart` — badge tests
- `test/features/app_config/presentation/pages/splash_page_test.dart` — brand, slow, problem, retry, overflow tests

## Principles & patterns
- **Exhaustive `switch` on sealed states** — builder and problem copy record — overkill never for sealed states
- **Record destructuring** `(illustration, title, message)` — one switch picks all copy per kind — overkill for one value
- **`buildWhen`** — skip rebuilds for one-shot navigate states — overkill when every state has its own look
- **Rule of two → `core/`** — `HikaLogoBadge` — overkill if only one page would ever use it

## Tests
- `should show white logo 148 on primary when loading` — brand colors, size and spoken label
- `should hide slow line when loading is not slow` / `should show spinner and slow line when loading is slow` — the `isSlow` flag drives the UI
- `should show offline copy on background when offline` / `should show error copy when problem is error` — each kind picks its own illustration + copy
- `should add RetrySplash when retry is tapped` — button wires to the bloc
- `should not overflow when {slow, offline, error} at {360, 430} px and 130 % font` — 6 layout cases; removing the scroll fails offline 360
- `HikaLogoBadge` — default 56 primary circle, full logo in `onPrimary` at `logoRatio`
- Not tested: exact pixel position of logo / slow line (design constants, checked on device); `HikaLogoBadge` gallery section not added (decide when 15 / 20 reuse it)

## Quiz
1. Why does `buildWhen` skip `SplashNavigate`, and why does the `switch` still need a `SplashNavigate` case?
2. What would break on a 360 px phone at 130 % font if the problem body were not inside a `SingleChildScrollView`?
3. Why is `HikaLogoBadge` in `core/widgets` and not a private widget in the splash page?
4. Why are the slow tests pumped with `pump()` and not `pumpAndSettle()`?
5. What does `liveRegion: true` give a screen reader user here?

## Diff
````diff
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index 2f299ee..94cf50e 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -283,5 +283,17 @@
   "optionalUpdateLater": "لاحقا",
   "@optionalUpdateLater": {
     "description": "Cancel button in the optional update dialog to skip the update."
+  },
+  "splashSlow": "جار تجهيز القائمة",
+  "@splashSlow": {
+    "description": "Line under the splash spinner when loading takes longer than usual."
+  },
+  "splashOfflineMessage": "يحتاج التطبيق إلى اتصال بالإنترنت أول مرة لتحميل القائمة",
+  "@splashOfflineMessage": {
+    "description": "Message on the splash when the first launch has no internet (no saved data yet)."
+  },
+  "splashErrorTitle": "حدثت مشكلة أثناء التشغيل",
+  "@splashErrorTitle": {
+    "description": "Title on the splash when the first launch fails for a reason other than no internet."
   }
 }
diff --git a/lib/core/widgets/hika_logo.dart b/lib/core/widgets/hika_logo.dart
index 86f93bd..b38715a 100644
--- a/lib/core/widgets/hika_logo.dart
+++ b/lib/core/widgets/hika_logo.dart
@@ -47,3 +47,33 @@ class HikaLogo extends StatelessWidget {
     );
   }
 }
+
+/// The app icon look: the white [HikaLogoVariant.full] logo on a `primary`
+/// circle (design `M2-01-Splash` problem states, `M2-02-Welcome`). Decorative
+/// unless [semanticLabel] is given.
+class HikaLogoBadge extends StatelessWidget {
+  const HikaLogoBadge({this.size = 56, this.semanticLabel, super.key});
+
+  /// Diameter of the circle.
+  final double size;
+  final String? semanticLabel;
+
+  /// Logo width ÷ circle size: the logo stays inside the app icon's safe zone.
+  static const logoRatio = 0.7;
+
+  @override
+  Widget build(BuildContext context) {
+    final colors = context.colors;
+    return Container(
+      width: size,
+      height: size,
+      alignment: Alignment.center,
+      decoration: BoxDecoration(color: colors.primary, shape: BoxShape.circle),
+      child: HikaLogo(
+        width: size * logoRatio,
+        color: colors.onPrimary,
+        semanticLabel: semanticLabel,
+      ),
+    );
+  }
+}
diff --git a/lib/features/app_config/presentation/pages/splash_page.dart b/lib/features/app_config/presentation/pages/splash_page.dart
index 4c1ed54..ad43c13 100644
--- a/lib/features/app_config/presentation/pages/splash_page.dart
+++ b/lib/features/app_config/presentation/pages/splash_page.dart
@@ -6,9 +6,13 @@ import 'package:go_router/go_router.dart';
 
 import '../../../../core/l10n/generated/app_localizations.dart';
 import '../../../../core/router/app_routes.dart';
+import '../../../../core/theme/hika_spacing.dart';
 import '../../../../core/theme/theme_context.dart';
+import '../../../../core/widgets/hika_button.dart';
 import '../../../../core/widgets/hika_dialog.dart';
+import '../../../../core/widgets/hika_illustration.dart';
 import '../../../../core/widgets/hika_logo.dart';
+import '../../../../core/widgets/hika_spinner.dart';
 import '../bloc/splash_bloc.dart';
 
 class SplashPage extends StatefulWidget {
@@ -33,11 +37,14 @@ class _SplashPageState extends State<SplashPage> {
           _navigate(context, state.route);
         }
       },
-      child: Scaffold(
-        backgroundColor: context.colors.background,
-        body: const Center(
-          child: HikaLogo(width: 160),
-        ),
+      // A navigate state keeps the last look until the next page shows.
+      child: BlocBuilder<SplashBloc, SplashState>(
+        buildWhen: (_, state) => state is! SplashNavigate,
+        builder: (context, state) => switch (state) {
+          SplashLoading(:final isSlow) => _SplashBrand(isSlow: isSlow),
+          SplashNavigate() => const _SplashBrand(isSlow: false),
+          SplashProblem(:final kind) => _SplashProblemView(kind: kind),
+        },
       ),
     );
   }
@@ -70,3 +77,152 @@ class _SplashPageState extends State<SplashPage> {
     context.read<SplashBloc>().add(const DismissOptionalUpdate());
   }
 }
+
+/// `M2-01-Splash` normal + slow: white logo on `primary`.
+class _SplashBrand extends StatelessWidget {
+  const _SplashBrand({required this.isSlow});
+
+  final bool isSlow;
+
+  static const _logoWidth = 148.0;
+
+  /// Design: the logo sits 40 above the center.
+  static const _logoLift = 40.0;
+
+  /// Design: the slow line starts at 520 of 812.
+  static const _slowAlignment = Alignment(0, 0.39);
+
+  @override
+  Widget build(BuildContext context) {
+    final colors = context.colors;
+    return Scaffold(
+      backgroundColor: colors.primary,
+      body: Stack(
+        children: [
+          Center(
+            child: Padding(
+              padding: const EdgeInsets.only(bottom: _logoLift),
+              child: HikaLogo(
+                width: _logoWidth,
+                color: colors.onPrimary,
+                semanticLabel: AppLocalizations.of(context).appTitle,
+              ),
+            ),
+          ),
+          if (isSlow)
+            const Align(alignment: _slowAlignment, child: _SlowLine()),
+        ],
+      ),
+    );
+  }
+}
+
+class _SlowLine extends StatelessWidget {
+  const _SlowLine();
+
+  @override
+  Widget build(BuildContext context) {
+    final color = context.colors.onPrimary;
+    return Semantics(
+      liveRegion: true,
+      child: Column(
+        mainAxisSize: MainAxisSize.min,
+        children: [
+          ExcludeSemantics(
+            child: HikaSpinner(size: 28, color: color, trackOpacity: 0.3),
+          ),
+          const SizedBox(height: HikaSpacing.md),
+          Padding(
+            padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.xl),
+            child: Text(
+              AppLocalizations.of(context).splashSlow,
+              style: context.textStyles.bodyStrong.copyWith(color: color),
+              textAlign: TextAlign.center,
+            ),
+          ),
+        ],
+      ),
+    );
+  }
+}
+
+/// `M2-01-Splash-Offline` / `-Error`: first launch could not load the config.
+class _SplashProblemView extends StatelessWidget {
+  const _SplashProblemView({required this.kind});
+
+  final SplashProblemKind kind;
+
+  @override
+  Widget build(BuildContext context) {
+    final l10n = AppLocalizations.of(context);
+    final colors = context.colors;
+    final textStyles = context.textStyles;
+    final (illustration, title, message) = switch (kind) {
+      SplashProblemKind.offline => (
+        HikaIllustrations.offline,
+        l10n.offlineTitle,
+        l10n.splashOfflineMessage,
+      ),
+      SplashProblemKind.error => (
+        HikaIllustrations.serverError,
+        l10n.splashErrorTitle,
+        l10n.errorScreenMessage,
+      ),
+    };
+
+    return Scaffold(
+      backgroundColor: colors.background,
+      body: SafeArea(
+        child: Padding(
+          padding: const EdgeInsets.fromLTRB(
+            HikaSpacing.xl,
+            HikaSpacing.lg,
+            HikaSpacing.xl,
+            HikaSpacing.xl,
+          ),
+          child: Column(
+            children: [
+              const HikaLogoBadge(),
+              Expanded(
+                child: Center(
+                  child: SingleChildScrollView(
+                    child: Semantics(
+                      liveRegion: true,
+                      child: Column(
+                        children: [
+                          HikaIllustration(illustration),
+                          const SizedBox(height: HikaSpacing.md),
+                          Semantics(
+                            header: true,
+                            child: Text(
+                              title,
+                              style: textStyles.h1,
+                              textAlign: TextAlign.center,
+                            ),
+                          ),
+                          const SizedBox(height: HikaSpacing.md),
+                          Text(
+                            message,
+                            style: textStyles.body.copyWith(
+                              color: colors.textSecondary,
+                            ),
+                            textAlign: TextAlign.center,
+                          ),
+                        ],
+                      ),
+                    ),
+                  ),
+                ),
+              ),
+              HikaButton.primary(
+                label: l10n.retry,
+                onPressed: () =>
+                    context.read<SplashBloc>().add(const RetrySplash()),
+              ),
+            ],
+          ),
+        ),
+      ),
+    );
+  }
+}
diff --git a/test/core/widgets/hika_logo_test.dart b/test/core/widgets/hika_logo_test.dart
index 52e3781..8263859 100644
--- a/test/core/widgets/hika_logo_test.dart
+++ b/test/core/widgets/hika_logo_test.dart
@@ -53,4 +53,36 @@ void main() {
       expect(picture.excludeFromSemantics, isTrue);
     });
   });
+
+  group('HikaLogoBadge', () {
+    Future<void> pumpBadge(WidgetTester tester) => tester.pumpWidget(
+      MaterialApp(
+        theme: HikaTheme.light(),
+        home: const Center(child: HikaLogoBadge()),
+      ),
+    );
+
+    testWidgets('should draw a primary circle of 56 when no size is given', (
+      tester,
+    ) async {
+      await pumpBadge(tester);
+
+      final box = tester.widget<Container>(find.byType(Container));
+      final decoration = box.decoration! as BoxDecoration;
+      expect(tester.getSize(find.byType(HikaLogoBadge)), const Size(56, 56));
+      expect(decoration.shape, BoxShape.circle);
+      expect(decoration.color, HikaColors.light.primary);
+    });
+
+    testWidgets('should draw the full logo in onPrimary inside the circle', (
+      tester,
+    ) async {
+      await pumpBadge(tester);
+
+      final logo = tester.widget<HikaLogo>(find.byType(HikaLogo));
+      expect(logo.variant, HikaLogoVariant.full);
+      expect(logo.color, HikaColors.light.onPrimary);
+      expect(logo.width, 56 * HikaLogoBadge.logoRatio);
+    });
+  });
 }
diff --git a/test/features/app_config/presentation/pages/splash_page_test.dart b/test/features/app_config/presentation/pages/splash_page_test.dart
index e8da0a8..8c3fa88 100644
--- a/test/features/app_config/presentation/pages/splash_page_test.dart
+++ b/test/features/app_config/presentation/pages/splash_page_test.dart
@@ -6,9 +6,12 @@ import 'package:flutter_test/flutter_test.dart';
 import 'package:go_router/go_router.dart';
 import 'package:hika_app/core/l10n/generated/app_localizations.dart';
 import 'package:hika_app/core/router/app_routes.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
 import 'package:hika_app/core/theme/hika_theme.dart';
 import 'package:hika_app/core/widgets/hika_button.dart';
+import 'package:hika_app/core/widgets/hika_illustration.dart';
 import 'package:hika_app/core/widgets/hika_logo.dart';
+import 'package:hika_app/core/widgets/hika_spinner.dart';
 import 'package:hika_app/features/app_config/presentation/bloc/splash_bloc.dart';
 import 'package:hika_app/features/app_config/presentation/pages/splash_page.dart';
 import 'package:mocktail/mocktail.dart';
@@ -29,7 +32,8 @@ class _MockSplashBloc extends Mock implements SplashBloc {
 }
 
 class _MockStreamSplashBloc extends Mock implements SplashBloc {
-  _MockStreamSplashBloc() : _controller = StreamController<SplashState>.broadcast();
+  _MockStreamSplashBloc()
+    : _controller = StreamController<SplashState>.broadcast();
 
   final StreamController<SplashState> _controller;
 
@@ -76,7 +80,13 @@ GoRouter _buildRouter(SplashBloc bloc) {
   );
 }
 
-Future<GoRouter> _pump(WidgetTester tester, SplashBloc bloc) async {
+/// [settle] is false for the slow state: its spinner never settles.
+Future<GoRouter> _pump(
+  WidgetTester tester,
+  SplashBloc bloc, {
+  bool settle = true,
+  double textScale = 1,
+}) async {
   final router = _buildRouter(bloc);
   addTearDown(router.dispose);
   await tester.pumpWidget(
@@ -86,18 +96,32 @@ Future<GoRouter> _pump(WidgetTester tester, SplashBloc bloc) async {
       supportedLocales: AppLocalizations.supportedLocales,
       theme: HikaTheme.light(),
       routerConfig: router,
+      builder: (context, child) => MediaQuery(
+        data: MediaQuery.of(context)
+            .copyWith(textScaler: TextScaler.linear(textScale)),
+        child: child!,
+      ),
     ),
   );
-  await tester.pumpAndSettle();
+  if (settle) {
+    await tester.pumpAndSettle();
+  } else {
+    await tester.pump();
+  }
   return router;
 }
 
+Color? _scaffoldColor(WidgetTester tester) =>
+    tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor;
+
 void main() {
   setUpAll(() {
     registerFallbackValue(const DismissOptionalUpdate());
   });
 
   group('SplashPage', () {
+    final l10n = lookupAppLocalizations(const Locale('ar'));
+
     testWidgets('should show HikaLogo when splash loads', (tester) async {
       final bloc = _MockSplashBloc(const SplashLoading());
       await _pump(tester, bloc);
@@ -105,32 +129,151 @@ void main() {
       expect(find.byType(HikaLogo), findsOneWidget);
     });
 
-    testWidgets('should navigate to home when SplashBloc emits home',
-        (tester) async {
-      final bloc = _MockSplashBloc(const SplashNavigate(SplashRoute.home));
-      final router = await _pump(tester, bloc);
+    group('brand look', () {
+      testWidgets('should show white logo 148 on primary when loading', (
+        tester,
+      ) async {
+        await _pump(tester, _MockSplashBloc(const SplashLoading()));
+
+        final logo = tester.widget<HikaLogo>(find.byType(HikaLogo));
+        expect(_scaffoldColor(tester), HikaColors.light.primary);
+        expect(logo.width, 148);
+        expect(logo.color, HikaColors.light.onPrimary);
+        expect(logo.semanticLabel, l10n.appTitle);
+      });
 
-      expect(
-        router.routeInformationProvider.value.uri.path,
-        AppRoutes.home,
-      );
+      testWidgets('should hide slow line when loading is not slow', (
+        tester,
+      ) async {
+        await _pump(tester, _MockSplashBloc(const SplashLoading()));
+
+        expect(find.text(l10n.splashSlow), findsNothing);
+        expect(find.byType(HikaSpinner), findsNothing);
+      });
+
+      testWidgets('should show spinner and slow line when loading is slow', (
+        tester,
+      ) async {
+        await _pump(
+          tester,
+          _MockSplashBloc(const SplashLoading(isSlow: true)),
+          settle: false,
+        );
+
+        expect(find.text(l10n.splashSlow), findsOneWidget);
+        expect(find.byType(HikaSpinner), findsOneWidget);
+      });
     });
 
-    testWidgets('should navigate to forceUpdate when SplashBloc emits forceUpdate',
-        (tester) async {
-      final bloc =
-          _MockSplashBloc(const SplashNavigate(SplashRoute.forceUpdate));
+    group('problem states', () {
+      testWidgets('should show offline copy on background when offline', (
+        tester,
+      ) async {
+        await _pump(
+          tester,
+          _MockSplashBloc(const SplashProblem(SplashProblemKind.offline)),
+        );
+
+        final illustration = tester.widget<HikaIllustration>(
+          find.byType(HikaIllustration),
+        );
+        expect(_scaffoldColor(tester), HikaColors.light.background);
+        expect(find.byType(HikaLogoBadge), findsOneWidget);
+        expect(illustration.illustration, HikaIllustrations.offline);
+        expect(find.text(l10n.offlineTitle), findsOneWidget);
+        expect(find.text(l10n.splashOfflineMessage), findsOneWidget);
+        expect(find.text(l10n.retry), findsOneWidget);
+      });
+
+      testWidgets('should show error copy when problem is error', (
+        tester,
+      ) async {
+        await _pump(
+          tester,
+          _MockSplashBloc(const SplashProblem(SplashProblemKind.error)),
+        );
+
+        final illustration = tester.widget<HikaIllustration>(
+          find.byType(HikaIllustration),
+        );
+        expect(illustration.illustration, HikaIllustrations.serverError);
+        expect(find.text(l10n.splashErrorTitle), findsOneWidget);
+        expect(find.text(l10n.errorScreenMessage), findsOneWidget);
+        expect(find.text(l10n.retry), findsOneWidget);
+      });
+
+      testWidgets('should add RetrySplash when retry is tapped', (
+        tester,
+      ) async {
+        final bloc = _MockSplashBloc(
+          const SplashProblem(SplashProblemKind.offline),
+        );
+        await _pump(tester, bloc);
+
+        await tester.tap(find.text(l10n.retry));
+        await tester.pump();
+
+        verify(() => bloc.add(const RetrySplash())).called(1);
+      });
+    });
+
+    group('layout', () {
+      const states = <String, SplashState>{
+        'slow': SplashLoading(isSlow: true),
+        'offline': SplashProblem(SplashProblemKind.offline),
+        'error': SplashProblem(SplashProblemKind.error),
+      };
+      for (final width in [360.0, 430.0]) {
+        for (final MapEntry(key: name, value: state) in states.entries) {
+          testWidgets(
+            'should not overflow when $name at $width px and 130 % font',
+            (tester) async {
+              tester.view.physicalSize = Size(width, 640);
+              tester.view.devicePixelRatio = 1;
+              addTearDown(tester.view.reset);
+
+              await _pump(
+                tester,
+                _MockSplashBloc(state),
+                settle: false,
+                textScale: 1.3,
+              );
+
+              expect(tester.takeException(), isNull);
+            },
+          );
+        }
+      }
+    });
+
+    testWidgets('should navigate to home when SplashBloc emits home', (
+      tester,
+    ) async {
+      final bloc = _MockSplashBloc(const SplashNavigate(SplashRoute.home));
       final router = await _pump(tester, bloc);
 
-      expect(
-        router.routeInformationProvider.value.uri.path,
-        AppRoutes.forceUpdate,
-      );
+      expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
     });
 
+    testWidgets(
+      'should navigate to forceUpdate when SplashBloc emits forceUpdate',
+      (tester) async {
+        final bloc = _MockSplashBloc(
+          const SplashNavigate(SplashRoute.forceUpdate),
+        );
+        final router = await _pump(tester, bloc);
+
+        expect(
+          router.routeInformationProvider.value.uri.path,
+          AppRoutes.forceUpdate,
+        );
+      },
+    );
+
     group('optional update dialog', () {
-      testWidgets('should show dialog when optional update available',
-          (tester) async {
+      testWidgets('should show dialog when optional update available', (
+        tester,
+      ) async {
         final bloc = _MockStreamSplashBloc();
         addTearDown(bloc.close);
         await _pump(tester, bloc);
@@ -141,8 +284,9 @@ void main() {
         expect(find.byType(Dialog), findsOneWidget);
       });
 
-      testWidgets('should continue to home when dialog dismissed',
-          (tester) async {
+      testWidgets('should continue to home when dialog dismissed', (
+        tester,
+      ) async {
         final bloc = _MockStreamSplashBloc();
         addTearDown(bloc.close);
         when(() => bloc.add(const DismissOptionalUpdate())).thenAnswer((_) {
@@ -158,14 +302,12 @@ void main() {
         await tester.pumpAndSettle();
 
         verify(() => bloc.add(const DismissOptionalUpdate())).called(1);
-        expect(
-          router.routeInformationProvider.value.uri.path,
-          AppRoutes.home,
-        );
+        expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
       });
 
-      testWidgets('should dispatch DismissOptionalUpdate when confirmed',
-          (tester) async {
+      testWidgets('should dispatch DismissOptionalUpdate when confirmed', (
+        tester,
+      ) async {
         final bloc = _MockStreamSplashBloc();
         addTearDown(bloc.close);
         when(() => bloc.add(const DismissOptionalUpdate())).thenAnswer((_) {
@@ -181,10 +323,7 @@ void main() {
         await tester.pumpAndSettle();
 
         verify(() => bloc.add(const DismissOptionalUpdate())).called(1);
-        expect(
-          router.routeInformationProvider.value.uri.path,
-          AppRoutes.home,
-        );
+        expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
       });
     });
   });
````
