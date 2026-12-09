# auth-03-18 — First + last name side by side

## Problem
- Decision 4 (F3): the server and client already take `firstName` + `lastName` (tasks 15, 16), but the signup page still had one name field and sent `lastName: ''`
- Now: one row with 2 fields, each with its own label, autofill, error and controller

## Assumptions
- First name on the start side (= right in RTL), as in normal Arabic reading order
- Error words per part («الاسم الأول قصير جدا» / «الاسم الأخير قصير جدا») instead of one shared «الاسم قصير جدا»: with 2 fields side by side the user must know which one is wrong
- `exists` on a name part shows the «invalid» text (server never sends it for names; same as before)
- Gap between the 2 fields = `HikaSpacing.md` (token, no design value given)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `Row` + 2 `Expanded` + `spacing: HikaSpacing.md` | `Wrap` · two rows (one field each) | Design = 2 equal halves on one line; `Row.spacing` needs no `SizedBox` | Each field is ~half width at 360 px (fine for names) |
| `crossAxisAlignment: start` | default `center` | One part's error line makes it taller; `center` would push the other field down | none |
| Each half is its own `_ErrorSelector` | One `BlocSelector` for both parts | Error in first name rebuilds only first name | 2 selectors instead of 1 |
| 4 error keys (2 per part) + 2 labels replace `signupName*` | Keep one shared message | Clear which part is wrong | 3 more ARB keys |
| `_errorText` switch: one arm per `(part, error)` | `||` pattern on both parts (old) | Different text per part now; switch stays exhaustive | 2 more arms |
| Autofill `givenName` / `familyName` | `name` on both | Password managers fill each part right | none |
| Test helper `_input(field)` = `field.index` | Keep `_formOrder` list | Form order now equals `SignupField` order (5 fields), one less list to keep in sync | Test breaks if the enum order or form order changes (wanted) |

## Thinking steps
1. Back end and Bloc already take both parts → only the page and its ARB change
2. Layout: 2 halves → `Row` + `Expanded`; errors under each half → top align so they don't move each other
3. State: second controller → add to `_controllers` (button rule + `Listenable.merge`) and to `dispose`
4. Submit: replace the interim `lastName: ''` with `_lastName.text`
5. Messages: per part → split ARB keys and `_errorText` arms
6. Tests: every rule that said «4 fields» now covers 5 · new tests for position (RTL) and each error under its own field · overflow test with both name errors

## Files
- `lib/features/auth/presentation/pages/signup_page.dart` — name row, 2nd controller (+ dispose), autofill, submit sends `lastName`, `_errorText` per part
- `lib/core/l10n/app_ar.arb` — `signup{First,Last}Name{Label,TooShort,Invalid}` replace `signupName{Label,TooShort,Invalid}` (+ generated l10n)
- `test/features/auth/presentation/pages/signup_page_test.dart` — 5-field rules, last name cases, RTL position, error placement

## Principles & patterns
- **Smallest widget rebuild** — one `_ErrorSelector` per half — overkill if the state rarely changes (here it changes on every edit / submit)
- **Exhaustive `switch` on a record** — `(field, error)` arms per part; the compiler flags a missing case — overkill when every case maps to the same text
- **Logical (start / end) layout, not left / right** — `Row` follows `Directionality`, so RTL puts first name on the right for free — hard-coding right would break an LTR locale later
- **Test the rule over all values (`for` over `SignupField.values`)** — a new field is covered with no new test — overkill when values behave differently

