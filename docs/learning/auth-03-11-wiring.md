# auth-03-11 — Wiring + device check

## Problem
- The signup page, bloc and use cases existed but were not reachable: `/register` still showed a «قريبا» placeholder and DI had no `SignupBloc`
- Prove the whole flow on a real phone (dev Firebase) before the sub-feature closes

## Assumptions
- `AppConfigBloc` is provided above the router in the real app (the page reads terms / privacy URLs from it) → only the router test needed to add it
- No DI resolve test for `SignupBloc`: the chain reaches `FirebaseAuth.instance` / `FirebaseFunctions.instance`, which need a real Firebase app → the phone check covers it
- Offline (R4): the phone showed the offline alert, so the callable code is one of the mapped ones (`unavailable` / `network-request-failed`). The exact code was not in the logs (the app does not log failures, by rule)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `CreateAccount`, `SignInWithEmail` as `registerLazySingleton` | `registerFactory` | Stateless, same as `WatchSession` | None real; one instance lives for the app |
| `SignupBloc` as `registerFactory` | Lazy singleton | Screen-scoped state: a fresh form each visit, closed by `BlocProvider` on pop | New bloc per push (cheap) |
| `BlocProvider(create: sl<SignupBloc>)` inside the route builder | Provide it in the page / above the router | Bloc lives exactly as long as the route | Page cannot be built without a provider above it (tests provide one) |
| `SignupPage(launcher: sl<UrlLauncherService>())` in the router | `sl` inside the page | Same pattern as `ForceUpdatePage` / `MaintenancePage`; page stays testable with a mock | Router knows one more dependency |
| Router test registers mocks in `sl` + `addTearDown(sl.reset)` | Inject a bloc factory into `createRouter` | No production API change only for a test | Test touches the global locator (reset after each test) |

## Thinking steps
1. Plan 11: DI first (use cases → bloc), then the route
2. Use cases need `AuthRepository` (already lazy) → lazy singletons; bloc is per screen → factory
3. Route builder: provide the bloc, pass the launcher, drop the placeholder (login placeholder stays until auth 04)
4. Router test broke: `SignupPage` needs `SignupBloc`, `UrlLauncherService` and `AppConfigBloc` → mocks
5. Analyze + tests, then phone: create → home + snackbar · restart → signed in · email exists · phone exists · airplane → offline alert, data kept

## Files
- `lib/core/di/injection.dart` — registers `CreateAccount`, `SignInWithEmail`, `SignupBloc`
- `lib/core/router/app_router.dart` — `/register` → `SignupPage` with its bloc
- `test/core/router/app_router_test.dart` — `AppConfigBloc` mock in `pumpRouter`, register test now expects `SignupPage`

## Principles & patterns
- **Composition root** — all wiring lives in `injection.dart` + router; features never call each other's constructors — overkill only for a one-screen app
- **Scoped bloc lifetime** — `registerFactory` + `BlocProvider(create:)` ties the bloc to the route — a singleton would be right for app-wide state (`AuthBloc`, `AppConfigBloc`)
- **Device check as a test layer** — what unit tests cannot reach (real Firebase, real network loss) is checked by hand against the plan's «Done when» list

## Tests
- `should show signup page when register is pushed` — proves the route builds the real page with its bloc (not the placeholder); `findsNothing` on «قريبا» catches a half-removed placeholder
- Not tested: real `SignupBloc` resolve from `sl` (needs Firebase) → covered by the phone check
- Phone check (dev, RMX2001): all «Done when» steps passed

## Follow-ups (user feedback from the phone check, fix round, not this task)
- Email + phone both taken → show both errors at once (server `create-account.ts` checks phone first and throws one field)
- Name → two side-by-side fields, first + last, stored as `firstName` + `lastName` in Firestore
- Remove the «تسجيل الدخول» link under the email-exists error
- Google / Apple sign-in → already planned as sub-feature 07 `social_login`

