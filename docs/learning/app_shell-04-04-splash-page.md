# app_shell-04-04 — Splash screen UI + router wiring

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- إظهار الـ Splash screen فعليًا للمستخدم: `SplashPage` تبعت `StartSplash`، تستنى `SplashNavigate`، وتتنقل للـ route المناسب.
- ربط الـ router: `/splash` كـ `initialLocation` في الـ production، مع فتحة test لتجاوزها.

## Assumptions
- الـ `SplashPage` لا تعمل animation للـ logo — يجي في task لاحقة لو الـ design احتاجها.
- `optionalUpdate` لسه ما فيهوش navigation — task 07 هتعمل dialog.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `StatefulWidget` عشان `initState` | `BlocProvider.create` callback يبعت الـ event | `initState` هو الـ standard لبعت one-shot events عند build | يحتاج `StatefulWidget` حتى لو الـ widget بسيطة |
| `BlocListener` للـ navigation | `BlocBuilder` + conditional | Listener = side effects فقط، Builder = rebuild؛ navigation هي side effect | — |
| `overrideInitialLocation` في `createRouter` | register all splash routes in test routers | parameter واضح + documented، ما بيكسرش routes تانية | الـ parameter ظاهر في production API (nullable + optional) |
| `BlocProvider<SplashBloc>.value` بدل `.value` | `BlocProvider.value` | type inference بتاع Dart بيستخدم `_MockSplashBloc` مش `SplashBloc`؛ الـ explicit type يحل الـ problem | Verbosity أكتر شوية |

## Thinking steps
1. `SplashPage` محتاجة `initState` تبعت فيه `StartSplash` → `StatefulWidget`.
2. الـ navigation هي side effect → `BlocListener` مش `BlocBuilder`.
3. `switch` على `SplashRoute` exhaustive → لو اتضافت قيمة جديدة، الـ compiler هيلفت نظر.
4. الـ router بدأ بـ `initialLocation: AppRoutes.home` → لازم يتغير لـ `/splash`، لكن tests القديمة كانت بتحسب إن الـ home هي الـ initial.
5. الحل: `overrideInitialLocation` optional parameter في `createRouter` → tests القديمة تبعت `AppRoutes.home`، الـ production تبعت `AppRoutes.splash`.
6. `app_test.dart` بيحمّل `createRouter` اللي بيحاول يخلق `SplashBloc` من `sl` → لازم نسجل mock في setUp.
7. `BlocProvider.value(value: bloc)` في test بيستنتج type `_MockSplashBloc` → `BlocProvider<SplashBloc>.value` هو الحل.

## Files
- [lib/features/app_config/presentation/pages/splash_page.dart](lib/features/app_config/presentation/pages/splash_page.dart) — الـ Splash screen: `initState` بتبعت `StartSplash`، `BlocListener` بيعمل navigation
- [lib/core/router/app_router.dart](lib/core/router/app_router.dart) — أضاف `/splash` route + `overrideInitialLocation` parameter
- [test/features/app_config/presentation/pages/splash_page_test.dart](test/features/app_config/presentation/pages/splash_page_test.dart) — 3 widget tests للـ splash page
- [test/app_test.dart](test/app_test.dart) — أضاف `_MockSplashBloc` في DI setup
- [test/core/router/app_router_test.dart](test/core/router/app_router_test.dart) — `overrideInitialLocation: AppRoutes.home`
- [test/core/router/not_found_page_test.dart](test/core/router/not_found_page_test.dart) — `overrideInitialLocation: AppRoutes.home`
- [test/core/router/shell_page_test.dart](test/core/router/shell_page_test.dart) — `overrideInitialLocation: AppRoutes.home`

## Principles & patterns
- **BlocListener for side effects** — navigation في `listener` مش في `build` — overkill لو الـ state بيغير الـ UI بس (يبقى `BlocBuilder`)
- **Test seam (optional parameter)** — `overrideInitialLocation` بتفصل الـ test concern عن الـ production path — overkill لو عندك route واحدة ومش محتاج تعمل integration tests
- **Exhaustive switch on sealed class** — الـ compiler بيضمن إنك ما نسيتش case جديدة — overkill لو الـ enum بيتغير كتير وكل case بتعمل نفس الحاجة
- **BlocProvider\<T\>.value explicit type** — مطلوب لما الـ value هو mock subclass → Dart type inference بتستنتج الـ mock type مش الـ base

