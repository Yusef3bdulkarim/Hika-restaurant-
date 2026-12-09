# auth-03-08 — Signup page: form + field errors

## Problem
- The signup screen (design `M2-04-Signup`): 4 fields, strength meter, button, terms line; shows the Bloc's field errors and sends input to `SignupBloc`

## Assumptions
- Page sends **raw** input (plan said "trimmed"): the use cases already normalize (email trim + lowercase, phone digits) — trimming twice would put the rule in two places
- No focus nodes (plan listed them): `TextInputAction.next` moves focus by itself and `HikaTextField` has no `focusNode` param
- Password error shows under the field (frame API); the hint is hidden while there is an error — design shows a red hint under the meter instead
- `exists` on name / password (server never sends it today) → their invalid message, not nothing
- `signupTerms` has `{terms}` `{privacy}` placeholders so task 10 only turns them into links
- «بـ 01» keeps the tatweel `ـ` (not tashkeel)
- `HikaAppBar.title` is now optional: the design has back only and the `h1` in the body
- Email addresses are allowed in ARB values (user decision): `ahmed@gmail.com` is data like a number, not Arabic prose → ARB test + `CLAUDE.md` exception updated

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `StatefulWidget` owns the 4 controllers, disposes them | controllers in the Bloc state | text is UI state; the Bloc only needs it on submit | the page holds state |
| Button enabled via `ListenableBuilder` on `Listenable.merge(controllers)` | `setState` in every `onChanged` / a Bloc flag | rebuilds only the button; no event per keystroke for a pure UI rule | one more listenable |
| `BlocSelector` per field (`_ErrorSelector`) | one `BlocBuilder` around the form | a field rebuilds only when its own error changes | a small private widget |
| Error text from one `switch` on `(field, error)` record | a map / an extension on the enum | exhaustive: a new enum value breaks the build | presentation knows every combo |
| Password keystroke sends `SignupFieldEdited` + `SignupPasswordChanged` | one combined event | Bloc events stay single-purpose (decided in 06) | 2 events per keystroke |
| Email exception = regex in the ARB test | allow-list by key / change the placeholder | general rule, keeps the design text | a regex to keep simple |

## Thinking steps
1. Read the design: back-only bar, `h1`, 3 text fields, password + meter + hint, large button, terms line, gaps 14 / +2
2. Map every string to an ARB key with no punctuation
3. Split state: text + "all filled" = local UI; errors + strength = Bloc
4. Rebuild scope: button ← controllers, each field ← its error, meter ← strength
5. Tests with a `MockBloc`: stub `state`, then check what renders and what `add` gets

## Files
- `lib/features/auth/presentation/pages/signup_page.dart` — the form page
- `lib/core/widgets/hika_app_bar.dart` — `title` optional
- `lib/core/l10n/app_ar.arb` — 22 `signup*` keys (generated files regenerated)
- `test/features/auth/presentation/pages/signup_page_test.dart` — 22 page tests
- `test/core/widgets/hika_app_bar_test.dart` — no-title case
- `test/core/l10n/app_ar_text_test.dart` — email addresses allowed

## Principles & patterns
- **Smallest rebuild** — `BlocSelector` per field + `ListenableBuilder` on the button — overkill on a 1-field screen
- **Exhaustive switch on a record** — `_errorText` — overkill if there were only 1-2 messages
- **Single source of truth for rules** — raw input, use cases normalize — never overkill
- **Mock the Bloc, not the use cases** — page tests check rendering + events only; Bloc logic is in `signup_bloc_test`

