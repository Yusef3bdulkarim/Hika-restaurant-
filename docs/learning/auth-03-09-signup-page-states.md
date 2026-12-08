# auth-03-09 — Signup page states + success

## Problem
- The signup form (03-08) showed field errors only. It needed the other `SignupStatus` states: loading, offline, error, email exists, and success

## Assumptions
- Read-only while loading = `IgnorePointer` + `unfocus()`, not `enabled: false` (the loading design keeps the fields looking normal, `HikaPasswordField` has no `enabled`, so no `core/` change was needed)
- The login link is its own row under the email error (48 touch target), not inline in the error line like the design (`HikaTextField.errorText` is a `String`)
- The error alert has no action: the main button is the retry
- Success snackbar = `success` tone (the design shows an icon)
- Alerts stay until the next submit (editing a field does not clear the status)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `BlocListener` with `listenWhen` → success only | Listen to every status | Navigation and the snackbar are one-time side effects; they must fire once on the change to success | Any other one-time effect later needs its own condition |
| `_IgnoreWhileLoading` wraps the form, takes a prebuilt `child` | `BlocBuilder` around the whole form | Only the `IgnorePointer` rebuilds on status change, not the fields | One more small widget |
| Alerts + button inside one `BlocSelector<status>` | Separate selectors | They all depend on status only and sit together in the design order | The button rebuilds with the alerts (cheap) |
| `_EmailSection` replaces the email `_ErrorSelector` | Add a `trailing` slot to `_ErrorSelector` | Only email has an extra row; a generic slot would serve one caller | Email has its own selector code |
| Test pumps a `GoRouter` with stub home / login pages | Mock `GoRouter` | Real navigation by route name, as the app does it; no mock of a framework class | Bigger `_pump` helper |

## Thinking steps
1. List the states from `SignupStatus` + the email `exists` error and match each to the design frame
2. Separate one-time effects (success → snackbar + go home) from what stays on screen (alerts, spinner)
3. Keep rebuilds small: each `BlocSelector` picks only the value it shows
4. Tests: one per state, then the flow «offline → text kept → retry sends the same input»
5. Mutation check each guarded behavior (5 mutations, all caught)

## Files
- `lib/features/auth/presentation/pages/signup_page.dart` — listener, read-only while loading, alerts, login link, spinner
- `lib/core/l10n/app_ar.arb` — 4 keys: `signupEmailExistsLogin`, `signupOffline`, `signupError`, `signupSuccess`
- `test/features/auth/presentation/pages/signup_page_test.dart` — `_pump` now uses `GoRouter`; new group `SignupPage states` (11 tests)

## Principles & patterns
- **Listener vs builder** — `BlocListener` for navigation + snackbar, `BlocSelector` for what is drawn — overkill to split if a screen had no side effects
- **Smallest rebuild** — `_IgnoreWhileLoading` takes a `child` built once — overkill on a tiny static screen
- **State keeps user data** — offline / error never clear the controllers; the page owns the text, the Bloc owns the status
- **Mutation testing** — break the code on purpose, a test must fail — overkill for pure layout with no logic

## Tests
- `should show the spinner when loading` — button gets `isLoading`
- `should not focus a field when tapped while loading` — proves the form ignores taps (killed `ignoring: false` mutation)
- `should close the keyboard when the button is tapped` — `unfocus()` on submit (killed removal mutation)
- `should show no alert when idle` / `offline alert when offline` / `error alert when the status is error` — each alert only for its own status (killed swap mutation)
- `should send the same input again when retried after offline` — typed text survives offline (plan «Done when»); needs `ensureVisible` because the alert pushes the button off the 600 px test screen
- `should show the login link when the email exists` / `hide … when the email is invalid` — link only for `exists` (killed `error != null` mutation)
- `should open login when the login link is tapped` — `pushNamed(login)` lands on the login route
- `should go home with the snackbar when signup succeeds` — page gone, home shown, success text visible (killed no-`goNamed` mutation)
- Not tested: typing ignored via `enterText` — `enterText` skips pointer events, so it can't show `IgnorePointer`; the tap + focus test does instead. iOS offline code (`unknown`) — checked on device in 11

