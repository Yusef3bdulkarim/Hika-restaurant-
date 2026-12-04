# app_shell-04-15 — Welcome per design (F3, F8)

## Problem
- The welcome page was a placeholder (wrong copy, one «ابدأ» button). It did not follow the design `M2-02-Welcome-C` (direction ج, text 1)
- The design has 3 buttons. Sign up and log in come in E3, so they need a temporary page now

## Assumptions
- Copy is taken from the design, then cleaned (no punctuation): «ساخن. سريع. هيكا.» → 3 lines «ساخن» «سريع» «هيكا». «…البيت، ونقاط…» → no comma
- Logo = `HikaLogoBadge` (56, from 04-12) in place of the design's logo image
- Spacing is rounded to tokens: 34 → `xxl` (32), 20 → `lg + xs`, 14 → `md` (12). The bottom gap under the buttons is `sm` (8) above the safe area
- «المتابعة دون حساب» uses `HikaButton.text` (it hugs its label and sits centered). The design button is full width, but it has no background, so it looks the same

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Headline 72/82 = local `display.copyWith` (user) | new `hero` token | only one screen uses it | if a second screen needs it, move it into a token then |
| Line under the headline = `body` 15/24 (user) | local 16/26 · new `bodyLarge` token | the closest existing token | 1 px smaller than the design |
| 2 routes `/register` and `/login` + `PlaceholderTabPage(message:)` showing «قريبا» (user) | routes without a message · one `/coming-soon` route | E3 only swaps the `builder`, and welcome does not change again | one optional parameter added to a core page |
| Auth buttons use `push` | `go` | back returns to welcome, and the first-launch flag stays unset | none for now (E3 decides what happens after login) |
| Headline = one `Text.rich` with `\n` and 3 ARB keys, inside `Semantics(header: true)` | 3 `Text` widgets · one key split on spaces | one header node read as one phrase, and the last line gets its own color | 3 keys for one phrase |
| `CustomScrollView` + `SliverFillRemaining(hasScrollBody: false)` | plain `Column` · `LayoutBuilder` + `ConstrainedBox` + `IntrinsicHeight` | buttons sit at the bottom on tall screens, and the page scrolls on small screens or with large font | slightly more widgets |

## Thinking steps
1. Read the design: the `-C` file only wraps `M2-02-Welcome` with `direction="type"`, so the real layout and copy table are in `M2-02-Welcome.dc.html`
2. Mapped every value to a token. Two text sizes had no token, so I asked the user (decision table)
3. Asked the user how to show the placeholder pages before E3
4. Split the page into `_Intro` and `_Actions` (small const widgets), with a sliver layout so 360 px at 130 % font does not overflow
5. Tests, then mutations: `header: false`, register → login, and no scroll view. Each one made a test fail

## Files
- `lib/features/app_config/presentation/pages/welcome_page.dart` — new layout, 3 buttons
- `lib/core/router/app_routes.dart` — `register` / `login` paths and names
- `lib/core/router/app_router.dart` — 2 placeholder routes (`dart format` also reflowed the `createRouter` signature)
- `lib/core/router/placeholder_tab_page.dart` — optional `message` for the body (falls back to `title`)
- `lib/core/l10n/app_ar.arb` — removed `welcomeTitle` / `welcomeSubtitle` / `welcomeStart`, added 7 welcome keys + `comingSoon`
- `test/features/app_config/presentation/pages/welcome_page_test.dart` · `test/core/router/app_router_test.dart` · `test/core/router/placeholder_tab_page_test.dart`

## Principles & patterns
- **Stable route, swappable page** — `/register` and `/login` exist now and E3 changes only the builder — overkill if the feature were never coming
- **Sliver fill-remaining** — "pinned to the bottom, but scrolls when too tall" — overkill when content always fits (a short dialog)
- **Local one-off style vs token** — a size used on one screen stays local — becomes wrong as soon as it is copied to a second screen
- **Semantics header over rich text** — one heading node for a multi-line, multi-color title

## Tests
- `should show logo headline line and three buttons` — design copy and all 3 actions are on screen
- `should mark headline as a header for screen readers` — headline is one header node with the full phrase
- `should mark first launch done when guest is tapped` — the guest path keeps the old `StartApp` flow
- `should push register page when create account is tapped` / `…login…` — the right route opens, and no `StartApp` is sent (the flag stays unset)
- `should not overflow and reach guest button at 360 / 430 px and 130 % font` — small screens scroll, and the last button can still be tapped
- `should show coming soon page when register / login is pushed` (router) — the real routes show title + «قريبا»
- `PlaceholderTabPage` — message shown when given, otherwise title (tabs keep their old look)
- Not tested: pixel spacing and colors (needs a golden test, not set up in this project). Checked by eye on device in the fix-round retest

