# auth-03-12 — Remove the login link under email exists

## Problem
- User phone test (F4): under «يوجد حساب بهذا البريد الإلكتروني» the page showed a «تسجيل الدخول» link. The user decided to remove it (not redirect)

## Assumptions
- None. The «exists» message stays as is

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Email uses the shared `_ErrorSelector` like name / phone | Keep `_EmailSection` without the link | Without the link the section is just "field + error" = what `_ErrorSelector` already does → one pattern, less code | If a login hint comes back later, a section widget returns |
| Delete the ARB key `signupEmailExistsLogin` | Keep it for auth 04 login | Unused key = dead text; auth 04 adds its own keys | None |
| Drop the stub `login` route from the test `_pump` | Keep it | Nothing navigates there anymore | None |
| Replace 3 link tests with 1 | Keep "hidden when invalid" | Link never shows now; one test proves message shows and link does not | None |

## Thinking steps
1. Find every use of the link: page, ARB, 3 tests, test router stub
2. Email section minus the link = `_ErrorSelector` → reuse it, delete the class and the `HikaLinkButton` import
3. `go_router` + `AppRoutes` stay: success still calls `goNamed(home)`
4. Regenerate l10n, analyze, test

## Files
- `lib/features/auth/presentation/pages/signup_page.dart` — email field through `_ErrorSelector`, `_EmailSection` gone
- `lib/core/l10n/app_ar.arb` — `signupEmailExistsLogin` removed
- `test/features/auth/presentation/pages/signup_page_test.dart` — 1 test replaces 3, login stub route removed

## Principles & patterns
- **Remove, don't hide** — the feature is gone, so code, key and tests go too — keeping it behind a flag would be overkill for a firm product decision
- **Reuse an existing widget** — `_ErrorSelector` covers every simple field — overkill would be a new generic widget for one field

## Tests
- `should show the message without a login link when the email exists` — message still shows (F4 says keep it) and «تسجيل الدخول» is gone. The removed test `should show the login link…` used the same pump and found the link, so this test fails if the link comes back
- Old tests `hide on invalid` / `open login on tap` deleted: the behavior no longer exists
- Totals: analyze clean · 855 tests pass (857 − 3 + 1)

## Quiz
1. Why could `_EmailSection` be replaced by `_ErrorSelector` without losing anything?
2. Why do `go_router` and `AppRoutes` imports stay in the page?
3. Why delete the ARB key instead of keeping it for the login page in auth 04?
4. How do you know the new test would fail if someone added the link back?

## Diff

````diff
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index d4c1abe..15b54e7 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -444,10 +444,6 @@
   "@signupPasswordTooLong": {
     "description": "Signup password error: more than 128 characters (not designed)."
   },
-  "signupEmailExistsLogin": "تسجيل الدخول",
-  "@signupEmailExistsLogin": {
-    "description": "Link under the email-exists error, opens the login page."
-  },
   "signupOffline": "لا يوجد اتصال بالإنترنت إنشاء الحساب يحتاج إلى اتصال وستبقى البيانات المكتوبة كما هي",
   "@signupOffline": {
     "description": "Signup alert when submit failed for no connection; the typed data stays."
diff --git a/lib/features/auth/presentation/pages/signup_page.dart b/lib/features/auth/presentation/pages/signup_page.dart
index 50d604e..f2af0cd 100644
--- a/lib/features/auth/presentation/pages/signup_page.dart
+++ b/lib/features/auth/presentation/pages/signup_page.dart
@@ -12,7 +12,6 @@ import '../../../../core/theme/theme_context.dart';
 import '../../../../core/widgets/hika_app_bar.dart';
 import '../../../../core/widgets/hika_button.dart';
 import '../../../../core/widgets/hika_icon.dart';
-import '../../../../core/widgets/hika_link_button.dart';
 import '../../../../core/widgets/hika_password_field.dart';
 import '../../../../core/widgets/hika_snackbar.dart';
 import '../../../../core/widgets/hika_text_field.dart';
@@ -138,9 +137,19 @@ class _SignupPageState extends State<SignupPage> {
                         onChanged: (_) => _edited(SignupField.name),
                       ),
                     ),