## Quiz
1. Why is `SignupBloc` a factory but `AuthBloc` a lazy singleton?
2. What would go wrong if the `BlocProvider` sat above the whole router instead of inside the `/register` route?
3. Why does the router test need an `AppConfigBloc` now, and what would the failure look like without it?
4. Why is a DI resolve test for `SignupBloc` hard here, and what replaced it?
5. `addTearDown(sl.reset)` — what leaks between tests without it?

## Diff

````diff
diff --git a/lib/core/di/injection.dart b/lib/core/di/injection.dart
index dd18487..aee1666 100644
--- a/lib/core/di/injection.dart
+++ b/lib/core/di/injection.dart
@@ -19,8 +19,11 @@ import '../../features/app_config/presentation/bloc/welcome_bloc.dart';
 import '../../features/auth/data/data_sources/auth_remote_data_source.dart';
 import '../../features/auth/data/repositories/auth_repository_impl.dart';
 import '../../features/auth/domain/repositories/auth_repository.dart';
+import '../../features/auth/domain/usecases/create_account.dart';
+import '../../features/auth/domain/usecases/sign_in_with_email.dart';
 import '../../features/auth/domain/usecases/watch_session.dart';
 import '../../features/auth/presentation/bloc/auth_bloc.dart';
+import '../../features/auth/presentation/bloc/signup_bloc.dart';
 import '../../features/connectivity/data/data_sources/connectivity_data_source.dart';
 import '../../features/connectivity/data/repositories/connectivity_repository_impl.dart';
 import '../../features/connectivity/domain/repositories/connectivity_repository.dart';
@@ -80,6 +83,8 @@ void configureDependencies() {
     )
     ..registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(sl()))
     ..registerLazySingleton<WatchSession>(() => WatchSession(sl()))