## Tests
- `should show HikaLogo when splash loads` — يتأكد إن الـ UI بيتعرض لما الـ state هو `SplashLoading`
- `should navigate to home when SplashBloc emits home` — يتأكد إن الـ `BlocListener` بيعمل `context.go(AppRoutes.home)` صح
- `should navigate to forceUpdate when SplashBloc emits forceUpdate` — نفس المنطق لأهم gate (force update = أخطر case)
- **Cases مش متستش:** maintenance و welcome navigation — نفس المنطق بالظبط زي forceUpdate، testing one is sufficient. optionalUpdate — intentionally empty until task 07.

## Quiz
1. ليه `BlocListener` وليس `BlocBuilder` للـ navigation؟
2. لو كتبت `BlocProvider.value(value: mockBloc, child: const SplashPage())` وفشل الـ test بـ "Could not find Provider\<SplashBloc\>"، إيه السبب وإيه الحل؟
3. `overrideInitialLocation` بيحل مشكلة إيه بالظبط؟ وإيه البديل اللي كان ممكن يشتغل؟
4. لو أضفت `SplashRoute.onboarding` للـ enum، ماذا يحدث في `_navigate` وليه؟
5. ليه `initState` هو المكان الصح لبعت `StartSplash` مش `build`؟

## Diff
<!-- Code + tests only (no docs, no generated l10n).
     git diff HEAD -- lib/core/router/app_router.dart lib/features/app_config/presentation/pages/ test/app_test.dart test/core/router/ test/features/app_config/presentation/pages/ ':!lib/core/l10n/generated' -->

````diff
diff --git a/lib/core/router/app_router.dart b/lib/core/router/app_router.dart
index 1d5214d..02b31f2 100644
--- a/lib/core/router/app_router.dart
+++ b/lib/core/router/app_router.dart
@@ -2,10 +2,14 @@
 // push = detail pages opened on top of a tab (context.push — back button works)
 // goNamed = preferred for named shell-level destinations
 
+import 'package:flutter_bloc/flutter_bloc.dart';
 import 'package:go_router/go_router.dart';
 
+import '../../features/app_config/presentation/bloc/splash_bloc.dart';
+import '../../features/app_config/presentation/pages/splash_page.dart';
 import '../config/flavor.dart';
 import '../dev/design_gallery/design_gallery_page.dart';
+import '../di/injection.dart';
 import '../l10n/generated/app_localizations.dart';
 import 'app_routes.dart';
 import 'not_found_page.dart';
@@ -13,11 +17,20 @@ import 'placeholder_tab_page.dart';
 import 'shell_page.dart';
 
 /// Called once by `App`, which owns and disposes the router.
