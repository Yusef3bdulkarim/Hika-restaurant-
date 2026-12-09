# auth-03-22 — Drop 03-20 + remove the signup page and its routes

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- The auth flow pivoted to Google / Apple (2026-12-09). The email / password signup page, its Bloc, the
  strength meter, the `/register` + `/login` routes and the 2 welcome buttons have no place in the new flow
- First cleanup step (presentation + wiring). Domain / data go in 23, server in 24

## Assumptions
- 03-20 (confirm password) was thrown away with `git restore` by the user, so this task starts from the last commit
- The done-when `grep` (`Signup`, `PasswordStrength`) is scoped to presentation + wiring. The domain
  `PasswordStrength` enum, `SignupInput`, `signup_rules.dart`, `CreateAccount` and its DI line stay until 23
  (plan: do not touch domain / data)
- The 4 `passwordStrength*` ARB keys were not in the plan list, but only the deleted meter used them, so they go too
- `comingSoon` lost its last caller (the `/login` placeholder). User decision: delete it in 22, re-add it if a
  later placeholder needs it
- `dart format` also reflowed 2 unrelated spots (`ConnectivityBloc` DI line, `selection_sections.dart`).
  They were reverted to keep the task diff clean

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Delete the files (not keep them unused) | Keep the page for reference | Git history keeps it, and an unused page is dead code that analyze + tests keep paying for | Re-using a piece means reading `git log` |
| Remove top-down: page + routes first, domain in 23 | One big task for all layers | Each commit compiles and every test passes (callers go before what they call) | 3 tasks instead of 1, DI keeps `CreateAccount` with no Bloc caller until 23 |
| Welcome: `Center(HikaButton.text guest)` inside the same `Padding` | Keep the `Column` with 1 child | A `Column` with 1 child adds nothing. Same spacing tokens, so the bottom gap is unchanged | None: welcome is redesigned in 04 anyway |
| Delete `comingSoon` | Keep it for future placeholders | No caller = dead key (user choice) | 2 lines to re-add if needed |
| Welcome test: rename «3 buttons» → «only the guest button» + `findsNothing` for the 2 texts | Just delete the 2 `findsOneWidget` lines | The absence check fails if someone re-adds a button by mistake | Keeps 2 string constants in the test that only serve the absence check |

## Thinking steps
1. Find every caller of the page: router (`/register`), welcome (`push(register)`, `push(login)`), DI (`SignupBloc`)
2. Remove the callers, then the files they called. Analyze flags each import that is no longer needed
3. Remove the ARB keys that lost their last caller (`signup*`, `passwordStrength*`, `welcome*`, `comingSoon`) → `gen-l10n`
4. Tests: delete the 3 test files of deleted code. Delete the tests of deleted behavior (register / login routes,
   2 push tests). Turn «3 buttons shown» into «guest shown, the other 2 absent»
5. `grep` the done-when names in `lib/` + `test/`: only domain / data hits are left (23)

## Files
- `lib/core/router/app_router.dart` — `/register` + `/login` routes and 2 imports gone
- `lib/core/router/app_routes.dart` — `register*` + `login*` constants gone
- `lib/core/di/injection.dart` — `SignupBloc` factory + import gone
- `lib/features/app_config/presentation/pages/welcome_page.dart` — `_Actions` = guest button only
- `lib/core/l10n/app_ar.arb` (+ generated) — 26 `signup*` + 4 `passwordStrength*` + `welcomeCreateAccount` +
  `welcomeLogin` + `comingSoon` gone
- `test/core/router/app_router_test.dart` — register + login tests, `_MockSignupBloc`, `_MockUrlLauncherService` gone
- `test/features/app_config/presentation/pages/welcome_page_test.dart` — 2 push tests + stub routes gone, button test updated
- 8 deleted files: see `## Diff`

## Principles & patterns
- **YAGNI / delete dead code** — unused page, Bloc, keys removed, git is the archive — overkill only if the code
  comes back next week for sure (then keep it on a branch, not in `develop`)
- **Remove callers first (reverse build order)** — page → wiring now, domain in 23 — overkill for a 1-file removal
- **Absence assertions** — `findsNothing` for the removed buttons — overkill when the removed widget has no
  chance to come back (e.g. a renamed private helper)