## Tests
- `should disable the button when a field is empty` / `should enable ... when all four fields have text` — rule R3
- `should send the raw input when the button is tapped` — spaces + Arabic digits reach the Bloc untouched (proves the raw-input assumption)
- `should send field edited when typing in {name|email|phone}` — the hook that clears an error
- `should send field edited and password changed when typing the password` — in order
- `should show "<text>" when <field> has <error>` × 9 — every `(field, error)` combo incl. `exists` fallback on name
- `should show an error when the state emits it later` — UI reacts to the stream, not only the first state
- `should show / hide the hint ...` — hint vs password error
- `should show the strength from the state in the meter` — meter wired to `state.strength`
- `should not overflow when 360 wide with 130 % font and all errors` — worst case layout
- `HikaAppBar should show no title when none is given`
- Not tested: "editing clears the error" end to end — clearing is Bloc logic (tested in 06); the page only sends the event · loading / offline / success → task 09

## Quiz
1. Why does the button's enabled state live in the widget and not in `SignupState`?
2. What breaks if `_ErrorSelector` used `BlocBuilder` without a selector? Is it a bug or only a cost?
3. The plan said "send trimmed input". Why send raw, and which test protects that choice?
4. Why stub `bloc.state` with `when(...)` in most tests but use `whenListen` in one?
5. A new `SignupFieldError.blocked` is added to the domain. What does the compiler force you to change here?

## Diff
<!-- Code + tests only (no docs, no generated l10n). -->

````diff
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index e64f90d..fbdd5ec 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -345,5 +345,99 @@
         "example": "ضعيف"
       }
     }
+  },
+  "signupTitle": "إنشاء حساب",
+  "@signupTitle": {
+    "description": "Signup page title (M2-04-Signup)."
+  },
+  "signupNameLabel": "الاسم",
+  "@signupNameLabel": {
+    "description": "Signup name field label."
+  },
+  "signupNamePlaceholder": "أحمد محمد",
+  "@signupNamePlaceholder": {
+    "description": "Signup name field example."
+  },
+  "signupEmailLabel": "البريد الإلكتروني",
+  "@signupEmailLabel": {
+    "description": "Signup email field label."
+  },
+  "signupEmailPlaceholder": "ahmed@gmail.com",
+  "@signupEmailPlaceholder": {
+    "description": "Signup email field example (shown LTR)."
+  },
+  "signupPhoneLabel": "رقم الهاتف",
+  "@signupPhoneLabel": {
+    "description": "Signup phone field label."
+  },
+  "signupPhonePlaceholder": "01012345678",
+  "@signupPhonePlaceholder": {
+    "description": "Signup phone field example (shown LTR)."
+  },
+  "signupPasswordLabel": "كلمة المرور",
+  "@signupPasswordLabel": {
+    "description": "Signup password field label."
+  },
+  "signupPasswordHint": "8 أحرف على الأقل وإضافة رقم تجعلها أقوى",
+  "@signupPasswordHint": {
+    "description": "Hint under the signup strength meter, hidden while the password has an error."
+  },
+  "signupSubmit": "إنشاء حساب",
+  "@signupSubmit": {
+    "description": "Signup primary button, disabled until all four fields have text."
+  },
+  "signupTerms": "إنشاء الحساب يعني الموافقة على {terms} و{privacy}",
+  "@signupTerms": {
+    "description": "Line under the signup button. terms and privacy are the two link words (links come in auth 03-10).",
+    "placeholders": {
+      "terms": {
+        "type": "String",
+        "example": "الشروط"
+      },
+      "privacy": {
+        "type": "String",
+        "example": "سياسة الخصوصية"
+      }
+    }
+  },
+  "signupTermsLink": "الشروط",
+  "@signupTermsLink": {
+    "description": "Terms link word inside signupTerms."
+  },
+  "signupPrivacyLink": "سياسة الخصوصية",
+  "@signupPrivacyLink": {
+    "description": "Privacy link word inside signupTerms."
+  },
+  "signupNameTooShort": "الاسم قصير جدا",
+  "@signupNameTooShort": {
+    "description": "Signup name error: fewer than 2 characters after trimming."
+  },
+  "signupNameInvalid": "الاسم غير صالح",
+  "@signupNameInvalid": {
+    "description": "Signup name error: longer than 50 characters or has hidden characters (not designed)."
+  },
+  "signupEmailInvalid": "صيغة البريد الإلكتروني غير صحيحة",
+  "@signupEmailInvalid": {
+    "description": "Signup email error: not a valid email."
+  },
+  "signupEmailExists": "يوجد حساب بهذا البريد الإلكتروني",
+  "@signupEmailExists": {
+    "description": "Signup email error from the server: the email is already used."
+  },
+  "signupPhoneInvalid": "يجب أن يتكون رقم الهاتف من 11 رقما ويبدأ بـ 01",
+  "@signupPhoneInvalid": {
+    "description": "Signup phone error: not 11 digits starting with 01."
+  },
+  "signupPhoneExists": "يوجد حساب بهذا الرقم",
+  "@signupPhoneExists": {
+    "description": "Signup phone error from the server: the phone is already used."
+  },
+  "signupPasswordTooShort": "يجب ألا تقل كلمة المرور عن 8 أحرف",
+  "@signupPasswordTooShort": {
+    "description": "Signup password error: fewer than 8 characters."
+  },
+  "signupPasswordTooLong": "كلمة المرور طويلة جدا",
+  "@signupPasswordTooLong": {
+    "description": "Signup password error: more than 128 characters (not designed)."
   }
 }