## Quiz
1. Why does tapping «إنشاء حساب» use `push`, not `go`? What would change for the first-launch flag if it used `go`?
2. What does `hasScrollBody: false` do inside `SliverFillRemaining`, and why does `Spacer` work inside it?
3. When would you move the 72/82 headline into a `HikaTextStyles` token?
4. Why one `Text.rich` with `\n` instead of 3 `Text` widgets for the headline, from a screen reader's point of view?
5. E3 arrives: which files change to replace the «قريبا» pages, and which must not change?

## Diff
````diff
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index 94cf50e..baf00d4 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -226,17 +226,37 @@
   "@notFoundGoHome": {
     "description": "Button on the 404 page that navigates back to the home tab."
   },
-  "welcomeTitle": "أكلة زي ما إنت عايزها",
-  "@welcomeTitle": {
-    "description": "Welcome screen headline — direction ج text 1."
+  "welcomeHeadlineLine1": "ساخن",
+  "@welcomeHeadlineLine1": {
+    "description": "Welcome headline, line 1 of 3 (M2-02-Welcome-C, direction ج text 1)."
   },
-  "welcomeSubtitle": "بيتزا وفطير طازج كل يوم",
-  "@welcomeSubtitle": {
-    "description": "Welcome screen supporting tagline."
+  "welcomeHeadlineLine2": "سريع",
+  "@welcomeHeadlineLine2": {
+    "description": "Welcome headline, line 2 of 3."
   },
-  "welcomeStart": "ابدأ",
-  "@welcomeStart": {
-    "description": "Button on the welcome screen that starts the app."
+  "welcomeHeadlineLine3": "هيكا",
+  "@welcomeHeadlineLine3": {
+    "description": "Welcome headline, line 3 of 3 (drawn in the text color, not primary)."
+  },
+  "welcomeLine": "بيتزا وفطير حتى باب البيت ونقاط مع كل طلب",
+  "@welcomeLine": {
+    "description": "Welcome screen line under the headline."
+  },
+  "welcomeCreateAccount": "إنشاء حساب",
+  "@welcomeCreateAccount": {
+    "description": "Welcome primary button: opens sign up (placeholder until E3)."
+  },
+  "welcomeLogin": "تسجيل الدخول",
+  "@welcomeLogin": {
+    "description": "Welcome secondary button: opens log in (placeholder until E3)."
+  },
+  "welcomeGuest": "المتابعة دون حساب",
+  "@welcomeGuest": {
+    "description": "Welcome text button: continue as a guest to home."
+  },
+  "comingSoon": "قريبا",
+  "@comingSoon": {
+    "description": "Body of a placeholder page whose feature is not built yet."
   },
   "forceUpdateTitle": "يجب تحديث التطبيق",
   "@forceUpdateTitle": {
diff --git a/lib/core/router/app_router.dart b/lib/core/router/app_router.dart
index 149b082..ee36f45 100644
--- a/lib/core/router/app_router.dart
+++ b/lib/core/router/app_router.dart
@@ -22,7 +22,10 @@ import 'shell_page.dart';
 
 /// Called once by `App`, which owns and disposes the router.
 /// [overrideInitialLocation] is for tests only: bypasses the splash screen.
-GoRouter createRouter({required Flavor flavor, String? overrideInitialLocation}) {
+GoRouter createRouter({
+  required Flavor flavor,
+  String? overrideInitialLocation,
+}) {
   final isDev = flavor == Flavor.dev;
   return GoRouter(
     initialLocation: overrideInitialLocation ?? AppRoutes.splash,
@@ -53,6 +56,29 @@ GoRouter createRouter({required Flavor flavor, String? overrideInitialLocation})
         name: AppRoutes.maintenanceName,
         builder: (context, state) => const MaintenancePage(),
       ),
+      // Auth placeholders until E3.
+      GoRoute(
+        path: AppRoutes.register,
+        name: AppRoutes.registerName,
+        builder: (context, state) {
+          final l10n = AppLocalizations.of(context);
+          return PlaceholderTabPage(
+            title: l10n.welcomeCreateAccount,
+            message: l10n.comingSoon,
+          );
+        },
+      ),
+      GoRoute(
+        path: AppRoutes.login,
+        name: AppRoutes.loginName,
+        builder: (context, state) {
+          final l10n = AppLocalizations.of(context);
+          return PlaceholderTabPage(
+            title: l10n.welcomeLogin,
+            message: l10n.comingSoon,
+          );
+        },
+      ),
       StatefulShellRoute.indexedStack(
         builder: (context, state, shell) => ShellPage(shell: shell),
         branches: [
diff --git a/lib/core/router/app_routes.dart b/lib/core/router/app_routes.dart
index 7f9faa3..d9ae15a 100644
--- a/lib/core/router/app_routes.dart
+++ b/lib/core/router/app_routes.dart
@@ -28,6 +28,13 @@ abstract final class AppRoutes {
   static const maintenance = '/maintenance';
   static const maintenanceName = 'maintenance';
 
+  // Auth (E3 replaces the placeholder pages, paths stay).
+  static const register = '/register';
+  static const registerName = 'register';
+
+  static const login = '/login';
+  static const loginName = 'login';
+
   /// Dev flavor only.
   static const devGallery = '/dev/gallery';
   static const devGalleryName = 'devGallery';
diff --git a/lib/core/router/placeholder_tab_page.dart b/lib/core/router/placeholder_tab_page.dart
index 16cdc61..53aaa40 100644
--- a/lib/core/router/placeholder_tab_page.dart
+++ b/lib/core/router/placeholder_tab_page.dart
@@ -3,16 +3,18 @@ import 'package:flutter/material.dart';
 import '../widgets/hika_app_bar.dart';
 
 /// Temporary page used by each shell tab until the real feature is built (E3+).
+/// The body shows [message], or [title] when no message is given.
 class PlaceholderTabPage extends StatelessWidget {
-  const PlaceholderTabPage({required this.title, super.key});
+  const PlaceholderTabPage({required this.title, this.message, super.key});
 
   final String title;
+  final String? message;
 
   @override
   Widget build(BuildContext context) {
     return Scaffold(
       appBar: HikaAppBar(title: title),
-      body: Center(child: Text(title)),
+      body: Center(child: Text(message ?? title)),
     );
   }
 }
diff --git a/lib/features/app_config/presentation/pages/welcome_page.dart b/lib/features/app_config/presentation/pages/welcome_page.dart
index 011e3e6..866b615 100644
--- a/lib/features/app_config/presentation/pages/welcome_page.dart
+++ b/lib/features/app_config/presentation/pages/welcome_page.dart
@@ -4,6 +4,7 @@ import 'package:go_router/go_router.dart';
 
 import '../../../../core/l10n/generated/app_localizations.dart';
 import '../../../../core/router/app_routes.dart';
+import '../../../../core/theme/hika_radii.dart';
 import '../../../../core/theme/hika_spacing.dart';
 import '../../../../core/theme/hika_system_bars.dart';
 import '../../../../core/theme/theme_context.dart';
@@ -11,12 +12,12 @@ import '../../../../core/widgets/hika_button.dart';
 import '../../../../core/widgets/hika_logo.dart';
 import '../bloc/welcome_bloc.dart';
 
+/// First-launch welcome (`M2-02-Welcome-C`, direction ج text 1).
 class WelcomePage extends StatelessWidget {
   const WelcomePage({super.key});
 
   @override
   Widget build(BuildContext context) {
-    final l10n = AppLocalizations.of(context);
     return BlocListener<WelcomeBloc, WelcomeState>(
       listener: (context, state) {
         if (state is WelcomeNavigateHome) {
@@ -27,40 +28,132 @@ class WelcomePage extends StatelessWidget {
         value: HikaSystemBars.onLight,
         child: Scaffold(
           backgroundColor: context.colors.background,
-          body: SafeArea(
-            child: Padding(
-              padding: const EdgeInsets.symmetric(
-                horizontal: HikaSpacing.screenMargin,
-              ),
-              child: Column(
-                crossAxisAlignment: CrossAxisAlignment.stretch,
-                children: [
-                  const Spacer(),
-                  const Center(child: HikaLogo(width: 120)),
-                  const SizedBox(height: HikaSpacing.xl),
-                  Text(
-                    l10n.welcomeTitle,
-                    style: context.textStyles.h1,
-                    textAlign: TextAlign.center,
+          body: const SafeArea(
+            // Scrolls only when the content is taller than the screen
+            // (small phones, large font); otherwise the buttons sit at the bottom.
+            child: CustomScrollView(
+              slivers: [
+                SliverFillRemaining(
+                  hasScrollBody: false,
+                  child: Column(
+                    crossAxisAlignment: CrossAxisAlignment.stretch,
+                    children: [
+                      _Intro(),
+                      Spacer(),
+                      SizedBox(height: HikaSpacing.xl),
+                      _Actions(),
+                    ],
                   ),
-                  const SizedBox(height: HikaSpacing.sm),
-                  Text(
-                    l10n.welcomeSubtitle,
-                    style: context.textStyles.body,
-                    textAlign: TextAlign.center,
-                  ),
-                  const Spacer(),
-                  HikaButton.primary(
-                    label: l10n.welcomeStart,
-                    onPressed: () =>
-                        context.read<WelcomeBloc>().add(const StartApp()),
+                ),
+              ],
+            ),
+          ),
+        ),
+      ),
+    );
+  }
+}
+
+class _Intro extends StatelessWidget {
+  const _Intro();
+
+  /// Design size 72 / 82: a one-off hero size, kept local (not a token).
+  static const _headlineSize = 72.0;
+  static const _headlineHeight = 82.0;
+  static const _barWidth = 48.0;
+  static const _barHeight = 4.0;
+
+  @override
+  Widget build(BuildContext context) {
+    final l10n = AppLocalizations.of(context);
+    final colors = context.colors;
+    final textStyles = context.textStyles;
+    return Padding(
+      padding: const EdgeInsets.fromLTRB(
+        HikaSpacing.xl,
+        HikaSpacing.lg,
+        HikaSpacing.xl,
+        0,
+      ),
+      child: Column(
+        crossAxisAlignment: CrossAxisAlignment.start,
+        children: [
+          const HikaLogoBadge(),
+          const SizedBox(height: HikaSpacing.xxl),
+          Semantics(
+            header: true,
+            child: Text.rich(
+              TextSpan(
+                children: [
+                  TextSpan(text: '${l10n.welcomeHeadlineLine1}\n'),
+                  TextSpan(text: '${l10n.welcomeHeadlineLine2}\n'),
+                  TextSpan(
+                    text: l10n.welcomeHeadlineLine3,
+                    style: TextStyle(color: colors.textPrimary),
                   ),
-                  const SizedBox(height: HikaSpacing.lg),
                 ],
               ),
+              style: textStyles.display.copyWith(
+                fontSize: _headlineSize,
+                height: _headlineHeight / _headlineSize,
+                color: colors.primary,
+              ),
             ),
           ),
-        ),
+          const SizedBox(height: HikaSpacing.lg + HikaSpacing.xs),
+          Container(
+            width: _barWidth,
+            height: _barHeight,
+            decoration: BoxDecoration(
+              color: colors.primary,
+              borderRadius: BorderRadius.circular(HikaRadii.full),
+            ),
+          ),
+          const SizedBox(height: HikaSpacing.md),
+          Text(
+            l10n.welcomeLine,
+            style: textStyles.body.copyWith(color: colors.textSecondary),
+          ),
+        ],
+      ),
+    );
+  }
+}
+
+class _Actions extends StatelessWidget {
+  const _Actions();
+
+  @override
+  Widget build(BuildContext context) {
+    final l10n = AppLocalizations.of(context);
+    return Padding(
+      padding: const EdgeInsets.fromLTRB(
+        HikaSpacing.screenMargin,
+        0,
+        HikaSpacing.screenMargin,
+        HikaSpacing.sm,
+      ),
+      child: Column(
+        crossAxisAlignment: CrossAxisAlignment.stretch,
+        children: [
+          HikaButton.primary(
+            label: l10n.welcomeCreateAccount,
+            onPressed: () => context.push(AppRoutes.register),
+          ),
+          const SizedBox(height: HikaSpacing.sm),
+          HikaButton.secondary(
+            label: l10n.welcomeLogin,
+            onPressed: () => context.push(AppRoutes.login),
+          ),
+          const SizedBox(height: HikaSpacing.sm),
+          Center(
+            child: HikaButton.text(
+              label: l10n.welcomeGuest,
+              onPressed: () =>
+                  context.read<WelcomeBloc>().add(const StartApp()),
+            ),
+          ),
+        ],
       ),
     );
   }
diff --git a/test/core/router/app_router_test.dart b/test/core/router/app_router_test.dart
index 3751315..a6adf10 100644
--- a/test/core/router/app_router_test.dart
+++ b/test/core/router/app_router_test.dart
@@ -138,5 +138,29 @@ void main() {
       expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
       expect(find.bySemanticsLabel('رجوع'), findsNothing);
     });
+
+    testWidgets('should show coming soon page when register is pushed', (
+      tester,
+    ) async {
+      final router = await pumpRouter(tester, Flavor.prod);
+
+      unawaited(router.push(AppRoutes.register));
+      await tester.pumpAndSettle();
+
+      expect(find.text('إنشاء حساب'), findsOneWidget);
+      expect(find.text('قريبا'), findsOneWidget);
+    });
+
+    testWidgets('should show coming soon page when login is pushed', (
+      tester,
+    ) async {
+      final router = await pumpRouter(tester, Flavor.prod);
+
+      unawaited(router.push(AppRoutes.login));
+      await tester.pumpAndSettle();
+
+      expect(find.text('تسجيل الدخول'), findsOneWidget);
+      expect(find.text('قريبا'), findsOneWidget);
+    });
   });
 }
diff --git a/test/core/router/placeholder_tab_page_test.dart b/test/core/router/placeholder_tab_page_test.dart
new file mode 100644
index 0000000..c884b11
--- /dev/null
+++ b/test/core/router/placeholder_tab_page_test.dart
@@ -0,0 +1,41 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/router/placeholder_tab_page.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+
+Future<void> _pump(WidgetTester tester, PlaceholderTabPage page) {
+  return tester.pumpWidget(
+    MaterialApp(
+      locale: const Locale('ar'),
+      localizationsDelegates: AppLocalizations.localizationsDelegates,
+      supportedLocales: AppLocalizations.supportedLocales,
+      theme: HikaTheme.light(),
+      home: page,
+    ),
+  );
+}
+
+void main() {
+  group('PlaceholderTabPage', () {
+    testWidgets('should show message in the body when message is given', (
+      tester,
+    ) async {
+      await _pump(
+        tester,
+        const PlaceholderTabPage(title: 'تسجيل الدخول', message: 'قريبا'),
+      );
+
+      expect(find.text('تسجيل الدخول'), findsOneWidget);
+      expect(find.text('قريبا'), findsOneWidget);
+    });
+
+    testWidgets('should show title in the body when message is null', (
+      tester,
+    ) async {
+      await _pump(tester, const PlaceholderTabPage(title: 'القائمة'));
+
+      expect(find.text('القائمة'), findsNWidgets(2));
+    });
+  });
+}
diff --git a/test/features/app_config/presentation/pages/welcome_page_test.dart b/test/features/app_config/presentation/pages/welcome_page_test.dart
index fb6c93a..bb0ea55 100644
--- a/test/features/app_config/presentation/pages/welcome_page_test.dart
+++ b/test/features/app_config/presentation/pages/welcome_page_test.dart
@@ -6,7 +6,6 @@ import 'package:hika_app/core/l10n/generated/app_localizations.dart';
 import 'package:hika_app/core/router/app_routes.dart';
 import 'package:hika_app/core/theme/hika_system_bars.dart';
 import 'package:hika_app/core/theme/hika_theme.dart';
-import 'package:hika_app/core/widgets/hika_button.dart';
 import 'package:hika_app/core/widgets/hika_logo.dart';
 import 'package:hika_app/features/app_config/presentation/bloc/welcome_bloc.dart';
 import 'package:hika_app/features/app_config/presentation/pages/welcome_page.dart';
@@ -29,6 +28,11 @@ class _MockWelcomeBloc extends Mock implements WelcomeBloc {
   Future<void> close() async {}
 }
 
+const _headline = 'ساخن\nسريع\nهيكا';
+const _createAccount = 'إنشاء حساب';
+const _login = 'تسجيل الدخول';
+const _guest = 'المتابعة دون حساب';
+
 GoRouter _buildRouter(_MockWelcomeBloc bloc) {
   return GoRouter(
     initialLocation: AppRoutes.welcome,
@@ -44,11 +48,23 @@ GoRouter _buildRouter(_MockWelcomeBloc bloc) {
         path: AppRoutes.home,
         builder: (context, state) => const Scaffold(key: Key('home')),
       ),
+      GoRoute(
+        path: AppRoutes.register,
+        builder: (context, state) => const Scaffold(key: Key('register')),
+      ),
+      GoRoute(
+        path: AppRoutes.login,
+        builder: (context, state) => const Scaffold(key: Key('login')),
+      ),
     ],
   );
 }
 
-Future<GoRouter> _pump(WidgetTester tester, _MockWelcomeBloc bloc) async {
+Future<GoRouter> _pump(
+  WidgetTester tester,
+  _MockWelcomeBloc bloc, {
+  double textScale = 1,
+}) async {
   final router = _buildRouter(bloc);
   addTearDown(router.dispose);
   await tester.pumpWidget(
@@ -58,6 +74,11 @@ Future<GoRouter> _pump(WidgetTester tester, _MockWelcomeBloc bloc) async {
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
   await tester.pumpAndSettle();
@@ -70,12 +91,33 @@ void main() {
   });
 
   group('WelcomePage', () {
-    testWidgets('should show branding text and start button', (tester) async {
-      final bloc = _MockWelcomeBloc(const WelcomeInitial());
-      await _pump(tester, bloc);
+    testWidgets('should show logo headline line and three buttons', (
+      tester,
+    ) async {
+      await _pump(tester, _MockWelcomeBloc(const WelcomeInitial()));
+
+      expect(find.byType(HikaLogoBadge), findsOneWidget);
+      expect(find.text(_headline), findsOneWidget);
+      expect(
+        find.text('بيتزا وفطير حتى باب البيت ونقاط مع كل طلب'),
+        findsOneWidget,
+      );
+      expect(find.text(_createAccount), findsOneWidget);
+      expect(find.text(_login), findsOneWidget);
+      expect(find.text(_guest), findsOneWidget);
+    });
+
+    testWidgets('should mark headline as a header for screen readers', (
+      tester,
+    ) async {
+      final handle = tester.ensureSemantics();
+      await _pump(tester, _MockWelcomeBloc(const WelcomeInitial()));
 
-      expect(find.byType(HikaLogo), findsOneWidget);
-      expect(find.byType(HikaButton), findsOneWidget);
+      expect(
+        tester.getSemantics(find.text(_headline)),
+        matchesSemantics(label: _headline, isHeader: true),
+      );
+      handle.dispose();
     });
 
     testWidgets('should ask for dark status bar icons when shown', (
@@ -95,17 +137,64 @@ void main() {
       expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
     });
 
-    testWidgets('should mark first launch done when start tapped', (
+    testWidgets('should mark first launch done when guest is tapped', (
       tester,
     ) async {
       final bloc = _MockWelcomeBloc(const WelcomeInitial());
       when(() => bloc.add(any())).thenReturn(null);
       await _pump(tester, bloc);
 
-      await tester.tap(find.byType(HikaButton));
+      await tester.tap(find.text(_guest));
       await tester.pump();
 
       verify(() => bloc.add(const StartApp())).called(1);
     });
+
+    testWidgets('should push register page when create account is tapped', (
+      tester,
+    ) async {
+      final bloc = _MockWelcomeBloc(const WelcomeInitial());
+      await _pump(tester, bloc);
+
+      await tester.tap(find.text(_createAccount));
+      await tester.pumpAndSettle();
+
+      expect(find.byKey(const Key('register')), findsOneWidget);
+      verifyNever(() => bloc.add(any()));
+    });
+
+    testWidgets('should push login page when login is tapped', (tester) async {
+      final bloc = _MockWelcomeBloc(const WelcomeInitial());
+      await _pump(tester, bloc);
+
+      await tester.tap(find.text(_login));
+      await tester.pumpAndSettle();
+
+      expect(find.byKey(const Key('login')), findsOneWidget);
+      verifyNever(() => bloc.add(any()));
+    });
+
+    for (final width in [360.0, 430.0]) {
+      testWidgets(
+        'should not overflow and reach guest button at $width px and 130 % font',
+        (tester) async {
+          tester.view.physicalSize = Size(width, 640);
+          tester.view.devicePixelRatio = 1;
+          addTearDown(tester.view.reset);
+
+          final bloc = _MockWelcomeBloc(const WelcomeInitial());
+          when(() => bloc.add(any())).thenReturn(null);
+          await _pump(tester, bloc, textScale: 1.3);
+
+          await tester.ensureVisible(find.text(_guest));
+          await tester.pumpAndSettle();
+          await tester.tap(find.text(_guest));
+          await tester.pump();
+
+          expect(tester.takeException(), isNull);
+          verify(() => bloc.add(const StartApp())).called(1);
+        },
+      );
+    }
   });
 }
````