## Tests
- `WelcomePage should show logo headline line and only the guest button` — guest shown, «إنشاء حساب» and
  «تسجيل الدخول» absent: proves the 2 buttons are really gone
- `should start app when guest is tapped` (unchanged) — guest tap still adds `StartApp`
- `should not overflow and reach guest button at 360 / 430 px and 130 % font` (unchanged) — layout still fits
- Not tested: that `/register` and `/login` no longer exist. Unknown paths already land on `NotFoundPage`
  (existing router test), and the route constants are gone, so no code can reference them
- Suite: analyze clean · 815 pass (892 at the last commit: 3 test files + 4 router / welcome tests deleted)

## Quiz
1. Why remove the page before the `CreateAccount` use case, not the other way round?
2. `CreateAccount` is still registered in DI with no Bloc using it. Is that dead code? Why is it fine for one commit?
3. What does the `findsNothing` check catch that deleting the 2 `findsOneWidget` lines would miss?
4. Why did the `passwordStrength*` keys go even though the plan did not list them?
5. When would you keep a removed screen in the codebase instead of relying on git history?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Deleted files = one line each (decision 5). -->

```text
deleted: lib/features/auth/presentation/pages/signup_page.dart (451 lines)
deleted: lib/features/auth/presentation/bloc/signup_bloc.dart (94 lines)
deleted: lib/features/auth/presentation/bloc/signup_event.dart (38 lines)
deleted: lib/features/auth/presentation/bloc/signup_state.dart (35 lines)
deleted: lib/features/auth/presentation/widgets/password_strength_meter.dart (88 lines)
deleted: test/features/auth/presentation/bloc/signup_bloc_test.dart (321 lines)
deleted: test/features/auth/presentation/pages/signup_page_test.dart (720 lines)
deleted: test/features/auth/presentation/widgets/password_strength_meter_test.dart (124 lines)
```

````diff
diff --git a/lib/core/di/injection.dart b/lib/core/di/injection.dart
index aee1666..dcd010c 100644
--- a/lib/core/di/injection.dart
+++ b/lib/core/di/injection.dart
@@ -23,7 +23,6 @@ import '../../features/auth/domain/usecases/create_account.dart';
 import '../../features/auth/domain/usecases/sign_in_with_email.dart';
 import '../../features/auth/domain/usecases/watch_session.dart';
 import '../../features/auth/presentation/bloc/auth_bloc.dart';
-import '../../features/auth/presentation/bloc/signup_bloc.dart';
 import '../../features/connectivity/data/data_sources/connectivity_data_source.dart';
 import '../../features/connectivity/data/repositories/connectivity_repository_impl.dart';
 import '../../features/connectivity/domain/repositories/connectivity_repository.dart';
@@ -96,8 +95,5 @@ void configureDependencies() {
     )
     ..registerFactory<WelcomeBloc>(
       () => WelcomeBloc(sl<MarkFirstLaunchDone>()),
-    )
-    ..registerFactory<SignupBloc>(
-      () => SignupBloc(sl<CreateAccount>(), sl<SignInWithEmail>()),
     );
 }
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index 26a76d9..09bec38 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -242,22 +242,10 @@
   "@welcomeLine": {
     "description": "Welcome screen line under the headline."
   },
-  "welcomeCreateAccount": "إنشاء حساب",
-  "@welcomeCreateAccount": {
-    "description": "Welcome primary button: opens sign up (placeholder until E3)."
-  },
-  "welcomeLogin": "تسجيل الدخول",
-  "@welcomeLogin": {
-    "description": "Welcome secondary button: opens log in (placeholder until E3)."
-  },
   "welcomeGuest": "المتابعة دون حساب",
   "@welcomeGuest": {
     "description": "Welcome text button: continue as a guest to home."
   },