diff --git a/lib/core/widgets/hika_app_bar.dart b/lib/core/widgets/hika_app_bar.dart
index 5737ca7..8f73b1c 100644
--- a/lib/core/widgets/hika_app_bar.dart
+++ b/lib/core/widgets/hika_app_bar.dart
@@ -9,13 +9,13 @@ import 'hika_icon_button.dart';
 /// The 56 app bar (design `M1-Navigation`) on Material `AppBar`, so `Scaffold`
 /// lays it out and the status bar style follows its color.
 ///
-/// Back comes first, only when the route can pop. The [title] is one line in
-/// `title`, read as a header. [actions] (usually `HikaIconButton.bare`) sit at
-/// the end, 4 apart.
+/// Back comes first, only when the route can pop. The optional [title] is one
+/// line in `title`, read as a header; leave it out when the page shows its own
+/// heading. [actions] (usually `HikaIconButton.bare`) sit at the end, 4 apart.
 class HikaAppBar extends StatelessWidget implements PreferredSizeWidget {
-  const HikaAppBar({required this.title, this.actions = const [], super.key});
+  const HikaAppBar({this.title, this.actions = const [], super.key});
 
-  final String title;
+  final String? title;
   final List<Widget> actions;
 
   static const height = 56.0;
@@ -51,7 +51,10 @@ class HikaAppBar extends StatelessWidget implements PreferredSizeWidget {
           : null,
       titleSpacing: canPop ? HikaSpacing.xs : HikaSpacing.screenMargin,
       titleTextStyle: context.textStyles.title.copyWith(color: c.textPrimary),
-      title: Text(title),
+      title: switch (title) {
+        final title? => Text(title),
+        null => null,
+      },
       actionsPadding: const EdgeInsetsDirectional.only(end: HikaSpacing.xs),
       actions: [
         for (final (i, action) in actions.indexed) ...[
diff --git a/test/core/l10n/app_ar_text_test.dart b/test/core/l10n/app_ar_text_test.dart
index 03174d8..ad25e75 100644
--- a/test/core/l10n/app_ar_text_test.dart
+++ b/test/core/l10n/app_ar_text_test.dart
@@ -4,7 +4,8 @@ import 'dart:io';
 import 'package:flutter_test/flutter_test.dart';
 
 // App-text rule (CLAUDE.md): no tashkeel and no punctuation in Arabic UI text.
-// Allowed: the currency `ج.م`, number / time formatting and `{placeholders}`.
+// Allowed: the currency `ج.م`, number / time formatting, email addresses and
+// `{placeholders}`.
 void main() {
   final arb = jsonDecode(
     File('lib/core/l10n/app_ar.arb').readAsStringSync(),
@@ -18,6 +19,7 @@ void main() {
 
   String checked(String value) => value
       .replaceAll('ج.م', '')
+      .replaceAll(RegExp(r'[^\s@]+@[^\s@]+\.[^\s@]+'), '')
       .replaceAll(RegExp(r'\{[^}]*\}'), '')
       .replaceAll(RegExp(r'\d[\d,.:]*\d'), '');
 
diff --git a/test/core/widgets/hika_app_bar_test.dart b/test/core/widgets/hika_app_bar_test.dart
index 14c2b78..49a6597 100644
--- a/test/core/widgets/hika_app_bar_test.dart
+++ b/test/core/widgets/hika_app_bar_test.dart
@@ -211,6 +211,15 @@ void main() {
       expect(phone.right, lessThan(tester.getRect(find.text(title)).left));
     });
 
+    testWidgets('should show no title when none is given', (tester) async {
+      // Arrange + Act
+      await pump(tester, const HikaAppBar(), canPop: true);
+
+      // Assert
+      expect(tester.widget<AppBar>(find.byType(AppBar)).title, isNull);
+      expect(tester.getSize(find.byType(HikaAppBar)).height, 56);
+    });
+
     testWidgets('should mark the title as a header', (tester) async {
       // Arrange
       final semantics = tester.ensureSemantics();
diff --git a/lib/features/auth/presentation/pages/signup_page.dart b/lib/features/auth/presentation/pages/signup_page.dart
new file mode 100644
index 0000000..8605111
--- /dev/null
+++ b/lib/features/auth/presentation/pages/signup_page.dart
@@ -0,0 +1,264 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_bloc/flutter_bloc.dart';
+
+import '../../../../core/l10n/generated/app_localizations.dart';
+import '../../../../core/theme/hika_spacing.dart';
+import '../../../../core/theme/theme_context.dart';
+import '../../../../core/widgets/hika_app_bar.dart';
+import '../../../../core/widgets/hika_button.dart';
+import '../../../../core/widgets/hika_password_field.dart';
+import '../../../../core/widgets/hika_text_field.dart';
+import '../../domain/signup/signup_rules.dart';
+import '../bloc/signup_bloc.dart';
+import '../widgets/password_strength_meter.dart';
+
+/// Signup form (design `M2-04-Signup`). Needs a [SignupBloc] above it.
+///
+/// Field errors come from the Bloc and show on submit only; typing in a field
+/// clears its error. The button stays disabled until all four fields have text.
+class SignupPage extends StatefulWidget {
+  const SignupPage({super.key});
+
+  @override
+  State<SignupPage> createState() => _SignupPageState();
+}
+
+class _SignupPageState extends State<SignupPage> {
+  final _name = TextEditingController();
+  final _email = TextEditingController();
+  final _phone = TextEditingController();
+  final _password = TextEditingController();
+
+  late final _controllers = [_name, _email, _phone, _password];
+  late final _fields = Listenable.merge(_controllers);
+
+  /// Design gap between the form rows.
+  static const _gap = 14.0;
+
+  bool get _allFilled => _controllers.every((c) => c.text.isNotEmpty);
+
+  @override
+  void dispose() {
+    _name.dispose();
+    _email.dispose();
+    _phone.dispose();
+    _password.dispose();
+    super.dispose();
+  }
+
+  void _edited(SignupField field) =>
+      context.read<SignupBloc>().add(SignupFieldEdited(field));
+
+  void _passwordChanged(String password) {
+    _edited(SignupField.password);
+    context.read<SignupBloc>().add(SignupPasswordChanged(password));
+  }
+
+  // Raw values: the use cases validate and normalize them.
+  void _submit() => context.read<SignupBloc>().add(
+    SignupSubmitted((
+      name: _name.text,
+      email: _email.text,
+      phone: _phone.text,
+      password: _password.text,
+    )),
+  );
+
+  @override
+  Widget build(BuildContext context) {
+    final l10n = AppLocalizations.of(context);
+    final colors = context.colors;
+    final textStyles = context.textStyles;
+    return Scaffold(
+      backgroundColor: colors.background,
+      appBar: const HikaAppBar(),
+      body: SafeArea(
+        top: false,
+        child: SingleChildScrollView(
+          padding: const EdgeInsets.fromLTRB(
+            HikaSpacing.screenMargin,
+            HikaSpacing.xs,
+            HikaSpacing.screenMargin,
+            HikaSpacing.xl,
+          ),
+          child: AutofillGroup(
+            child: Column(
+              crossAxisAlignment: CrossAxisAlignment.stretch,
+              spacing: _gap,
+              children: [
+                Semantics(
+                  header: true,
+                  child: Text(l10n.signupTitle, style: textStyles.h1),
+                ),
+                _ErrorSelector(
+                  field: SignupField.name,
+                  builder: (errorText) => HikaTextField(
+                    label: l10n.signupNameLabel,
+                    placeholder: l10n.signupNamePlaceholder,
+                    controller: _name,
+                    errorText: errorText,
+                    keyboardType: TextInputType.name,
+                    textInputAction: TextInputAction.next,
+                    autofillHints: const [AutofillHints.name],
+                    onChanged: (_) => _edited(SignupField.name),
+                  ),
+                ),
+                _ErrorSelector(
+                  field: SignupField.email,
+                  builder: (errorText) => HikaTextField(
+                    label: l10n.signupEmailLabel,
+                    placeholder: l10n.signupEmailPlaceholder,
+                    controller: _email,
+                    errorText: errorText,
+                    ltr: true,
+                    keyboardType: TextInputType.emailAddress,
+                    textInputAction: TextInputAction.next,
+                    autofillHints: const [AutofillHints.email],
+                    onChanged: (_) => _edited(SignupField.email),
+                  ),
+                ),
+                _ErrorSelector(
+                  field: SignupField.phone,
+                  builder: (errorText) => HikaTextField(
+                    label: l10n.signupPhoneLabel,
+                    placeholder: l10n.signupPhonePlaceholder,
+                    controller: _phone,
+                    errorText: errorText,
+                    ltr: true,
+                    keyboardType: TextInputType.phone,
+                    textInputAction: TextInputAction.next,
+                    autofillHints: const [AutofillHints.telephoneNumber],
+                    onChanged: (_) => _edited(SignupField.phone),
+                  ),
+                ),
+                _PasswordSection(
+                  controller: _password,
+                  onChanged: _passwordChanged,
+                ),
+                Padding(
+                  // Design: 2 more above the button than between the fields.
+                  padding: const EdgeInsets.only(top: 2),
+                  child: Column(
+                    crossAxisAlignment: CrossAxisAlignment.stretch,
+                    spacing: HikaSpacing.sm,
+                    children: [
+                      ListenableBuilder(
+                        listenable: _fields,
+                        builder: (context, _) => HikaButton.primary(
+                          label: l10n.signupSubmit,
+                          size: HikaButtonSize.large,
+                          onPressed: _allFilled ? _submit : null,
+                        ),
+                      ),
+                      const _TermsLine(),
+                    ],
+                  ),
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
+/// Rebuilds [builder] only when this [field]'s error changes.
+class _ErrorSelector extends StatelessWidget {
+  const _ErrorSelector({required this.field, required this.builder});
+
+  final SignupField field;
+  final Widget Function(String? errorText) builder;
+
+  @override
+  Widget build(BuildContext context) {
+    return BlocSelector<SignupBloc, SignupState, SignupFieldError?>(
+      selector: (state) => state.fieldErrors[field],
+      builder: (context, error) => builder(
+        error == null
+            ? null
+            : _errorText(AppLocalizations.of(context), field, error),
+      ),
+    );
+  }
+}
+
+/// Password field, strength meter, then the hint. While the password has an
+/// error the field shows it and the hint is hidden.
+class _PasswordSection extends StatelessWidget {
+  const _PasswordSection({required this.controller, required this.onChanged});
+
+  final TextEditingController controller;
+  final ValueChanged<String> onChanged;
+
+  @override
+  Widget build(BuildContext context) {
+    final l10n = AppLocalizations.of(context);
+    return BlocSelector<SignupBloc, SignupState, SignupFieldError?>(
+      selector: (state) => state.fieldErrors[SignupField.password],
+      builder: (context, error) => Column(
+        crossAxisAlignment: CrossAxisAlignment.stretch,
+        spacing: HikaSpacing.inline,
+        children: [
+          HikaPasswordField(
+            label: l10n.signupPasswordLabel,
+            controller: controller,
+            errorText: error == null
+                ? null
+                : _errorText(l10n, SignupField.password, error),
+            textInputAction: TextInputAction.done,
+            autofillHints: const [AutofillHints.newPassword],
+            onChanged: onChanged,
+          ),
+          BlocSelector<SignupBloc, SignupState, PasswordStrength>(
+            selector: (state) => state.strength,
+            builder: (context, strength) =>
+                PasswordStrengthMeter(strength: strength),
+          ),
+          if (error == null)
+            Text(
+              l10n.signupPasswordHint,
+              style: context.textStyles.caption.copyWith(
+                color: context.colors.textSecondary,
+              ),
+            ),
+        ],
+      ),
+    );
+  }
+}
+
+/// Plain text here; the two words become links in auth 03-10.
+class _TermsLine extends StatelessWidget {
+  const _TermsLine();
+
+  @override
+  Widget build(BuildContext context) {
+    final l10n = AppLocalizations.of(context);
+    return Text(
+      l10n.signupTerms(l10n.signupTermsLink, l10n.signupPrivacyLink),
+      textAlign: TextAlign.center,
+      style: context.textStyles.caption.copyWith(
+        color: context.colors.textSecondary,
+      ),
+    );
+  }
+}
+
+/// Name and password never get `exists` from the server today; if they do,
+/// they show their own invalid message rather than nothing.
+String _errorText(
+  AppLocalizations l10n,
+  SignupField field,
+  SignupFieldError error,
+) => switch ((field, error)) {
+  (SignupField.name, SignupFieldError.tooShort) => l10n.signupNameTooShort,
+  (SignupField.name, _) => l10n.signupNameInvalid,
+  (SignupField.email, SignupFieldError.exists) => l10n.signupEmailExists,
+  (SignupField.email, _) => l10n.signupEmailInvalid,
+  (SignupField.phone, SignupFieldError.exists) => l10n.signupPhoneExists,
+  (SignupField.phone, _) => l10n.signupPhoneInvalid,
+  (SignupField.password, SignupFieldError.tooShort) =>
+    l10n.signupPasswordTooShort,
+  (SignupField.password, _) => l10n.signupPasswordTooLong,
+};
diff --git a/test/features/auth/presentation/pages/signup_page_test.dart b/test/features/auth/presentation/pages/signup_page_test.dart
new file mode 100644
index 0000000..1b2156f
--- /dev/null
+++ b/test/features/auth/presentation/pages/signup_page_test.dart
@@ -0,0 +1,284 @@
+import 'package:bloc_test/bloc_test.dart';
+import 'package:flutter/material.dart';
+import 'package:flutter_bloc/flutter_bloc.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_button.dart';
+import 'package:hika_app/features/auth/domain/signup/signup_rules.dart';
+import 'package:hika_app/features/auth/presentation/bloc/signup_bloc.dart';
+import 'package:hika_app/features/auth/presentation/pages/signup_page.dart';
+import 'package:mocktail/mocktail.dart';
+
+class _MockSignupBloc extends MockBloc<SignupEvent, SignupState>
+    implements SignupBloc {}
+
+const _hint = '8 أحرف على الأقل وإضافة رقم تجعلها أقوى';
+
+Future<void> _pump(WidgetTester tester, SignupBloc bloc) {
+  return tester.pumpWidget(
+    MaterialApp(
+      theme: HikaTheme.light(),
+      locale: const Locale('ar'),
+      localizationsDelegates: AppLocalizations.localizationsDelegates,
+      supportedLocales: AppLocalizations.supportedLocales,
+      home: BlocProvider<SignupBloc>.value(
+        value: bloc,
+        child: const SignupPage(),
+      ),
+    ),
+  );
+}
+
+/// The four inputs in form order: name, email, phone, password.
+Finder _input(SignupField field) => find.byType(TextField).at(field.index);
+
+VoidCallback? _onSubmit(WidgetTester tester) =>
+    tester.widget<HikaButton>(find.byType(HikaButton)).onPressed;
+
+Future<void> _fillAll(WidgetTester tester) async {
+  await tester.enterText(_input(SignupField.name), ' أحمد ');
+  await tester.enterText(_input(SignupField.email), 'A@B.com ');
+  await tester.enterText(_input(SignupField.phone), '٠١٠ 12345678');
+  await tester.enterText(_input(SignupField.password), 'secret12');
+  await tester.pump();
+}
+
+void main() {
+  late _MockSignupBloc bloc;
+
+  setUpAll(() {
+    registerFallbackValue(const SignupFieldEdited(SignupField.name));
+  });
+
+  setUp(() {
+    bloc = _MockSignupBloc();
+    when(() => bloc.state).thenReturn(const SignupState());
+  });
+
+  group('SignupPage', () {
+    testWidgets('should disable the button when a field is empty', (
+      tester,
+    ) async {
+      // Arrange
+      await _pump(tester, bloc);
+
+      // Act: three of four filled
+      await tester.enterText(_input(SignupField.name), 'أحمد');
+      await tester.enterText(_input(SignupField.email), 'a@b.com');
+      await tester.enterText(_input(SignupField.phone), '01012345678');
+      await tester.pump();
+
+      // Assert
+      expect(_onSubmit(tester), isNull);
+    });
+
+    testWidgets('should enable the button when all four fields have text', (
+      tester,
+    ) async {
+      // Arrange
+      await _pump(tester, bloc);
+
+      // Act
+      await _fillAll(tester);
+
+      // Assert
+      expect(_onSubmit(tester), isNotNull);
+    });
+
+    testWidgets('should send the raw input when the button is tapped', (
+      tester,
+    ) async {
+      // Arrange
+      await _pump(tester, bloc);
+      await _fillAll(tester);
+
+      // Act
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
+      ).called(1);
+    });
+
+    for (final field in [
+      SignupField.name,
+      SignupField.email,
+      SignupField.phone,
+    ]) {
+      testWidgets('should send field edited when typing in ${field.name}', (
+        tester,
+      ) async {
+        // Arrange
+        await _pump(tester, bloc);
+
+        // Act
+        await tester.enterText(_input(field), 'x');
+
+        // Assert
+        verify(() => bloc.add(SignupFieldEdited(field))).called(1);
+      });
+    }
+
+    testWidgets(
+      'should send field edited and password changed when typing the password',
+      (tester) async {
+        // Arrange
+        await _pump(tester, bloc);
+
+        // Act
+        await tester.enterText(_input(SignupField.password), 'abc');
+
+        // Assert
+        verifyInOrder([
+          () => bloc.add(const SignupFieldEdited(SignupField.password)),
+          () => bloc.add(const SignupPasswordChanged('abc')),
+        ]);
+      },
+    );
+
+    const errorTexts = [
+      (SignupField.name, SignupFieldError.tooShort, 'الاسم قصير جدا'),
+      (SignupField.name, SignupFieldError.invalid, 'الاسم غير صالح'),
+      (SignupField.name, SignupFieldError.exists, 'الاسم غير صالح'),
+      (
+        SignupField.email,
+        SignupFieldError.invalid,
+        'صيغة البريد الإلكتروني غير صحيحة',
+      ),
+      (
+        SignupField.email,
+        SignupFieldError.exists,
+        'يوجد حساب بهذا البريد الإلكتروني',
+      ),
+      (
+        SignupField.phone,
+        SignupFieldError.invalid,
+        'يجب أن يتكون رقم الهاتف من 11 رقما ويبدأ بـ 01',
+      ),
+      (SignupField.phone, SignupFieldError.exists, 'يوجد حساب بهذا الرقم'),
+      (
+        SignupField.password,
+        SignupFieldError.tooShort,
+        'يجب ألا تقل كلمة المرور عن 8 أحرف',
+      ),
+      (SignupField.password, SignupFieldError.invalid, 'كلمة المرور طويلة جدا'),
+    ];
+    for (final (field, error, text) in errorTexts) {
+      testWidgets('should show "$text" when ${field.name} has ${error.name}', (
+        tester,
+      ) async {
+        // Arrange
+        when(() => bloc.state)
+            .thenReturn(SignupState(fieldErrors: {field: error}));
+
+        // Act
+        await _pump(tester, bloc);
+
+        // Assert
+        expect(find.text(text), findsOneWidget);
+      });
+    }
+
+    testWidgets('should show an error when the state emits it later', (
+      tester,
+    ) async {
+      // Arrange
+      whenListen(
+        bloc,
+        Stream.value(
+          const SignupState(
+            fieldErrors: {SignupField.email: SignupFieldError.exists},
+          ),
+        ),
+        initialState: const SignupState(),
+      );
+      await _pump(tester, bloc);
+
+      // Act
+      await tester.pump();
+
+      // Assert
+      expect(find.text('يوجد حساب بهذا البريد الإلكتروني'), findsOneWidget);
+    });
+
+    testWidgets('should show the hint when the password has no error', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await _pump(tester, bloc);
+
+      // Assert
+      expect(find.text(_hint), findsOneWidget);
+    });
+
+    testWidgets('should hide the hint when the password has an error', (
+      tester,
+    ) async {
+      // Arrange
+      when(() => bloc.state).thenReturn(
+        const SignupState(
+          fieldErrors: {SignupField.password: SignupFieldError.tooShort},
+        ),
+      );
+
+      // Act
+      await _pump(tester, bloc);
+
+      // Assert
+      expect(find.text(_hint), findsNothing);
+    });
+
+    testWidgets('should show the strength from the state in the meter', (
+      tester,
+    ) async {
+      // Arrange
+      when(() => bloc.state)
+          .thenReturn(const SignupState(strength: PasswordStrength.medium));
+
+      // Act
+      await _pump(tester, bloc);
+
+      // Assert
+      expect(find.text('متوسط'), findsOneWidget);
+    });
+
+    testWidgets(
+      'should not overflow when 360 wide with 130 % font and all errors',
+      (tester) async {
+        // Arrange
+        tester.view.physicalSize = const Size(360, 640);
+        tester.view.devicePixelRatio = 1;
+        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
+        addTearDown(tester.view.reset);
+        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
+        when(() => bloc.state).thenReturn(
+          const SignupState(
+            fieldErrors: {
+              SignupField.name: SignupFieldError.tooShort,
+              SignupField.email: SignupFieldError.exists,
+              SignupField.phone: SignupFieldError.invalid,
+              SignupField.password: SignupFieldError.tooShort,
+            },
+            strength: PasswordStrength.weak,
+          ),
+        );
+
+        // Act
+        await _pump(tester, bloc);
+
+        // Assert
+        expect(tester.takeException(), isNull);
+      },
+    );
+  });
+}
````