-GoRouter createRouter({required Flavor flavor}) {
+/// [overrideInitialLocation] is for tests only: bypasses the splash screen.
+GoRouter createRouter({required Flavor flavor, String? overrideInitialLocation}) {
   final isDev = flavor == Flavor.dev;
   return GoRouter(
-    initialLocation: AppRoutes.home,
+    initialLocation: overrideInitialLocation ?? AppRoutes.splash,
     routes: [
+      GoRoute(
+        path: AppRoutes.splash,
+        name: AppRoutes.splashName,
+        builder: (context, state) => BlocProvider(
+          create: (_) => sl<SplashBloc>(),
+          child: const SplashPage(),
+        ),
+      ),
       StatefulShellRoute.indexedStack(
         builder: (context, state, shell) => ShellPage(shell: shell),
         branches: [
diff --git a/lib/features/app_config/presentation/pages/splash_page.dart b/lib/features/app_config/presentation/pages/splash_page.dart
new file mode 100644
index 0000000..6e58381
--- /dev/null
+++ b/lib/features/app_config/presentation/pages/splash_page.dart
@@ -0,0 +1,56 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_bloc/flutter_bloc.dart';
+import 'package:go_router/go_router.dart';
+
+import '../../../../core/router/app_routes.dart';
+import '../../../../core/theme/theme_context.dart';
+import '../../../../core/widgets/hika_logo.dart';
+import '../bloc/splash_bloc.dart';
+
+class SplashPage extends StatefulWidget {
+  const SplashPage({super.key});
+
+  @override
+  State<SplashPage> createState() => _SplashPageState();
+}
+
+class _SplashPageState extends State<SplashPage> {
+  @override
+  void initState() {
+    super.initState();
+    context.read<SplashBloc>().add(const StartSplash());
+  }
+
+  @override
+  Widget build(BuildContext context) {
+    return BlocListener<SplashBloc, SplashState>(
+      listener: (context, state) {
+        if (state is SplashNavigate) {
+          _navigate(context, state.route);
+        }
+      },
+      child: Scaffold(
+        backgroundColor: context.colors.background,
+        body: const Center(
+          child: HikaLogo(width: 160),
+        ),
+      ),
+    );
+  }
+
+  void _navigate(BuildContext context, SplashRoute route) {
+    switch (route) {
+      case SplashRoute.home:
+        context.go(AppRoutes.home);
+      case SplashRoute.welcome:
+        context.go(AppRoutes.welcome);
+      case SplashRoute.forceUpdate:
+        context.go(AppRoutes.forceUpdate);
+      case SplashRoute.maintenance:
+        context.go(AppRoutes.maintenance);
+      case SplashRoute.optionalUpdate:
+        // Task 07: show optional update dialog.
+        break;
+    }
+  }
+}
diff --git a/test/app_test.dart b/test/app_test.dart
index 2345b30..0f4e324 100644
--- a/test/app_test.dart
+++ b/test/app_test.dart
@@ -6,6 +6,7 @@ import 'package:hika_app/core/config/flavor.dart';
 import 'package:hika_app/core/di/injection.dart';
 import 'package:hika_app/core/router/shell_page.dart';
 import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
+import 'package:hika_app/features/app_config/presentation/bloc/splash_bloc.dart';
 import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
 import 'package:mocktail/mocktail.dart';
 
@@ -31,6 +32,18 @@ class _MockConnectivityBloc extends Mock implements ConnectivityBloc {
   Future<void> close() async {}
 }
 
+class _MockSplashBloc extends Mock implements SplashBloc {
+  @override
+  SplashState get state => const SplashNavigate(SplashRoute.home);
+
+  @override
+  Stream<SplashState> get stream =>
+      Stream.value(const SplashNavigate(SplashRoute.home));
+
+  @override
+  Future<void> close() async {}
+}
+
 void main() {
   group('App', () {
     late _MockConnectivityBloc mockConnectivityBloc;
@@ -39,7 +52,8 @@ void main() {
       mockConnectivityBloc = _MockConnectivityBloc();
       sl
         ..registerLazySingleton<AppConfigBloc>(_MockAppConfigBloc.new)
-        ..registerLazySingleton<ConnectivityBloc>(() => mockConnectivityBloc);
+        ..registerLazySingleton<ConnectivityBloc>(() => mockConnectivityBloc)
+        ..registerFactory<SplashBloc>(_MockSplashBloc.new);
     });
 
     tearDown(() => sl.reset());
diff --git a/test/core/router/app_router_test.dart b/test/core/router/app_router_test.dart
index 28b8cc1..3751315 100644
--- a/test/core/router/app_router_test.dart
+++ b/test/core/router/app_router_test.dart
@@ -29,7 +29,10 @@ class _MockConnectivityBloc extends Mock implements ConnectivityBloc {
 
 void main() {
   Future<GoRouter> pumpRouter(WidgetTester tester, Flavor flavor) async {
-    final router = createRouter(flavor: flavor);
+    final router = createRouter(
+      flavor: flavor,
+      overrideInitialLocation: AppRoutes.home,
+    );
     addTearDown(router.dispose);
 diff --git a/test/core/router/not_found_page_test.dart b/test/core/router/not_found_page_test.dart
index 2b12585..9f1e182 100644
--- a/test/core/router/not_found_page_test.dart
+++ b/test/core/router/not_found_page_test.dart
@@ -25,7 +25,10 @@ class _MockConnectivityBloc extends Mock implements ConnectivityBloc {
 
 void main() {
   Future<GoRouter> pumpRouter(WidgetTester tester) async {
-    final router = createRouter(flavor: Flavor.prod);
+    final router = createRouter(
+      flavor: Flavor.prod,
+      overrideInitialLocation: AppRoutes.home,
+    );
     addTearDown(router.dispose);
diff --git a/test/core/router/shell_page_test.dart b/test/core/router/shell_page_test.dart
index e5dbb5e..0b22a5a 100644
--- a/test/core/router/shell_page_test.dart
+++ b/test/core/router/shell_page_test.dart
@@ -31,7 +31,10 @@ Future<GoRouter> pumpShell(
   WidgetTester tester,
   ConnectivityState connectivity,
 ) async {
-  final router = createRouter(flavor: Flavor.prod);
+  final router = createRouter(
+    flavor: Flavor.prod,
+    overrideInitialLocation: AppRoutes.home,
+  );
   addTearDown(router.dispose);
diff --git a/test/features/app_config/presentation/pages/splash_page_test.dart b/test/features/app_config/presentation/pages/splash_page_test.dart
new file mode 100644
index 0000000..a0a582b
--- /dev/null
+++ b/test/features/app_config/presentation/pages/splash_page_test.dart
@@ -0,0 +1,107 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_bloc/flutter_bloc.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:go_router/go_router.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/router/app_routes.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_logo.dart';
+import 'package:hika_app/features/app_config/presentation/bloc/splash_bloc.dart';
+import 'package:hika_app/features/app_config/presentation/pages/splash_page.dart';
+import 'package:mocktail/mocktail.dart';
+
+class _MockSplashBloc extends Mock implements SplashBloc {
+  _MockSplashBloc(this._state);
+
+  final SplashState _state;
+
+  @override
+  SplashState get state => _state;
+
+  @override
+  Stream<SplashState> get stream => Stream.value(_state);
+
+  @override
+  Future<void> close() async {}
+}
+
+GoRouter _buildRouter(_MockSplashBloc bloc) {
+  return GoRouter(
+    initialLocation: AppRoutes.splash,
+    routes: [
+      GoRoute(
+        path: AppRoutes.splash,
+        builder: (context, state) => BlocProvider<SplashBloc>.value(
+          value: bloc,
+          child: const SplashPage(),
+        ),
+      ),
+      GoRoute(
+        path: AppRoutes.home,
+        builder: (context, state) => const Scaffold(key: Key('home')),
+      ),
+      GoRoute(
+        path: AppRoutes.forceUpdate,
+        builder: (context, state) => const Scaffold(key: Key('forceUpdate')),
+      ),
+      GoRoute(
+        path: AppRoutes.maintenance,
+        builder: (context, state) => const Scaffold(key: Key('maintenance')),
+      ),
+      GoRoute(
+        path: AppRoutes.welcome,
+        builder: (context, state) => const Scaffold(key: Key('welcome')),
+      ),
+    ],
+  );
+}
+
+Future<GoRouter> _pump(WidgetTester tester, _MockSplashBloc bloc) async {
+  final router = _buildRouter(bloc);
+  addTearDown(router.dispose);
+  await tester.pumpWidget(
+    MaterialApp.router(
+      locale: const Locale('ar'),
+      localizationsDelegates: AppLocalizations.localizationsDelegates,
+      supportedLocales: AppLocalizations.supportedLocales,
+      theme: HikaTheme.light(),
+      routerConfig: router,
+    ),
+  );
+  await tester.pumpAndSettle();
+  return router;
+}
+
+void main() {
+  group('SplashPage', () {
+    testWidgets('should show HikaLogo when splash loads', (tester) async {
+      final bloc = _MockSplashBloc(const SplashLoading());
+      await _pump(tester, bloc);
+
+      expect(find.byType(HikaLogo), findsOneWidget);
+    });
+
+    testWidgets('should navigate to home when SplashBloc emits home',
+        (tester) async {
+      final bloc = _MockSplashBloc(const SplashNavigate(SplashRoute.home));
+      final router = await _pump(tester, bloc);
+
+      expect(
+        router.routeInformationProvider.value.uri.path,
+        AppRoutes.home,
+      );
+    });
+
+    testWidgets('should navigate to forceUpdate when SplashBloc emits forceUpdate',
+        (tester) async {
+      final bloc =
+          _MockSplashBloc(const SplashNavigate(SplashRoute.forceUpdate));
+      final router = await _pump(tester, bloc);
+
+      expect(
+        router.routeInformationProvider.value.uri.path,
+        AppRoutes.forceUpdate,
+      );
+    });
+  });
+}
````