-  "comingSoon": "قريبا",
-  "@comingSoon": {
-    "description": "Body of a placeholder page whose feature is not built yet."
-  },
   "forceUpdateTitle": "إصدار جديد من هيكا",
   "@forceUpdateTitle": {
     "description": "Title on the force update screen."
@@ -323,137 +311,5 @@
   "splashErrorTitle": "حدثت مشكلة أثناء التشغيل",
   "@splashErrorTitle": {
     "description": "Title on the splash when the first launch fails for a reason other than no internet."
-  },
-  "passwordStrengthWeak": "ضعيف",
-  "@passwordStrengthWeak": {
-    "description": "Strength meter label under the signup password: shorter than 8 characters."
-  },
-  "passwordStrengthMedium": "متوسط",
-  "@passwordStrengthMedium": {
-    "description": "Strength meter label under the signup password: 8 or more characters, no digit."
-  },
-  "passwordStrengthStrong": "قوي",
-  "@passwordStrengthStrong": {
-    "description": "Strength meter label under the signup password: 8 or more characters with a digit."
-  },
-  "passwordStrength": "قوة كلمة المرور {level}",
-  "@passwordStrength": {
-    "description": "Screen-reader label of the strength meter. level is one of the three meter labels.",
-    "placeholders": {
-      "level": {
-        "type": "String",
-        "example": "ضعيف"
-      }
-    }
-  },
-  "signupTitle": "إنشاء حساب",
-  "@signupTitle": {
-    "description": "Signup page title (M2-04-Signup)."
-  },
-  "signupFirstNameLabel": "الاسم الأول",
-  "@signupFirstNameLabel": {
-    "description": "Signup first name field label (start side of the name row)."
-  },
-  "signupLastNameLabel": "الاسم الأخير",
-  "@signupLastNameLabel": {
-    "description": "Signup last name field label (end side of the name row)."
-  },
-  "signupEmailLabel": "البريد الإلكتروني",
-  "@signupEmailLabel": {
-    "description": "Signup email field label."
-  },
-  "signupPhoneLabel": "رقم الهاتف",
-  "@signupPhoneLabel": {
-    "description": "Signup phone field label."
-  },
-  "signupPasswordLabel": "كلمة المرور",
-  "@signupPasswordLabel": {
-    "description": "Signup password field label."
-  },
-  "signupPasswordHint": "8 أحرف على الأقل وإضافة رقم تجعلها أقوى",
-  "@signupPasswordHint": {
-    "description": "Hint under the signup strength meter, hidden while the password has an error."
-  },
-  "signupSubmit": "إنشاء حساب",
-  "@signupSubmit": {
-    "description": "Signup primary button, disabled until all four fields have text."
-  },
-  "signupTerms": "إنشاء الحساب يعني الموافقة على {terms} و{privacy}",
-  "@signupTerms": {
-    "description": "Line under the signup button. terms and privacy are the two link words; each is a link only when its URL is in the config.",
-    "placeholders": {
-      "terms": {
-        "type": "String",
-        "example": "الشروط"
-      },
-      "privacy": {
-        "type": "String",
-        "example": "سياسة الخصوصية"
-      }
-    }
-  },
-  "signupTermsLink": "الشروط",
-  "@signupTermsLink": {
-    "description": "Terms link word inside signupTerms."
-  },
-  "signupPrivacyLink": "سياسة الخصوصية",
-  "@signupPrivacyLink": {
-    "description": "Privacy link word inside signupTerms."
-  },
-  "signupLinkOpenFailed": "تعذر فتح الصفحة",
-  "@signupLinkOpenFailed": {
-    "description": "Snackbar when the terms or privacy page cannot be opened."
-  },
-  "signupFirstNameTooShort": "الاسم الأول قصير جدا",
-  "@signupFirstNameTooShort": {
-    "description": "Signup first name error: fewer than 2 characters after trimming."
-  },
-  "signupFirstNameInvalid": "الاسم الأول غير صالح",
-  "@signupFirstNameInvalid": {
-    "description": "Signup first name error: longer than 50 characters or has hidden characters (not designed)."
-  },
-  "signupLastNameTooShort": "الاسم الأخير قصير جدا",
-  "@signupLastNameTooShort": {
-    "description": "Signup last name error: fewer than 2 characters after trimming."
-  },
-  "signupLastNameInvalid": "الاسم الأخير غير صالح",
-  "@signupLastNameInvalid": {
-    "description": "Signup last name error: longer than 50 characters or has hidden characters (not designed)."
-  },
-  "signupEmailInvalid": "صيغة البريد الإلكتروني غير صحيحة",
-  "@signupEmailInvalid": {
-    "description": "Signup email error: not a valid email."
-  },
-  "signupEmailExists": "يوجد حساب بهذا البريد الإلكتروني",
-  "@signupEmailExists": {
-    "description": "Signup email error from the server: the email is already used."
-  },
-  "signupPhoneInvalid": "يجب أن يتكون رقم الهاتف من 11 رقما ويبدأ بـ 01",
-  "@signupPhoneInvalid": {
-    "description": "Signup phone error: not 11 digits starting with 01."
-  },
-  "signupPhoneExists": "يوجد حساب بهذا الرقم",
-  "@signupPhoneExists": {
-    "description": "Signup phone error from the server: the phone is already used."
-  },
-  "signupPasswordTooShort": "يجب ألا تقل كلمة المرور عن 8 أحرف",
-  "@signupPasswordTooShort": {
-    "description": "Signup password error: fewer than 8 characters."
-  },
-  "signupPasswordTooLong": "كلمة المرور طويلة جدا",
-  "@signupPasswordTooLong": {
-    "description": "Signup password error: more than 128 characters (not designed)."
-  },
-  "signupOffline": "لا يوجد اتصال بالإنترنت إنشاء الحساب يحتاج إلى اتصال وستبقى البيانات المكتوبة كما هي",
-  "@signupOffline": {
-    "description": "Signup alert when submit failed for no connection; the typed data stays."
-  },
-  "signupError": "تعذر إنشاء الحساب بسبب مشكلة من جهتنا غالبا تحل بإعادة المحاولة بعد دقيقة",
-  "@signupError": {
-    "description": "Signup alert when the server or anything else failed."
-  },
-  "signupSuccess": "حسابك جاهز تبدأ نقاطك مع أول طلب",
-  "@signupSuccess": {
-    "description": "Snackbar on home after the account is made and signed in."
   }
 }