## Tests
- `should disable the button when {field} is empty` × 5 — fill all, clear one; replaces the old single «3 of 4 filled» test, so `lastName` is part of the rule
- `should enable the button when all five fields have text` — the positive side
- `should send field edited only for {field} when typing in it` × 4 (+ `lastName`) — asserts the captured events list is exactly `[SignupFieldEdited(field)]`, so typing in last name cannot send first name (= «editing one clears only its error»)
- Error rows (+3 `lastName`: tooShort, invalid, exists) — each part maps to its own text
- `should put the first name on the right in RTL` — compares centers: first `dx` > last `dx`, same `dy` (same row)
- `should show each name error under its own field` — both errors at once, each found inside its own `HikaTextField`
- Overflow at 360 px / 130 % — now with a `lastName` error too
- Submit + retry send `lastName: 'علي '` — untrimmed (trimming is the use case's job)
- Mutations (4/4 killed in half 1): submit `lastName = firstName` · last name edit sends `firstName` · last tooShort shows the first text · button ignores `lastName`
- Not tested: autofill hints (platform behavior, no visible effect in a widget test) · gap size (token value)

## Quiz
1. Why `crossAxisAlignment.start` on the name row? What would the user see with the default?
2. Why is first name on the right without any `TextDirection` code in the page?
3. The field-edited test now checks `captured == [SignupFieldEdited(field)]` instead of `verify(...).called(1)`. Which bug does the new check catch that the old one missed?
4. Why one `_ErrorSelector` per half and not one around the whole row?
5. `_input(field)` uses `field.index`. What breaks if someone reorders `SignupField`, and is that good or bad?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Same as the task commit. -->

````diff
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index 0226647..26a76d9 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -350,9 +350,13 @@
   "@signupTitle": {
     "description": "Signup page title (M2-04-Signup)."
   },
-  "signupNameLabel": "الاسم",
-  "@signupNameLabel": {
-    "description": "Signup name field label."
+  "signupFirstNameLabel": "الاسم الأول",
+  "@signupFirstNameLabel": {
+    "description": "Signup first name field label (start side of the name row)."
+  },
+  "signupLastNameLabel": "الاسم الأخير",
+  "@signupLastNameLabel": {
+    "description": "Signup last name field label (end side of the name row)."
   },
   "signupEmailLabel": "البريد الإلكتروني",
   "@signupEmailLabel": {
@@ -400,13 +404,21 @@
   "@signupLinkOpenFailed": {
     "description": "Snackbar when the terms or privacy page cannot be opened."
   },
-  "signupNameTooShort": "الاسم قصير جدا",
-  "@signupNameTooShort": {
-    "description": "Signup name error: fewer than 2 characters after trimming."
+  "signupFirstNameTooShort": "الاسم الأول قصير جدا",
+  "@signupFirstNameTooShort": {
+    "description": "Signup first name error: fewer than 2 characters after trimming."
+  },
+  "signupFirstNameInvalid": "الاسم الأول غير صالح",
+  "@signupFirstNameInvalid": {
+    "description": "Signup first name error: longer than 50 characters or has hidden characters (not designed)."
+  },
+  "signupLastNameTooShort": "الاسم الأخير قصير جدا",
+  "@signupLastNameTooShort": {
+    "description": "Signup last name error: fewer than 2 characters after trimming."
   },
-  "signupNameInvalid": "الاسم غير صالح",
-  "@signupNameInvalid": {
-    "description": "Signup name error: longer than 50 characters or has hidden characters (not designed)."
+  "signupLastNameInvalid": "الاسم الأخير غير صالح",
+  "@signupLastNameInvalid": {
+    "description": "Signup last name error: longer than 50 characters or has hidden characters (not designed)."
   },
   "signupEmailInvalid": "صيغة البريد الإلكتروني غير صحيحة",
   "@signupEmailInvalid": {
diff --git a/lib/features/auth/presentation/pages/signup_page.dart b/lib/features/auth/presentation/pages/signup_page.dart
index 51565a5..79b6150 100644
--- a/lib/features/auth/presentation/pages/signup_page.dart
+++ b/lib/features/auth/presentation/pages/signup_page.dart
@@ -24,7 +24,7 @@ import '../widgets/password_strength_meter.dart';
 /// Signup form (design `M2-04-Signup`). Needs a [SignupBloc] above it.
 ///
 /// Field errors come from the Bloc and show on submit only; typing in a field
-/// clears its error. The button stays disabled until all four fields have text.
+/// clears its error. The button stays disabled until all five fields have text.
 /// While loading the form ignores input; offline and error show an alert above
 /// the button and keep the typed data. Success goes home with a snackbar.
 class SignupPage extends StatefulWidget {
@@ -38,12 +38,13 @@ class SignupPage extends StatefulWidget {
 }
 
 class _SignupPageState extends State<SignupPage> {
-  final _name = TextEditingController();
+  final _firstName = TextEditingController();
+  final _lastName = TextEditingController();
   final _email = TextEditingController();
   final _phone = TextEditingController();
   final _password = TextEditingController();
 
-  late final _controllers = [_name, _email, _phone, _password];
+  late final _controllers = [_firstName, _lastName, _email, _phone, _password];
   late final _fields = Listenable.merge(_controllers);
 
   /// Design gap between the form rows.
@@ -53,7 +54,8 @@ class _SignupPageState extends State<SignupPage> {
 
   @override
   void dispose() {
-    _name.dispose();
+    _firstName.dispose();
+    _lastName.dispose();
     _email.dispose();
     _phone.dispose();
     _password.dispose();
@@ -75,8 +77,8 @@ class _SignupPageState extends State<SignupPage> {
     FocusScope.of(context).unfocus();
     context.read<SignupBloc>().add(
       SignupSubmitted((
-        firstName: _name.text,
-        lastName: '',
+        firstName: _firstName.text,
+        lastName: _lastName.text,
         email: _email.text,
         phone: _phone.text,
         password: _password.text,
@@ -125,17 +127,41 @@ class _SignupPageState extends State<SignupPage> {
                       header: true,
                       child: Text(l10n.signupTitle, style: textStyles.h1),
                     ),
-                    _ErrorSelector(
-                      field: SignupField.firstName,
-                      builder: (errorText) => HikaTextField(
-                        label: l10n.signupNameLabel,
-                        controller: _name,
-                        errorText: errorText,
-                        keyboardType: TextInputType.name,
-                        textInputAction: TextInputAction.next,
-                        autofillHints: const [AutofillHints.name],
-                        onChanged: (_) => _edited(SignupField.firstName),
-                      ),
+                    // First name on the start side (right in RTL). Top
+                    // aligned: one part's error must not move the other.
+                    Row(
+                      crossAxisAlignment: CrossAxisAlignment.start,
+                      spacing: HikaSpacing.md,
+                      children: [
+                        Expanded(
+                          child: _ErrorSelector(
+                            field: SignupField.firstName,
+                            builder: (errorText) => HikaTextField(
+                              label: l10n.signupFirstNameLabel,
+                              controller: _firstName,
+                              errorText: errorText,
+                              keyboardType: TextInputType.name,
+                              textInputAction: TextInputAction.next,
+                              autofillHints: const [AutofillHints.givenName],
+                              onChanged: (_) => _edited(SignupField.firstName),
+                            ),
+                          ),
+                        ),
+                        Expanded(
+                          child: _ErrorSelector(
+                            field: SignupField.lastName,
+                            builder: (errorText) => HikaTextField(
+                              label: l10n.signupLastNameLabel,
+                              controller: _lastName,
+                              errorText: errorText,
+                              keyboardType: TextInputType.name,
+                              textInputAction: TextInputAction.next,
+                              autofillHints: const [AutofillHints.familyName],
+                              onChanged: (_) => _edited(SignupField.lastName),
+                            ),
+                          ),
+                        ),
+                      ],
                     ),
                     _ErrorSelector(
                       field: SignupField.email,
@@ -409,9 +435,12 @@ String _errorText(
   SignupField field,
   SignupFieldError error,
 ) => switch ((field, error)) {
-  (SignupField.firstName || SignupField.lastName, SignupFieldError.tooShort) =>
-    l10n.signupNameTooShort,
-  (SignupField.firstName || SignupField.lastName, _) => l10n.signupNameInvalid,
+  (SignupField.firstName, SignupFieldError.tooShort) =>
+    l10n.signupFirstNameTooShort,
+  (SignupField.firstName, _) => l10n.signupFirstNameInvalid,
+  (SignupField.lastName, SignupFieldError.tooShort) =>
+    l10n.signupLastNameTooShort,
+  (SignupField.lastName, _) => l10n.signupLastNameInvalid,
   (SignupField.email, SignupFieldError.exists) => l10n.signupEmailExists,
   (SignupField.email, _) => l10n.signupEmailInvalid,
   (SignupField.phone, SignupFieldError.exists) => l10n.signupPhoneExists,
diff --git a/test/features/auth/presentation/pages/signup_page_test.dart b/test/features/auth/presentation/pages/signup_page_test.dart
index 5f1fc6c..e5ab4eb 100644
--- a/test/features/auth/presentation/pages/signup_page_test.dart
+++ b/test/features/auth/presentation/pages/signup_page_test.dart
@@ -12,6 +12,7 @@ import 'package:hika_app/core/result/api_result.dart';
 import 'package:hika_app/core/router/app_routes.dart';
 import 'package:hika_app/core/theme/hika_theme.dart';
 import 'package:hika_app/core/widgets/hika_button.dart';
+import 'package:hika_app/core/widgets/hika_text_field.dart';
 import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
 import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
 import 'package:hika_app/features/auth/domain/signup/signup_rules.dart';
@@ -130,22 +131,22 @@ bool _anyFieldFocused(WidgetTester tester) => tester
     .widgetList<EditableText>(find.byType(EditableText))
     .any((e) => e.focusNode.hasFocus);
 
-/// The four inputs in form order: one name field (first name), email, phone,
-/// password.
-const _formOrder = [
-  SignupField.firstName,
-  SignupField.email,
-  SignupField.phone,
-  SignupField.password,
-];
+/// The five inputs follow [SignupField] order: first name, last name, email,
+/// phone, password.
+Finder _input(SignupField field) => find.byType(TextField).at(field.index);
 
-Finder _input(SignupField field) =>
-    find.byType(TextField).at(_formOrder.indexOf(field));
+/// The [HikaTextField] of a name part: first name is the first one.
+Finder _nameField(SignupField part) =>
+    find.byType(HikaTextField).at(part == SignupField.firstName ? 0 : 1);
+
+const _firstTooShort = 'الاسم الأول قصير جدا';
+const _lastTooShort = 'الاسم الأخير قصير جدا';
 
 VoidCallback? _onSubmit(WidgetTester tester) => _button(tester).onPressed;
 
 Future<void> _fillAll(WidgetTester tester) async {
   await tester.enterText(_input(SignupField.firstName), ' أحمد ');
+  await tester.enterText(_input(SignupField.lastName), 'علي ');
   await tester.enterText(_input(SignupField.email), 'A@B.com ');
   await tester.enterText(_input(SignupField.phone), '٠١٠ 12345678');
   await tester.enterText(_input(SignupField.password), 'secret12');
@@ -165,23 +166,24 @@ void main() {
   });
 
   group('SignupPage', () {
-    testWidgets('should disable the button when a field is empty', (
-      tester,
-    ) async {
-      // Arrange
-      await _pump(tester, bloc);
+    for (final empty in SignupField.values) {
+      testWidgets('should disable the button when ${empty.name} is empty', (
+        tester,
+      ) async {
+        // Arrange
+        await _pump(tester, bloc);
+        await _fillAll(tester);
 
-      // Act: three of four filled
-      await tester.enterText(_input(SignupField.firstName), 'أحمد');
-      await tester.enterText(_input(SignupField.email), 'a@b.com');
-      await tester.enterText(_input(SignupField.phone), '01012345678');
-      await tester.pump();
+        // Act: four of five filled
+        await tester.enterText(_input(empty), '');
+        await tester.pump();
 
-      // Assert
-      expect(_onSubmit(tester), isNull);
-    });
+        // Assert
+        expect(_onSubmit(tester), isNull);
+      });
+    }
 
-    testWidgets('should enable the button when all four fields have text', (
+    testWidgets('should enable the button when all five fields have text', (
       tester,
     ) async {
       // Arrange
@@ -210,7 +212,7 @@ void main() {
         () => bloc.add(
           const SignupSubmitted((
             firstName: ' أحمد ',
-            lastName: '',
+            lastName: 'علي ',
             email: 'A@B.com ',
             phone: '٠١٠ 12345678',
             password: 'secret12',
@@ -221,12 +223,12 @@ void main() {
 
     for (final field in [
       SignupField.firstName,
+      SignupField.lastName,
       SignupField.email,
       SignupField.phone,
     ]) {
-      testWidgets('should send field edited when typing in ${field.name}', (
-        tester,
-      ) async {
+      testWidgets('should send field edited only for ${field.name} when '
+          'typing in it', (tester) async {
         // Arrange
         await _pump(tester, bloc);
 
@@ -234,7 +236,9 @@ void main() {
         await tester.enterText(_input(field), 'x');
 
         // Assert
-        verify(() => bloc.add(SignupFieldEdited(field))).called(1);
+        expect(verify(() => bloc.add(captureAny())).captured, [
+          SignupFieldEdited(field),
+        ]);
       });
     }
 
@@ -256,9 +260,12 @@ void main() {
     );
 
     const errorTexts = [
-      (SignupField.firstName, SignupFieldError.tooShort, 'الاسم قصير جدا'),
-      (SignupField.firstName, SignupFieldError.invalid, 'الاسم غير صالح'),
-      (SignupField.firstName, SignupFieldError.exists, 'الاسم غير صالح'),
+      (SignupField.firstName, SignupFieldError.tooShort, _firstTooShort),
+      (SignupField.firstName, SignupFieldError.invalid, 'الاسم الأول غير صالح'),
+      (SignupField.firstName, SignupFieldError.exists, 'الاسم الأول غير صالح'),
+      (SignupField.lastName, SignupFieldError.tooShort, _lastTooShort),
+      (SignupField.lastName, SignupFieldError.invalid, 'الاسم الأخير غير صالح'),
+      (SignupField.lastName, SignupFieldError.exists, 'الاسم الأخير غير صالح'),
       (
         SignupField.email,
         SignupFieldError.invalid,
@@ -298,6 +305,47 @@ void main() {
       });
     }
 
+    testWidgets('should put the first name on the right in RTL', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await _pump(tester, bloc);
+
+      // Assert
+      final first = tester.getCenter(_input(SignupField.firstName));
+      final last = tester.getCenter(_input(SignupField.lastName));
+      expect(first.dx, greaterThan(last.dx));
+      expect(first.dy, last.dy);
+    });
+
+    testWidgets('should show each name error under its own field', (
+      tester,
+    ) async {
+      // Arrange
+      when(() => bloc.state).thenReturn(
+        const SignupState(
+          fieldErrors: {
+            SignupField.firstName: SignupFieldError.tooShort,
+            SignupField.lastName: SignupFieldError.tooShort,
+          },
+        ),
+      );
+
+      // Act
+      await _pump(tester, bloc);
+
+      // Assert
+      for (final (part, text) in [
+        (SignupField.firstName, _firstTooShort),
+        (SignupField.lastName, _lastTooShort),
+      ]) {
+        expect(
+          find.descendant(of: _nameField(part), matching: find.text(text)),
+          findsOneWidget,
+        );
+      }
+    });
+
     testWidgets('should show an error when the state emits it later', (
       tester,
     ) async {
@@ -395,6 +443,7 @@ void main() {
           const SignupState(
             fieldErrors: {
               SignupField.firstName: SignupFieldError.tooShort,
+              SignupField.lastName: SignupFieldError.invalid,
               SignupField.email: SignupFieldError.exists,
               SignupField.phone: SignupFieldError.invalid,
               SignupField.password: SignupFieldError.tooShort,
@@ -517,7 +566,7 @@ void main() {
         () => bloc.add(
           const SignupSubmitted((
             firstName: ' أحمد ',
-            lastName: '',
+            lastName: 'علي ',
             email: 'A@B.com ',
             phone: '٠١٠ 12345678',
             password: 'secret12',
````