## Quiz
1. Why does the success logic live in a `BlocListener` and not in the `BlocSelector` builder?
2. What would go wrong if `listenWhen` only checked `current.status == success` without `previous.status != current.status`?
3. Why can't `tester.enterText` prove the form is read-only while loading?
4. Why does the retry test call `ensureVisible` before the second tap?
5. The snackbar is shown from the signup page context, then the page is replaced. Why does the snackbar stay visible on home?

## Diff
````diff
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index fbdd5ec..8f58b51 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -439,5 +439,21 @@
   "signupPasswordTooLong": "كلمة المرور طويلة جدا",
   "@signupPasswordTooLong": {
     "description": "Signup password error: more than 128 characters (not designed)."
+  },
+  "signupEmailExistsLogin": "تسجيل الدخول",
+  "@signupEmailExistsLogin": {
+    "description": "Link under the email-exists error, opens the login page."
+  },
+  "signupOffline": "لا يوجد اتصال بالإنترنت إنشاء الحساب يحتاج إلى اتصال وستبقى البيانات المكتوبة كما هي",
+  "@signupOffline": {
+    "description": "Signup alert when submit failed for no connection; the typed data stays."
+  },
+  "signupError": "تعذر إنشاء الحساب بسبب مشكلة من جهتنا غالبا تحل بإعادة المحاولة بعد دقيقة",
+  "@signupError": {
+    "description": "Signup alert when the server or anything else failed."
+  },
+  "signupSuccess": "حسابك جاهز تبدأ نقاطك مع أول طلب",
+  "@signupSuccess": {
+    "description": "Snackbar on home after the account is made and signed in."
   }
 }
diff --git a/lib/features/auth/presentation/pages/signup_page.dart b/lib/features/auth/presentation/pages/signup_page.dart
index 8605111..156ddd6 100644
--- a/lib/features/auth/presentation/pages/signup_page.dart
+++ b/lib/features/auth/presentation/pages/signup_page.dart
@@ -1,13 +1,19 @@
 import 'package:flutter/material.dart';
 import 'package:flutter_bloc/flutter_bloc.dart';
+import 'package:go_router/go_router.dart';
 
 import '../../../../core/l10n/generated/app_localizations.dart';
+import '../../../../core/router/app_routes.dart';
 import '../../../../core/theme/hika_spacing.dart';
 import '../../../../core/theme/theme_context.dart';
 import '../../../../core/widgets/hika_app_bar.dart';
 import '../../../../core/widgets/hika_button.dart';
+import '../../../../core/widgets/hika_icon.dart';
+import '../../../../core/widgets/hika_link_button.dart';
 import '../../../../core/widgets/hika_password_field.dart';
+import '../../../../core/widgets/hika_snackbar.dart';
 import '../../../../core/widgets/hika_text_field.dart';
+import '../../../../core/widgets/inline_alert.dart';
 import '../../domain/signup/signup_rules.dart';
 import '../bloc/signup_bloc.dart';
 import '../widgets/password_strength_meter.dart';
@@ -16,6 +22,8 @@ import '../widgets/password_strength_meter.dart';
 ///
 /// Field errors come from the Bloc and show on submit only; typing in a field
 /// clears its error. The button stays disabled until all four fields have text.