diff --git a/lib/core/router/app_router.dart b/lib/core/router/app_router.dart
index d92562f..4724112 100644
--- a/lib/core/router/app_router.dart
+++ b/lib/core/router/app_router.dart
@@ -11,8 +11,6 @@ import '../../features/app_config/presentation/pages/force_update_page.dart';
 import '../../features/app_config/presentation/pages/maintenance_page.dart';
 import '../../features/app_config/presentation/pages/splash_page.dart';
 import '../../features/app_config/presentation/pages/welcome_page.dart';
-import '../../features/auth/presentation/bloc/signup_bloc.dart';
-import '../../features/auth/presentation/pages/signup_page.dart';
 import '../config/flavor.dart';
 import '../dev/design_gallery/design_gallery_page.dart';
 import '../di/injection.dart';
@@ -61,26 +59,6 @@ GoRouter createRouter({
         builder: (context, state) =>
             MaintenancePage(launcher: sl<UrlLauncherService>()),
       ),
-      GoRoute(
-        path: AppRoutes.register,
-        name: AppRoutes.registerName,
-        builder: (context, state) => BlocProvider(
-          create: (_) => sl<SignupBloc>(),
-          child: SignupPage(launcher: sl<UrlLauncherService>()),
-        ),
-      ),
-      // Login placeholder until auth 04.
-      GoRoute(
-        path: AppRoutes.login,
-        name: AppRoutes.loginName,
-        builder: (context, state) {
-          final l10n = AppLocalizations.of(context);
-          return PlaceholderTabPage(
-            title: l10n.welcomeLogin,
-            message: l10n.comingSoon,
-          );
-        },
-      ),
       StatefulShellRoute.indexedStack(
         builder: (context, state, shell) => ShellPage(shell: shell),
         branches: [
diff --git a/lib/core/router/app_routes.dart b/lib/core/router/app_routes.dart
index d9ae15a..7f9faa3 100644
--- a/lib/core/router/app_routes.dart
+++ b/lib/core/router/app_routes.dart
@@ -28,13 +28,6 @@ abstract final class AppRoutes {
   static const maintenance = '/maintenance';
   static const maintenanceName = 'maintenance';
 
-  // Auth (E3 replaces the placeholder pages, paths stay).
-  static const register = '/register';
-  static const registerName = 'register';
-
-  static const login = '/login';
-  static const loginName = 'login';
-
   /// Dev flavor only.
   static const devGallery = '/dev/gallery';
   static const devGalleryName = 'devGallery';
diff --git a/lib/features/app_config/presentation/pages/welcome_page.dart b/lib/features/app_config/presentation/pages/welcome_page.dart
index 866b615..1727ee3 100644
--- a/lib/features/app_config/presentation/pages/welcome_page.dart
+++ b/lib/features/app_config/presentation/pages/welcome_page.dart
@@ -133,27 +133,11 @@ class _Actions extends StatelessWidget {
         HikaSpacing.screenMargin,
         HikaSpacing.sm,
       ),
-      child: Column(
-        crossAxisAlignment: CrossAxisAlignment.stretch,
-        children: [
-          HikaButton.primary(
-            label: l10n.welcomeCreateAccount,
-            onPressed: () => context.push(AppRoutes.register),
-          ),
-          const SizedBox(height: HikaSpacing.sm),
-          HikaButton.secondary(
-            label: l10n.welcomeLogin,
-            onPressed: () => context.push(AppRoutes.login),
-          ),
-          const SizedBox(height: HikaSpacing.sm),
-          Center(
-            child: HikaButton.text(
-              label: l10n.welcomeGuest,
-              onPressed: () =>
-                  context.read<WelcomeBloc>().add(const StartApp()),
-            ),
-          ),
-        ],
+      child: Center(
+        child: HikaButton.text(
+          label: l10n.welcomeGuest,
+          onPressed: () => context.read<WelcomeBloc>().add(const StartApp()),
+        ),
       ),
     );
   }
diff --git a/test/core/router/app_router_test.dart b/test/core/router/app_router_test.dart
index 2ca0291..f60ab90 100644
--- a/test/core/router/app_router_test.dart
+++ b/test/core/router/app_router_test.dart
@@ -7,9 +7,7 @@ import 'package:flutter_test/flutter_test.dart';
 import 'package:go_router/go_router.dart';
 import 'package:hika_app/core/config/flavor.dart';
 import 'package:hika_app/core/dev/design_gallery/design_gallery_page.dart';
-import 'package:hika_app/core/di/injection.dart';
 import 'package:hika_app/core/l10n/generated/app_localizations.dart';
-import 'package:hika_app/core/launcher/url_launcher_service.dart';
 import 'package:hika_app/core/router/app_router.dart';
 import 'package:hika_app/core/router/app_routes.dart';
 import 'package:hika_app/core/router/not_found_page.dart';
@@ -17,8 +15,6 @@ import 'package:hika_app/core/router/placeholder_tab_page.dart';
 import 'package:hika_app/core/router/shell_page.dart';
 import 'package:hika_app/core/theme/hika_theme.dart';
 import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
-import 'package:hika_app/features/auth/presentation/bloc/signup_bloc.dart';
-import 'package:hika_app/features/auth/presentation/pages/signup_page.dart';
 import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
 import 'package:mocktail/mocktail.dart';
 
@@ -33,13 +29,6 @@ class _MockConnectivityBloc extends Mock implements ConnectivityBloc {
   Future<void> close() async {}
 }
 
-class _MockSignupBloc extends MockBloc<SignupEvent, SignupState>
-    implements SignupBloc {
-  _MockSignupBloc() {
-    when(() => state).thenReturn(const SignupState());
-  }
-}
-
 class _MockAppConfigBloc extends MockBloc<AppConfigEvent, AppConfigState>
     implements AppConfigBloc {
   _MockAppConfigBloc() {
@@ -47,8 +36,6 @@ class _MockAppConfigBloc extends MockBloc<AppConfigEvent, AppConfigState>
   }
 }
 
-class _MockUrlLauncherService extends Mock implements UrlLauncherService {}
-
 void main() {
   Future<GoRouter> pumpRouter(WidgetTester tester, Flavor flavor) async {
     final router = createRouter(
@@ -165,35 +152,5 @@ void main() {
       expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
       expect(find.bySemanticsLabel('رجوع'), findsNothing);
     });
-
-    testWidgets('should show signup page when register is pushed', (
-      tester,
-    ) async {
-      sl
-        ..registerFactory<SignupBloc>(_MockSignupBloc.new)
-        ..registerLazySingleton<UrlLauncherService>(
-          _MockUrlLauncherService.new,
-        );
-      addTearDown(sl.reset);
-      final router = await pumpRouter(tester, Flavor.prod);
-
-      unawaited(router.push(AppRoutes.register));
-      await tester.pumpAndSettle();
-
-      expect(find.byType(SignupPage), findsOneWidget);
-      expect(find.text('قريبا'), findsNothing);
-    });
-
-    testWidgets('should show coming soon page when login is pushed', (
-      tester,
-    ) async {
-      final router = await pumpRouter(tester, Flavor.prod);
-
-      unawaited(router.push(AppRoutes.login));
-      await tester.pumpAndSettle();
-
-      expect(find.text('تسجيل الدخول'), findsOneWidget);
-      expect(find.text('قريبا'), findsOneWidget);
-    });
   });
 }
diff --git a/test/features/app_config/presentation/pages/welcome_page_test.dart b/test/features/app_config/presentation/pages/welcome_page_test.dart
index bb0ea55..d219b3c 100644
--- a/test/features/app_config/presentation/pages/welcome_page_test.dart
+++ b/test/features/app_config/presentation/pages/welcome_page_test.dart
@@ -48,14 +48,6 @@ GoRouter _buildRouter(_MockWelcomeBloc bloc) {
         path: AppRoutes.home,
         builder: (context, state) => const Scaffold(key: Key('home')),
       ),
-      GoRoute(
-        path: AppRoutes.register,
-        builder: (context, state) => const Scaffold(key: Key('register')),
-      ),
-      GoRoute(
-        path: AppRoutes.login,
-        builder: (context, state) => const Scaffold(key: Key('login')),
-      ),
     ],
   );
 }