+    ..registerLazySingleton<CreateAccount>(() => CreateAccount(sl()))
+    ..registerLazySingleton<SignInWithEmail>(() => SignInWithEmail(sl()))
     ..registerLazySingleton<AuthBloc>(() => AuthBloc(sl()))
     ..registerFactory<SplashBloc>(
       () => SplashBloc(
@@ -91,5 +96,8 @@ void configureDependencies() {
     )
     ..registerFactory<WelcomeBloc>(
       () => WelcomeBloc(sl<MarkFirstLaunchDone>()),
+    )
+    ..registerFactory<SignupBloc>(
+      () => SignupBloc(sl<CreateAccount>(), sl<SignInWithEmail>()),
     );
 }
diff --git a/lib/core/router/app_router.dart b/lib/core/router/app_router.dart
index 21ff5b9..d92562f 100644
--- a/lib/core/router/app_router.dart
+++ b/lib/core/router/app_router.dart
@@ -11,6 +11,8 @@ import '../../features/app_config/presentation/pages/force_update_page.dart';
 import '../../features/app_config/presentation/pages/maintenance_page.dart';
 import '../../features/app_config/presentation/pages/splash_page.dart';
 import '../../features/app_config/presentation/pages/welcome_page.dart';
+import '../../features/auth/presentation/bloc/signup_bloc.dart';
+import '../../features/auth/presentation/pages/signup_page.dart';
 import '../config/flavor.dart';
 import '../dev/design_gallery/design_gallery_page.dart';
 import '../di/injection.dart';
@@ -59,18 +61,15 @@ GoRouter createRouter({
         builder: (context, state) =>
             MaintenancePage(launcher: sl<UrlLauncherService>()),
       ),
-      // Auth placeholders until E3.
       GoRoute(
         path: AppRoutes.register,
         name: AppRoutes.registerName,
-        builder: (context, state) {
-          final l10n = AppLocalizations.of(context);
-          return PlaceholderTabPage(
-            title: l10n.welcomeCreateAccount,
-            message: l10n.comingSoon,
-          );
-        },
+        builder: (context, state) => BlocProvider(
+          create: (_) => sl<SignupBloc>(),
+          child: SignupPage(launcher: sl<UrlLauncherService>()),
+        ),
       ),
+      // Login placeholder until auth 04.
       GoRoute(
         path: AppRoutes.login,
         name: AppRoutes.loginName,
diff --git a/test/core/router/app_router_test.dart b/test/core/router/app_router_test.dart
index a6adf10..2ca0291 100644
--- a/test/core/router/app_router_test.dart
+++ b/test/core/router/app_router_test.dart
@@ -1,18 +1,24 @@
 import 'dart:async';
 
+import 'package:bloc_test/bloc_test.dart';
 import 'package:flutter/material.dart';
 import 'package:flutter_bloc/flutter_bloc.dart';
 import 'package:flutter_test/flutter_test.dart';
 import 'package:go_router/go_router.dart';
 import 'package:hika_app/core/config/flavor.dart';
 import 'package:hika_app/core/dev/design_gallery/design_gallery_page.dart';
+import 'package:hika_app/core/di/injection.dart';
 import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/launcher/url_launcher_service.dart';
 import 'package:hika_app/core/router/app_router.dart';
 import 'package:hika_app/core/router/app_routes.dart';
 import 'package:hika_app/core/router/not_found_page.dart';
 import 'package:hika_app/core/router/placeholder_tab_page.dart';
 import 'package:hika_app/core/router/shell_page.dart';
 import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
+import 'package:hika_app/features/auth/presentation/bloc/signup_bloc.dart';
+import 'package:hika_app/features/auth/presentation/pages/signup_page.dart';
 import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
 import 'package:mocktail/mocktail.dart';
 
@@ -27,6 +33,22 @@ class _MockConnectivityBloc extends Mock implements ConnectivityBloc {
   Future<void> close() async {}
 }
 
+class _MockSignupBloc extends MockBloc<SignupEvent, SignupState>
+    implements SignupBloc {
+  _MockSignupBloc() {
+    when(() => state).thenReturn(const SignupState());
+  }
+}
+
+class _MockAppConfigBloc extends MockBloc<AppConfigEvent, AppConfigState>
+    implements AppConfigBloc {
+  _MockAppConfigBloc() {
+    when(() => state).thenReturn(const AppConfigInitial());
+  }
+}
+
+class _MockUrlLauncherService extends Mock implements UrlLauncherService {}
+
 void main() {
   Future<GoRouter> pumpRouter(WidgetTester tester, Flavor flavor) async {
     final router = createRouter(
@@ -35,8 +57,13 @@ void main() {
     );
     addTearDown(router.dispose);
     await tester.pumpWidget(
-      BlocProvider<ConnectivityBloc>(
-        create: (_) => _MockConnectivityBloc(),
+      MultiBlocProvider(
+        providers: [
+          BlocProvider<ConnectivityBloc>(
+            create: (_) => _MockConnectivityBloc(),
+          ),
+          BlocProvider<AppConfigBloc>(create: (_) => _MockAppConfigBloc()),
+        ],
         child: MaterialApp.router(
           locale: const Locale('ar'),
           localizationsDelegates: AppLocalizations.localizationsDelegates,
@@ -139,16 +166,22 @@ void main() {
       expect(find.bySemanticsLabel('رجوع'), findsNothing);
     });
 
-    testWidgets('should show coming soon page when register is pushed', (
+    testWidgets('should show signup page when register is pushed', (
       tester,
     ) async {
+      sl
+        ..registerFactory<SignupBloc>(_MockSignupBloc.new)
+        ..registerLazySingleton<UrlLauncherService>(
+          _MockUrlLauncherService.new,
+        );
+      addTearDown(sl.reset);
       final router = await pumpRouter(tester, Flavor.prod);
 
       unawaited(router.push(AppRoutes.register));
       await tester.pumpAndSettle();
 
-      expect(find.text('إنشاء حساب'), findsOneWidget);
-      expect(find.text('قريبا'), findsOneWidget);
+      expect(find.byType(SignupPage), findsOneWidget);
+      expect(find.text('قريبا'), findsNothing);
     });
 
     testWidgets('should show coming soon page when login is pushed', (
````