+/// While loading the form ignores input; offline and error show an alert above
+/// the button and keep the typed data. Success goes home with a snackbar.
 class SignupPage extends StatefulWidget {
   const SignupPage({super.key});
 
@@ -55,106 +63,140 @@ class _SignupPageState extends State<SignupPage> {
   }
 
   // Raw values: the use cases validate and normalize them.
-  void _submit() => context.read<SignupBloc>().add(
-    SignupSubmitted((
-      name: _name.text,
-      email: _email.text,
-      phone: _phone.text,
-      password: _password.text,
-    )),
-  );
+  void _submit() {
+    // Closes the keyboard: with the form ignoring taps, the fields are
+    // read-only until the result.
+    FocusScope.of(context).unfocus();
+    context.read<SignupBloc>().add(
+      SignupSubmitted((
+        name: _name.text,
+        email: _email.text,
+        phone: _phone.text,
+        password: _password.text,
+      )),
+    );
+  }
+
+  void _onSuccess(BuildContext context, SignupState _) {
+    showHikaSnackbar(
+      context,
+      AppLocalizations.of(context).signupSuccess,
+      tone: HikaSnackbarTone.success,
+    );
+    context.goNamed(AppRoutes.homeName);
+  }
 
   @override
   Widget build(BuildContext context) {
     final l10n = AppLocalizations.of(context);
     final colors = context.colors;
     final textStyles = context.textStyles;
-    return Scaffold(
-      backgroundColor: colors.background,
-      appBar: const HikaAppBar(),
-      body: SafeArea(
-        top: false,
-        child: SingleChildScrollView(
-          padding: const EdgeInsets.fromLTRB(
-            HikaSpacing.screenMargin,
-            HikaSpacing.xs,
-            HikaSpacing.screenMargin,
-            HikaSpacing.xl,
-          ),
-          child: AutofillGroup(
-            child: Column(
-              crossAxisAlignment: CrossAxisAlignment.stretch,
-              spacing: _gap,
-              children: [
-                Semantics(
-                  header: true,
-                  child: Text(l10n.signupTitle, style: textStyles.h1),
-                ),
-                _ErrorSelector(
-                  field: SignupField.name,
-                  builder: (errorText) => HikaTextField(
-                    label: l10n.signupNameLabel,
-                    placeholder: l10n.signupNamePlaceholder,
-                    controller: _name,
-                    errorText: errorText,
-                    keyboardType: TextInputType.name,
-                    textInputAction: TextInputAction.next,
-                    autofillHints: const [AutofillHints.name],
-                    onChanged: (_) => _edited(SignupField.name),
-                  ),
-                ),
-                _ErrorSelector(
-                  field: SignupField.email,
-                  builder: (errorText) => HikaTextField(
-                    label: l10n.signupEmailLabel,
-                    placeholder: l10n.signupEmailPlaceholder,
-                    controller: _email,
-                    errorText: errorText,
-                    ltr: true,
-                    keyboardType: TextInputType.emailAddress,
-                    textInputAction: TextInputAction.next,
-                    autofillHints: const [AutofillHints.email],
-                    onChanged: (_) => _edited(SignupField.email),
-                  ),
-                ),
-                _ErrorSelector(
-                  field: SignupField.phone,
-                  builder: (errorText) => HikaTextField(
-                    label: l10n.signupPhoneLabel,
-                    placeholder: l10n.signupPhonePlaceholder,
-                    controller: _phone,
-                    errorText: errorText,
-                    ltr: true,
-                    keyboardType: TextInputType.phone,
-                    textInputAction: TextInputAction.next,
-                    autofillHints: const [AutofillHints.telephoneNumber],
-                    onChanged: (_) => _edited(SignupField.phone),
-                  ),
-                ),
-                _PasswordSection(
-                  controller: _password,
-                  onChanged: _passwordChanged,
-                ),
-                Padding(
-                  // Design: 2 more above the button than between the fields.
-                  padding: const EdgeInsets.only(top: 2),
-                  child: Column(
-                    crossAxisAlignment: CrossAxisAlignment.stretch,
-                    spacing: HikaSpacing.sm,
-                    children: [
-                      ListenableBuilder(
-                        listenable: _fields,
-                        builder: (context, _) => HikaButton.primary(
-                          label: l10n.signupSubmit,
-                          size: HikaButtonSize.large,
-                          onPressed: _allFilled ? _submit : null,
-                        ),
+    return BlocListener<SignupBloc, SignupState>(
+      listenWhen: (previous, current) =>
+          previous.status != current.status &&
+          current.status == SignupStatus.success,
+      listener: _onSuccess,
+      child: Scaffold(
+        backgroundColor: colors.background,
+        appBar: const HikaAppBar(),
+        body: SafeArea(
+          top: false,
+          child: SingleChildScrollView(
+            padding: const EdgeInsets.fromLTRB(
+              HikaSpacing.screenMargin,
+              HikaSpacing.xs,
+              HikaSpacing.screenMargin,
+              HikaSpacing.xl,
+            ),
+            child: _IgnoreWhileLoading(
+              child: AutofillGroup(
+                child: Column(
+                  crossAxisAlignment: CrossAxisAlignment.stretch,
+                  spacing: _gap,
+                  children: [
+                    Semantics(
+                      header: true,
+                      child: Text(l10n.signupTitle, style: textStyles.h1),
+                    ),
+                    _ErrorSelector(
+                      field: SignupField.name,
+                      builder: (errorText) => HikaTextField(
+                        label: l10n.signupNameLabel,
+                        placeholder: l10n.signupNamePlaceholder,
+                        controller: _name,
+                        errorText: errorText,
+                        keyboardType: TextInputType.name,
+                        textInputAction: TextInputAction.next,
+                        autofillHints: const [AutofillHints.name],
+                        onChanged: (_) => _edited(SignupField.name),
                       ),
-                      const _TermsLine(),
-                    ],
-                  ),
+                    ),
+                    _EmailSection(
+                      controller: _email,
+                      onChanged: (_) => _edited(SignupField.email),
+                    ),
+                    _ErrorSelector(
+                      field: SignupField.phone,
+                      builder: (errorText) => HikaTextField(
+                        label: l10n.signupPhoneLabel,
+                        placeholder: l10n.signupPhonePlaceholder,
+                        controller: _phone,
+                        errorText: errorText,
+                        ltr: true,
+                        keyboardType: TextInputType.phone,
+                        textInputAction: TextInputAction.next,
+                        autofillHints: const [AutofillHints.telephoneNumber],
+                        onChanged: (_) => _edited(SignupField.phone),
+                      ),
+                    ),
+                    _PasswordSection(
+                      controller: _password,
+                      onChanged: _passwordChanged,
+                    ),
+                    BlocSelector<SignupBloc, SignupState, SignupStatus>(
+                      selector: (state) => state.status,
+                      builder: (context, status) => Column(
+                        crossAxisAlignment: CrossAxisAlignment.stretch,
+                        spacing: _gap,
+                        children: [
+                          if (status == SignupStatus.offline)
+                            InlineAlert(
+                              tone: InlineAlertTone.neutral,
+                              icon: HikaIcons.offline,
+                              title: l10n.signupOffline,
+                            ),
+                          if (status == SignupStatus.error)
+                            InlineAlert(
+                              tone: InlineAlertTone.error,
+                              title: l10n.signupError,
+                            ),
+                          Padding(
+                            // Design: 2 more above the button than between the
+                            // fields.
+                            padding: const EdgeInsets.only(top: 2),
+                            child: Column(
+                              crossAxisAlignment: CrossAxisAlignment.stretch,
+                              spacing: HikaSpacing.sm,
+                              children: [
+                                ListenableBuilder(
+                                  listenable: _fields,
+                                  builder: (context, _) => HikaButton.primary(
+                                    label: l10n.signupSubmit,
+                                    size: HikaButtonSize.large,
+                                    isLoading: status == SignupStatus.loading,
+                                    onPressed: _allFilled ? _submit : null,
+                                  ),
+                                ),
+                                const _TermsLine(),
+                              ],
+                            ),
+                          ),
+                        ],
+                      ),
+                    ),
+                  ],
                 ),
-              ],
+              ),
             ),
           ),
         ),
@@ -163,6 +205,64 @@ class _SignupPageState extends State<SignupPage> {
   }
 }
 
+/// Ignores taps on [child] while the Bloc is loading. [child] is built once
+/// by the caller, so only the [IgnorePointer] rebuilds.
+class _IgnoreWhileLoading extends StatelessWidget {
+  const _IgnoreWhileLoading({required this.child});
+
+  final Widget child;
+
+  @override
+  Widget build(BuildContext context) {
+    return BlocSelector<SignupBloc, SignupState, bool>(
+      selector: (state) => state.status == SignupStatus.loading,
+      builder: (context, loading) =>
+          IgnorePointer(ignoring: loading, child: child),
+    );
+  }
+}
+
+/// Email field. When the server says the email is used, a «تسجيل الدخول»
+/// link under the error opens the login page (design `-Exists`).
+class _EmailSection extends StatelessWidget {
+  const _EmailSection({required this.controller, required this.onChanged});
+
+  final TextEditingController controller;
+  final ValueChanged<String> onChanged;
+
+  @override
+  Widget build(BuildContext context) {
+    final l10n = AppLocalizations.of(context);
+    return BlocSelector<SignupBloc, SignupState, SignupFieldError?>(
+      selector: (state) => state.fieldErrors[SignupField.email],
+      builder: (context, error) => Column(
+        crossAxisAlignment: CrossAxisAlignment.start,
+        children: [
+          HikaTextField(
+            label: l10n.signupEmailLabel,
+            placeholder: l10n.signupEmailPlaceholder,
+            controller: controller,
+            errorText: error == null
+                ? null
+                : _errorText(l10n, SignupField.email, error),
+            ltr: true,
+            keyboardType: TextInputType.emailAddress,
+            textInputAction: TextInputAction.next,
+            autofillHints: const [AutofillHints.email],
+            onChanged: onChanged,
+          ),
+          if (error == SignupFieldError.exists)
+            HikaLinkButton(
+              label: l10n.signupEmailExistsLogin,
+              onPressed: () => context.pushNamed(AppRoutes.loginName),
+              padding: 0,
+            ),
+        ],
+      ),
+    );
+  }
+}
+
 /// Rebuilds [builder] only when this [field]'s error changes.
 class _ErrorSelector extends StatelessWidget {
   const _ErrorSelector({required this.field, required this.builder});
diff --git a/test/features/auth/presentation/pages/signup_page_test.dart b/test/features/auth/presentation/pages/signup_page_test.dart
index 1b2156f..a970939 100644
--- a/test/features/auth/presentation/pages/signup_page_test.dart
+++ b/test/features/auth/presentation/pages/signup_page_test.dart
@@ -1,8 +1,12 @@
+import 'dart:async';
+
 import 'package:bloc_test/bloc_test.dart';
 import 'package:flutter/material.dart';
 import 'package:flutter_bloc/flutter_bloc.dart';
 import 'package:flutter_test/flutter_test.dart';
+import 'package:go_router/go_router.dart';
 import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/router/app_routes.dart';
 import 'package:hika_app/core/theme/hika_theme.dart';
 import 'package:hika_app/core/widgets/hika_button.dart';
 import 'package:hika_app/features/auth/domain/signup/signup_rules.dart';
@@ -15,26 +19,61 @@ class _MockSignupBloc extends MockBloc<SignupEvent, SignupState>
 
 const _hint = '8 أحرف على الأقل وإضافة رقم تجعلها أقوى';
 
+const _offline =
+    'لا يوجد اتصال بالإنترنت إنشاء الحساب يحتاج إلى اتصال وستبقى البيانات المكتوبة كما هي';
+const _error =
+    'تعذر إنشاء الحساب بسبب مشكلة من جهتنا غالبا تحل بإعادة المحاولة بعد دقيقة';
+const _success = 'حسابك جاهز تبدأ نقاطك مع أول طلب';
+const _loginLink = 'تسجيل الدخول';
+
+/// Signup page at `/register`, with stub home and login pages to land on.
 Future<void> _pump(WidgetTester tester, SignupBloc bloc) {
+  final router = GoRouter(
+    initialLocation: AppRoutes.register,
+    routes: [
+      GoRoute(
+        path: AppRoutes.register,
+        name: AppRoutes.registerName,
+        builder: (context, state) => BlocProvider<SignupBloc>.value(
+          value: bloc,
+          child: const SignupPage(),
+        ),
+      ),
+      GoRoute(
+        path: AppRoutes.home,
+        name: AppRoutes.homeName,
+        builder: (context, state) => const Scaffold(key: Key('home')),
+      ),
+      GoRoute(
+        path: AppRoutes.login,
+        name: AppRoutes.loginName,
+        builder: (context, state) => const Scaffold(key: Key('login')),
+      ),
+    ],
+  );
+  addTearDown(router.dispose);
   return tester.pumpWidget(
-    MaterialApp(
+    MaterialApp.router(
       theme: HikaTheme.light(),
       locale: const Locale('ar'),
       localizationsDelegates: AppLocalizations.localizationsDelegates,
       supportedLocales: AppLocalizations.supportedLocales,
-      home: BlocProvider<SignupBloc>.value(
-        value: bloc,
-        child: const SignupPage(),
-      ),
+      routerConfig: router,
     ),
   );
 }
 
+HikaButton _button(WidgetTester tester) =>
+    tester.widget<HikaButton>(find.byType(HikaButton));
+
+bool _anyFieldFocused(WidgetTester tester) => tester
+    .widgetList<EditableText>(find.byType(EditableText))
+    .any((e) => e.focusNode.hasFocus);
+
 /// The four inputs in form order: name, email, phone, password.
 Finder _input(SignupField field) => find.byType(TextField).at(field.index);
 
-VoidCallback? _onSubmit(WidgetTester tester) =>
-    tester.widget<HikaButton>(find.byType(HikaButton)).onPressed;
+VoidCallback? _onSubmit(WidgetTester tester) => _button(tester).onPressed;
 
 Future<void> _fillAll(WidgetTester tester) async {
   await tester.enterText(_input(SignupField.name), ' أحمد ');
@@ -281,4 +320,191 @@ void main() {
       },
     );
   });
+
+  group('SignupPage states', () {
+    testWidgets('should show the spinner when loading', (tester) async {
+      // Arrange
+      when(() => bloc.state)
+          .thenReturn(const SignupState(status: SignupStatus.loading));
+
+      // Act
+      await _pump(tester, bloc);
+
+      // Assert
+      expect(_button(tester).isLoading, isTrue);
+    });
+
+    testWidgets('should not focus a field when tapped while loading', (
+      tester,
+    ) async {
+      // Arrange
+      when(() => bloc.state)
+          .thenReturn(const SignupState(status: SignupStatus.loading));
+      await _pump(tester, bloc);
+
+      // Act
+      await tester.tap(_input(SignupField.name), warnIfMissed: false);
+      await tester.pump();
+
+      // Assert
+      expect(_anyFieldFocused(tester), isFalse);
+    });
+
+    testWidgets('should close the keyboard when the button is tapped', (
+      tester,
+    ) async {
+      // Arrange
+      await _pump(tester, bloc);
+      await _fillAll(tester);
+      expect(_anyFieldFocused(tester), isTrue);
+
+      // Act
+      await tester.tap(find.byType(HikaButton));
+      await tester.pump();
+
+      // Assert
+      expect(_anyFieldFocused(tester), isFalse);
+    });
+
+    testWidgets('should show no alert when idle', (tester) async {
+      // Arrange + Act
+      await _pump(tester, bloc);
+
+      // Assert
+      expect(find.text(_offline), findsNothing);
+      expect(find.text(_error), findsNothing);
+    });
+
+    testWidgets('should show the offline alert when offline', (tester) async {
+      // Arrange
+      when(() => bloc.state)
+          .thenReturn(const SignupState(status: SignupStatus.offline));
+
+      // Act
+      await _pump(tester, bloc);
+
+      // Assert
+      expect(find.text(_offline), findsOneWidget);
+      expect(find.text(_error), findsNothing);
+    });
+
+    testWidgets('should show the error alert when the status is error', (
+      tester,
+    ) async {
+      // Arrange
+      when(() => bloc.state)
+          .thenReturn(const SignupState(status: SignupStatus.error));
+
+      // Act
+      await _pump(tester, bloc);
+
+      // Assert
+      expect(find.text(_error), findsOneWidget);
+      expect(find.text(_offline), findsNothing);
+    });
+
+    testWidgets('should send the same input again when retried after offline', (
+      tester,
+    ) async {
+      // Arrange
+      final states = StreamController<SignupState>();
+      addTearDown(states.close);
+      whenListen(bloc, states.stream, initialState: const SignupState());
+      await _pump(tester, bloc);
+      await _fillAll(tester);
+      await tester.tap(find.byType(HikaButton));
+      states.add(const SignupState(status: SignupStatus.offline));
+      await tester.pump();
+
+      // Act: the alert pushed the button down
+      await tester.ensureVisible(find.byType(HikaButton));
+      await tester.tap(find.byType(HikaButton));
+      await tester.pump();
+
+      // Assert
+      verify(
+        () => bloc.add(
+          const SignupSubmitted((
+            name: ' أحمد ',
+            email: 'A@B.com ',
+            phone: '٠١٠ 12345678',
+            password: 'secret12',
+          )),
+        ),
+      ).called(2);
+    });
+
+    testWidgets('should show the login link when the email exists', (
+      tester,
+    ) async {
+      // Arrange
+      when(() => bloc.state).thenReturn(
+        const SignupState(
+          fieldErrors: {SignupField.email: SignupFieldError.exists},
+        ),
+      );
+
+      // Act
+      await _pump(tester, bloc);
+
+      // Assert
+      expect(find.text(_loginLink), findsOneWidget);
+    });
+
+    testWidgets('should hide the login link when the email is invalid', (
+      tester,
+    ) async {
+      // Arrange
+      when(() => bloc.state).thenReturn(
+        const SignupState(
+          fieldErrors: {SignupField.email: SignupFieldError.invalid},
+        ),
+      );
+
+      // Act
+      await _pump(tester, bloc);
+
+      // Assert
+      expect(find.text(_loginLink), findsNothing);
+    });
+
+    testWidgets('should open login when the login link is tapped', (
+      tester,
+    ) async {
+      // Arrange
+      when(() => bloc.state).thenReturn(
+        const SignupState(
+          fieldErrors: {SignupField.email: SignupFieldError.exists},
+        ),
+      );
+      await _pump(tester, bloc);
+
+      // Act
+      await tester.tap(find.text(_loginLink));
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(find.byKey(const Key('login')), findsOneWidget);
+    });
+
+    testWidgets('should go home with the snackbar when signup succeeds', (
+      tester,
+    ) async {
+      // Arrange
+      whenListen(
+        bloc,
+        Stream.value(const SignupState(status: SignupStatus.success)),
+        initialState: const SignupState(status: SignupStatus.loading),
+      );
+      await _pump(tester, bloc);
+
+      // Act
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(find.byKey(const Key('home')), findsOneWidget);
+      expect(find.byType(SignupPage), findsNothing);
+      expect(find.text(_success), findsOneWidget);
+    });
+  });
 }
````