@@ -91,7 +83,7 @@ void main() {
   });
 
   group('WelcomePage', () {
-    testWidgets('should show logo headline line and three buttons', (
+    testWidgets('should show logo headline line and only the guest button', (
       tester,
     ) async {
       await _pump(tester, _MockWelcomeBloc(const WelcomeInitial()));
@@ -102,9 +94,9 @@ void main() {
         find.text('بيتزا وفطير حتى باب البيت ونقاط مع كل طلب'),
         findsOneWidget,
       );
-      expect(find.text(_createAccount), findsOneWidget);
-      expect(find.text(_login), findsOneWidget);
       expect(find.text(_guest), findsOneWidget);
+      expect(find.text(_createAccount), findsNothing);
+      expect(find.text(_login), findsNothing);
     });
 
     testWidgets('should mark headline as a header for screen readers', (
@@ -150,30 +142,6 @@ void main() {
       verify(() => bloc.add(const StartApp())).called(1);
     });
 
-    testWidgets('should push register page when create account is tapped', (
-      tester,
-    ) async {
-      final bloc = _MockWelcomeBloc(const WelcomeInitial());
-      await _pump(tester, bloc);
-
-      await tester.tap(find.text(_createAccount));
-      await tester.pumpAndSettle();
-
-      expect(find.byKey(const Key('register')), findsOneWidget);
-      verifyNever(() => bloc.add(any()));
-    });
-
-    testWidgets('should push login page when login is tapped', (tester) async {
-      final bloc = _MockWelcomeBloc(const WelcomeInitial());
-      await _pump(tester, bloc);
-
-      await tester.tap(find.text(_login));
-      await tester.pumpAndSettle();
-
-      expect(find.byKey(const Key('login')), findsOneWidget);
-      verifyNever(() => bloc.add(any()));
-    });
-
     for (final width in [360.0, 430.0]) {
       testWidgets(
         'should not overflow and reach guest button at $width px and 130 % font',
````