-                    _EmailSection(
-                      controller: _email,
-                      onChanged: (_) => _edited(SignupField.email),
+                    _ErrorSelector(
+                      field: SignupField.email,
+                      builder: (errorText) => HikaTextField(
+                        label: l10n.signupEmailLabel,
+                        placeholder: l10n.signupEmailPlaceholder,
+                        controller: _email,
+                        errorText: errorText,
+                        ltr: true,
+                        keyboardType: TextInputType.emailAddress,
+                        textInputAction: TextInputAction.next,
+                        autofillHints: const [AutofillHints.email],
+                        onChanged: (_) => _edited(SignupField.email),
+                      ),
                     ),
                     _ErrorSelector(
                       field: SignupField.phone,
@@ -229,47 +238,6 @@ class _IgnoreWhileLoading extends StatelessWidget {
   }
 }
 
-/// Email field. When the server says the email is used, a «تسجيل الدخول»
-/// link under the error opens the login page (design `-Exists`).
-class _EmailSection extends StatelessWidget {
-  const _EmailSection({required this.controller, required this.onChanged});
-
-  final TextEditingController controller;
-  final ValueChanged<String> onChanged;
-
-  @override
-  Widget build(BuildContext context) {
-    final l10n = AppLocalizations.of(context);
-    return BlocSelector<SignupBloc, SignupState, SignupFieldError?>(
-      selector: (state) => state.fieldErrors[SignupField.email],
-      builder: (context, error) => Column(
-        crossAxisAlignment: CrossAxisAlignment.start,
-        children: [
-          HikaTextField(
-            label: l10n.signupEmailLabel,
-            placeholder: l10n.signupEmailPlaceholder,
-            controller: controller,
-            errorText: error == null
-                ? null
-                : _errorText(l10n, SignupField.email, error),
-            ltr: true,
-            keyboardType: TextInputType.emailAddress,
-            textInputAction: TextInputAction.next,
-            autofillHints: const [AutofillHints.email],
-            onChanged: onChanged,
-          ),
-          if (error == SignupFieldError.exists)
-            HikaLinkButton(
-              label: l10n.signupEmailExistsLogin,
-              onPressed: () => context.pushNamed(AppRoutes.loginName),
-              padding: 0,
-            ),
-        ],
-      ),
-    );
-  }
-}
-
 /// Rebuilds [builder] only when this [field]'s error changes.
 class _ErrorSelector extends StatelessWidget {
   const _ErrorSelector({required this.field, required this.builder});
diff --git a/test/features/auth/presentation/pages/signup_page_test.dart b/test/features/auth/presentation/pages/signup_page_test.dart
index ea2e84a..aa3674f 100644
--- a/test/features/auth/presentation/pages/signup_page_test.dart
+++ b/test/features/auth/presentation/pages/signup_page_test.dart
@@ -34,6 +34,7 @@ const _offline =
 const _error =
     'تعذر إنشاء الحساب بسبب مشكلة من جهتنا غالبا تحل بإعادة المحاولة بعد دقيقة';
 const _success = 'حسابك جاهز تبدأ نقاطك مع أول طلب';
+const _emailExists = 'يوجد حساب بهذا البريد الإلكتروني';
 const _loginLink = 'تسجيل الدخول';
 const _termsWord = 'الشروط';
 const _privacyWord = 'سياسة الخصوصية';
@@ -75,7 +76,7 @@ Future<void> _tapWord(WidgetTester tester, String word) async {
   await tester.pumpAndSettle();
 }
 
-/// Signup page at `/register`, with stub home and login pages to land on.
+/// Signup page at `/register`, with a stub home page to land on.
 /// Config defaults to not loaded (no terms / privacy links).
 Future<void> _pump(
   WidgetTester tester,
@@ -108,11 +109,6 @@ Future<void> _pump(
         name: AppRoutes.homeName,
         builder: (context, state) => const Scaffold(key: Key('home')),
       ),
-      GoRoute(
-        path: AppRoutes.login,
-        name: AppRoutes.loginName,
-        builder: (context, state) => const Scaffold(key: Key('login')),
-      ),
     ],
   );
   addTearDown(router.dispose);
@@ -498,9 +494,8 @@ void main() {
       ).called(2);
     });
 
-    testWidgets('should show the login link when the email exists', (
-      tester,
-    ) async {
+    testWidgets('should show the message without a login link when the '
+        'email exists', (tester) async {
       // Arrange
       when(() => bloc.state).thenReturn(
         const SignupState(
@@ -512,45 +507,10 @@ void main() {
       await _pump(tester, bloc);
 
       // Assert
-      expect(find.text(_loginLink), findsOneWidget);
-    });
-
-    testWidgets('should hide the login link when the email is invalid', (
-      tester,
-    ) async {
-      // Arrange
-      when(() => bloc.state).thenReturn(
-        const SignupState(
-          fieldErrors: {SignupField.email: SignupFieldError.invalid},
-        ),
-      );
-
-      // Act
-      await _pump(tester, bloc);
-
-      // Assert
+      expect(find.text(_emailExists), findsOneWidget);
       expect(find.text(_loginLink), findsNothing);
     });
 
-    testWidgets('should open login when the login link is tapped', (
-      tester,
-    ) async {
-      // Arrange
-      when(() => bloc.state).thenReturn(
-        const SignupState(
-          fieldErrors: {SignupField.email: SignupFieldError.exists},
-        ),
-      );
-      await _pump(tester, bloc);
-
-      // Act
-      await tester.tap(find.text(_loginLink));
-      await tester.pumpAndSettle();
-
-      // Assert
-      expect(find.byKey(const Key('login')), findsOneWidget);
-    });
-
     testWidgets('should go home with the snackbar when signup succeeds', (
       tester,
     ) async {
````
