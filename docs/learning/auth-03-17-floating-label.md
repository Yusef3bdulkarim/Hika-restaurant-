# auth-03-17 — Floating label in all fields

## Problem
- User feedback F5: no example text inside fields; the label sits inside the empty field and floats onto the border when the user focuses or types
- Decision 5: this is a core change for **every** app field (text, password, multiline, dropdown), not a signup flag

## Assumptions
- Deviates from `M1-Inputs` (label above + example inside) on the user's request (decision 5)
- Search field untouched: it has no label, its hint stays (`placeholder:` in the gallery search row is the search field's own param)
- Disabled label = `textSecondary` («as today», the old label above used the same color when disabled)
- Field height stays 52: the floating label sits on the outline border and adds no height

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Use Flutter's own `InputDecoration.labelText` + `FloatingLabelBehavior.auto` | Hand-made label in a `Stack` with an animation | Material already animates, positions, cuts the border gap and gives semantics | Less control over exact float position / gap |
| One `WidgetStateTextStyle` for both `labelStyle` and `floatingLabelStyle` | Two separate styles · `ThemeData.inputDecorationTheme` | One color rule for resting + floating; the decoration already lives in `hikaFieldDecoration` | Same size for both: Material scales the floating label itself (0.75) |
| Label color rule: disabled → `textSecondary` · error → `errorFg` (wins over focus) · focused → `primary` · idle → `textSecondary` | Let focus win over error | The user must keep seeing the field is wrong while fixing it | none |
| Error color from `hasError`, not `WidgetState.error` | Pass `errorText` to the decoration | `HikaFieldFrame` draws the error line (announced, with icon); the decoration never gets `errorText`, so `WidgetState.error` is never set | `hasError` must be passed by every field (already was, for the border) |
| Remove `MergeSemantics` + label `Text` from `HikaFieldFrame` | Keep the frame label hidden from semantics | The `TextField` already reads its decoration label → keeping both would read the label twice | Frame lost `label` / `enabled` params (all callers updated) |
| Remove `placeholder` and `ltr` from `hikaFieldDecoration` | Keep them unused | `placeholder` gone by decision · `ltr` only fed `hintTextDirection`; no hint = dead param | Text field keeps its own `ltr` (text direction) |
| Dropdown child = `Text(value ?? '')` always | `null` child when empty | Found: empty dropdown was 28 high (the placeholder used to give it its line) → an empty line keeps 52 | An empty `Text` node; `isEmpty` still from `value == null` |
| Multiline `.copyWith(alignLabelWithHint: true)` | Leave it centered | Resting label belongs on the first line of a tall box, not its middle | One field-specific override |
| One commit, no 17a / 17b split | Split per plan note (> ~150 lines) | lib ~130 lines (+ generated l10n); a split would leave callers with removed params between commits | Tests ~200 lines in one review |

## Thinking steps
1. Where is the label today? `HikaFieldFrame` (above) → move it into the decoration so every field gets it at once
2. Placeholder and floating label fight for the same spot → remove `placeholder` everywhere (fields, gallery, signup, ARB)
3. Colors: list states (idle, focused, error, disabled) → one `switch` over a record `(enabled, hasError, focused)`, ordered by priority
4. Semantics: label now lives in the `TextField` → drop `MergeSemantics`, prove the label is read once (exact-label finder)
5. Check side effects per field: dropdown height dropped to 28 → fixed · multiline label in the middle → `alignLabelWithHint`
6. Check layout: signup at 360 px / 130 % and gallery overflow tests still pass

## Files
- `lib/core/widgets/hika_field_parts.dart` — decoration gets `required label`, color rule, float behavior · frame keeps only field + error / helper
- `lib/core/widgets/hika_text_field.dart` — no `placeholder`, passes `label` to the decoration
- `lib/core/widgets/hika_password_field.dart` — passes `label`, drops `ltr: true` (hint only)
- `lib/core/widgets/hika_multiline_field.dart` — no `placeholder`, label on the first line
- `lib/core/widgets/hika_dropdown_field.dart` — no `placeholder`, empty `Text` keeps 52 high
- `lib/core/dev/design_gallery/input_sections.dart` — 4 placeholders removed
- `lib/features/auth/presentation/pages/signup_page.dart` — 3 placeholders removed
- `lib/core/l10n/app_ar.arb` — `signup{Name,Email,Phone}Placeholder` removed (+ generated l10n)
- Tests: text / password / multiline / dropdown field tests

## Principles & patterns
- **Use the framework before building your own** — `labelText` gives animation, border gap and semantics for free — overkill to fight it when the design needs a label shape Material cannot draw
- **State → style resolver (`WidgetStateTextStyle`)** — color follows focus without a `StatefulWidget` — overkill for a style that never changes with state
- **Record + `switch` for priority rules** — `(enabled, hasError, focused)` makes the order explicit and exhaustive — overkill for a plain on / off choice
- **Change once in core** — one decoration change updates every field — needs every caller updated in the same commit (removed params)

## Tests
- Text field `label` group (9):
  - `should sit inside the field when it is empty` · `should float onto the border when focused` · `should stay on the border when the field has text` — the 3 positions of `auto` float
  - `should have no placeholder` — `hintText` is null
  - `should be secondary when idle` · `should be primary when focused` · `should be error when errorText is given` · `should stay error when focused with an error` · `should be secondary when disabled` — every branch of the color `switch`, incl. error winning over focus
- `should read the label once with the text field` — `find.bySemanticsLabel` matches the exact label, so a second copy (old `MergeSemantics`) fails it
- Password `should float the label onto the border when it has text` — password passes the label too
- Multiline `should rest the label on the first line when empty` — guards `alignLabelWithHint`
- Dropdown `should rest the label inside when value is null` · `should float the label onto the border when value is given` · `should be 52 high when value is null` (the bug found in half 1)
- Mutations (5/5 killed): focused color · error color · `always` float · no `alignLabelWithHint` · dropdown `null` child
- Not tested: the float animation itself (Material's) · disabled color for password / multiline / dropdown (same decoration code, tested once on the text field) · exact floating-label size (Material's 0.75 scale)

## Quiz
1. Why does the error color come from `hasError` and not from `WidgetState.error`?
2. What would the screen reader say if `MergeSemantics` + the label `Text` had stayed in `HikaFieldFrame`?
3. Why did the empty dropdown shrink to 28 high once the placeholder was gone, and how does `Text('')` fix it?
4. In the color `switch`, why is `(true, true, _)` placed before the focused case? What changes if you swap them?
5. When would building your own floating label (instead of `labelText`) be the right call?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Same as the task commit. -->

````diff
diff --git a/lib/core/dev/design_gallery/input_sections.dart b/lib/core/dev/design_gallery/input_sections.dart
index e638d75..ac223d0 100644
--- a/lib/core/dev/design_gallery/input_sections.dart
+++ b/lib/core/dev/design_gallery/input_sections.dart
@@ -9,7 +9,7 @@ import '../../widgets/hika_text_field.dart';
 import 'gallery_section.dart';
 
 /// Every field state from `M1-Inputs`: empty, filled, error, disabled, LTR with helper,
-/// password, multiline with counter (empty and error), dropdown (value, placeholder,
+/// password, multiline with counter (empty and error), dropdown (value, empty,
 /// disabled), search (empty, typed, disabled with a reason).
 /// Texts are the design's Arabic examples.
 class InputsSection extends StatefulWidget {
@@ -61,11 +61,7 @@ class _InputsSectionState extends State<InputsSection> {
       child: Column(
         crossAxisAlignment: CrossAxisAlignment.stretch,
         children: [
-          HikaTextField(
-            label: 'الاسم',
-            controller: _empty,
-            placeholder: 'أحمد محمد',
-          ),
+          HikaTextField(label: 'الاسم', controller: _empty),
           gap,
           HikaTextField(label: 'الاسم', controller: _filled),
           gap,
@@ -88,7 +84,6 @@ class _InputsSectionState extends State<InputsSection> {
           HikaTextField(
             label: 'رقم الهاتف',
             controller: _phone,
-            placeholder: '01012345678',
             ltr: true,
             keyboardType: TextInputType.phone,
             helperText: 'يتصل المندوب بهذا الرقم إذا لم يجد المكان',
@@ -104,7 +99,6 @@ class _InputsSectionState extends State<InputsSection> {
             label: 'وصف المكان وأقرب علامة مميزة',
             controller: _description,
             maxLength: 150,
-            placeholder: 'البيت المجاور لمسجد النور البوابة الخضراء',
           ),
           gap,
           HikaMultilineField(
@@ -118,7 +112,6 @@ class _InputsSectionState extends State<InputsSection> {
           HikaDropdownField(
             label: 'المنطقة أو القرية',
             value: _area,
-            placeholder: 'اختر المنطقة',
             onTap: () =>
                 setState(() => _area = _area == null ? 'سيدي سالم' : null),
           ),
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index 15b54e7..0226647 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -354,26 +354,14 @@
   "@signupNameLabel": {
     "description": "Signup name field label."
   },
-  "signupNamePlaceholder": "أحمد محمد",
-  "@signupNamePlaceholder": {
-    "description": "Signup name field example."
-  },
   "signupEmailLabel": "البريد الإلكتروني",
   "@signupEmailLabel": {
     "description": "Signup email field label."
   },
-  "signupEmailPlaceholder": "ahmed@gmail.com",
-  "@signupEmailPlaceholder": {
-    "description": "Signup email field example (shown LTR)."
-  },
   "signupPhoneLabel": "رقم الهاتف",
   "@signupPhoneLabel": {
     "description": "Signup phone field label."
   },
-  "signupPhonePlaceholder": "01012345678",
-  "@signupPhonePlaceholder": {
-    "description": "Signup phone field example (shown LTR)."
-  },
   "signupPasswordLabel": "كلمة المرور",
   "@signupPasswordLabel": {
     "description": "Signup password field label."
diff --git a/lib/core/widgets/hika_dropdown_field.dart b/lib/core/widgets/hika_dropdown_field.dart
index 81ac18e..fdf4a41 100644
--- a/lib/core/widgets/hika_dropdown_field.dart
+++ b/lib/core/widgets/hika_dropdown_field.dart
@@ -9,15 +9,15 @@ import 'hika_pressable.dart';
 /// A field that opens a picker (design `M1-Inputs`): the field look with a
 /// chevron at the end. The whole field is one button.
 ///
-/// It only shows [value] (or [placeholder] while [value] is null) and calls
-/// [onTap]. The caller opens the picker and passes the chosen value back.
+/// It only shows [value] and calls [onTap]. While [value] is null the [label]
+/// sits inside the field; with a value it floats onto the border. The caller
+/// opens the picker and passes the chosen value back.
 /// A null [onTap] disables it.
 class HikaDropdownField extends StatelessWidget {
   const HikaDropdownField({
     required this.label,
     required this.value,
     required this.onTap,
-    this.placeholder,
     this.errorText,
     super.key,
   });
@@ -25,7 +25,6 @@ class HikaDropdownField extends StatelessWidget {
   final String label;
   final String? value;
   final VoidCallback? onTap;
-  final String? placeholder;
   final String? errorText;
 
   static const _chevronSize = 20.0;
@@ -36,8 +35,6 @@ class HikaDropdownField extends StatelessWidget {
     final value = this.value;
 
     return HikaFieldFrame(
-      label: label,
-      enabled: enabled,
       errorText: errorText,
       helperText: null,
       field: HikaPressable(
@@ -46,9 +43,9 @@ class HikaDropdownField extends StatelessWidget {
           isEmpty: value == null,
           decoration: hikaFieldDecoration(
             context,
+            label: label,
             enabled: enabled,
             hasError: errorText != null,
-            placeholder: placeholder,
             top: hikaFieldVerticalPadding,
             bottom: hikaFieldVerticalPadding,
             end: HikaSpacing.sm,
@@ -63,14 +60,13 @@ class HikaDropdownField extends StatelessWidget {
               ),
             ),
           ).copyWith(enabled: enabled),
-          child: value == null
-              ? null
-              : Text(
-                  value,
-                  maxLines: 1,
-                  overflow: TextOverflow.ellipsis,
-                  style: hikaFieldTextStyle(context, enabled: enabled),
-                ),
+          // An empty line while there is no value keeps the field 52 high.
+          child: Text(
+            value ?? '',
+            maxLines: 1,
+            overflow: TextOverflow.ellipsis,
+            style: hikaFieldTextStyle(context, enabled: enabled),
+          ),
         ),
       ),
     );
diff --git a/lib/core/widgets/hika_field_parts.dart b/lib/core/widgets/hika_field_parts.dart
index 0116360..8af87ca 100644
--- a/lib/core/widgets/hika_field_parts.dart
+++ b/lib/core/widgets/hika_field_parts.dart
@@ -8,19 +8,16 @@ import 'hika_icon.dart';
 // Shared by HikaTextField, HikaPasswordField and HikaMultilineField (design `M1-Inputs`).
 // Screens use those fields, not these parts.
 
-/// Label above the [field], then the error (announced) or the helper under it.
+/// The [field] (its label sits inside it), then the error (announced) or the
+/// helper under it.
 class HikaFieldFrame extends StatelessWidget {
   const HikaFieldFrame({
-    required this.label,
-    required this.enabled,
     required this.errorText,
     required this.helperText,
     required this.field,
     super.key,
   });
 
-  final String label;
-  final bool enabled;
   final String? errorText;
   final String? helperText;
   final Widget field;
@@ -38,23 +35,7 @@ class HikaFieldFrame extends StatelessWidget {
       mainAxisSize: MainAxisSize.min,
       crossAxisAlignment: CrossAxisAlignment.stretch,
       children: [
-        // One node for the screen reader: "label, text field".
-        MergeSemantics(
-          child: Column(
-            mainAxisSize: MainAxisSize.min,
-            crossAxisAlignment: CrossAxisAlignment.stretch,
-            children: [
-              Text(
-                label,
-                style: styles.label.copyWith(
-                  color: enabled ? colors.textPrimary : colors.textSecondary,
-                ),
-              ),
-              const SizedBox(height: HikaSpacing.inline),
-              field,
-            ],
-          ),
-        ),
+        field,
         if (errorText != null) ...[
           const SizedBox(height: HikaSpacing.inline),
           Semantics(
@@ -103,20 +84,39 @@ TextStyle hikaFieldTextStyle(BuildContext context, {required bool enabled}) =>
       color: enabled ? context.colors.textPrimary : context.colors.textDisabled,
     );
 
-/// Borders, fill, placeholder and the disabled lock for every state.
+/// Borders, fill, the floating [label] and the disabled lock for every state.
+/// The label rests inside the empty field and floats onto the border when the
+/// field is focused or filled. There is no placeholder.
 /// [top] / [bottom] / [end] set the inner padding (start is 16, or the lock when disabled).
 InputDecoration hikaFieldDecoration(
   BuildContext context, {
+  required String label,
   required bool enabled,
   required bool hasError,
   required double top,
   required double bottom,
   double end = HikaSpacing.lg,
-  String? placeholder,
-  bool ltr = false,
   Widget? suffixIcon,
 }) {
   final colors = context.colors;
+  final body = context.textStyles.body;
+
+  // HikaFieldFrame draws the error, not the decoration, so WidgetState.error
+  // is never set: [hasError] decides the error color.
+  final labelStyle = WidgetStateTextStyle.resolveWith(
+    (states) => body.copyWith(
+      color: switch ((
+        enabled,
+        hasError,
+        states.contains(WidgetState.focused),
+      )) {
+        (false, _, _) => colors.textSecondary,
+        (true, true, _) => colors.errorFg,
+        (true, false, true) => colors.primary,
+        (true, false, false) => colors.textSecondary,
+      },
+    ),
+  );
 
   OutlineInputBorder border(Color color, {double width = 1}) =>
       OutlineInputBorder(
@@ -125,9 +125,10 @@ InputDecoration hikaFieldDecoration(
       );
 
   return InputDecoration(
-    hintText: placeholder,
-    hintStyle: context.textStyles.body.copyWith(color: colors.textSecondary),
-    hintTextDirection: ltr ? TextDirection.ltr : null,
+    labelText: label,
+    labelStyle: labelStyle,
+    floatingLabelStyle: labelStyle,
+    floatingLabelBehavior: FloatingLabelBehavior.auto,
     filled: true,
     fillColor: enabled ? colors.surface : colors.surfaceMuted,
     isDense: true,
diff --git a/lib/core/widgets/hika_multiline_field.dart b/lib/core/widgets/hika_multiline_field.dart
index 22c8d70..175a47b 100644
--- a/lib/core/widgets/hika_multiline_field.dart
+++ b/lib/core/widgets/hika_multiline_field.dart
@@ -16,7 +16,6 @@ class HikaMultilineField extends StatelessWidget {
     required this.label,
     required this.controller,
     required this.maxLength,
-    this.placeholder,
     this.helperText,
     this.errorText,
     this.onChanged,
@@ -26,7 +25,6 @@ class HikaMultilineField extends StatelessWidget {
   final String label;
   final TextEditingController controller;
   final int maxLength;
-  final String? placeholder;
   final String? helperText;
   final String? errorText;
   final ValueChanged<String>? onChanged;
@@ -44,8 +42,6 @@ class HikaMultilineField extends StatelessWidget {
     final l10n = AppLocalizations.of(context);
 
     return HikaFieldFrame(
-      label: label,
-      enabled: true,
       errorText: errorText,
       helperText: helperText,
       field: Stack(
@@ -64,13 +60,14 @@ class HikaMultilineField extends StatelessWidget {
             cursorWidth: 1.5,
             decoration: hikaFieldDecoration(
               context,
+              label: label,
               enabled: true,
               hasError: errorText != null,
-              placeholder: placeholder,
               top: _top,
               // Leaves room for the counter inside the border.
               bottom: _counterBottom + _counterHeight,
-            ),
+              // The resting label sits on the first line, not in the middle.
+            ).copyWith(alignLabelWithHint: true),
           ),
           PositionedDirectional(
             start: HikaSpacing.lg,
diff --git a/lib/core/widgets/hika_password_field.dart b/lib/core/widgets/hika_password_field.dart
index 9327452..df95465 100644
--- a/lib/core/widgets/hika_password_field.dart
+++ b/lib/core/widgets/hika_password_field.dart
@@ -65,8 +65,6 @@ class _HikaPasswordFieldState extends State<HikaPasswordField> {
     );
 
     return HikaFieldFrame(
-      label: widget.label,
-      enabled: true,
       errorText: widget.errorText,
       helperText: widget.helperText,
       field: TextField(
@@ -84,9 +82,9 @@ class _HikaPasswordFieldState extends State<HikaPasswordField> {
         cursorWidth: 1.5,
         decoration: hikaFieldDecoration(
           context,
+          label: widget.label,
           enabled: true,
           hasError: widget.errorText != null,
-          ltr: true,
           top: hikaFieldVerticalPadding,
           bottom: hikaFieldVerticalPadding,
           end: 0,
diff --git a/lib/core/widgets/hika_text_field.dart b/lib/core/widgets/hika_text_field.dart
index f789500..0c4ea12 100644
--- a/lib/core/widgets/hika_text_field.dart
+++ b/lib/core/widgets/hika_text_field.dart
@@ -5,7 +5,8 @@ import 'hika_field_parts.dart';
 
 /// The app's one-line text field (design `M1-Inputs`).
 ///
-/// The [label] is always shown above the field, and [placeholder] is a real example.
+/// The [label] sits inside the empty field and floats onto the border when the
+/// field is focused or filled. There is no placeholder.
 /// [errorText] turns the border red and shows the message under the field
 /// (announced by screen readers). Otherwise [helperText] is shown there.
 /// [ltr] is for email, phone and numbers inside the RTL layout.
@@ -15,7 +16,6 @@ class HikaTextField extends StatelessWidget {
   const HikaTextField({
     required this.label,
     required this.controller,
-    this.placeholder,
     this.helperText,
     this.errorText,
     this.enabled = true,
@@ -29,7 +29,6 @@ class HikaTextField extends StatelessWidget {
 
   final String label;
   final TextEditingController controller;
-  final String? placeholder;
   final String? helperText;
   final String? errorText;
   final bool enabled;
@@ -42,8 +41,6 @@ class HikaTextField extends StatelessWidget {
   @override
   Widget build(BuildContext context) {
     return HikaFieldFrame(
-      label: label,
-      enabled: enabled,
       errorText: errorText,
       helperText: helperText,
       field: TextField(
@@ -59,10 +56,9 @@ class HikaTextField extends StatelessWidget {
         cursorWidth: 1.5,
         decoration: hikaFieldDecoration(
           context,
+          label: label,
           enabled: enabled,
           hasError: errorText != null,
-          placeholder: placeholder,
-          ltr: ltr,
           top: hikaFieldVerticalPadding,
           bottom: hikaFieldVerticalPadding,
         ),
diff --git a/lib/features/auth/presentation/pages/signup_page.dart b/lib/features/auth/presentation/pages/signup_page.dart
index 4d183c0..51565a5 100644
--- a/lib/features/auth/presentation/pages/signup_page.dart
+++ b/lib/features/auth/presentation/pages/signup_page.dart
@@ -129,7 +129,6 @@ class _SignupPageState extends State<SignupPage> {
                       field: SignupField.firstName,
                       builder: (errorText) => HikaTextField(
                         label: l10n.signupNameLabel,
-                        placeholder: l10n.signupNamePlaceholder,
                         controller: _name,
                         errorText: errorText,
                         keyboardType: TextInputType.name,
@@ -142,7 +141,6 @@ class _SignupPageState extends State<SignupPage> {
                       field: SignupField.email,
                       builder: (errorText) => HikaTextField(
                         label: l10n.signupEmailLabel,
-                        placeholder: l10n.signupEmailPlaceholder,
                         controller: _email,
                         errorText: errorText,
                         ltr: true,
@@ -156,7 +154,6 @@ class _SignupPageState extends State<SignupPage> {
                       field: SignupField.phone,
                       builder: (errorText) => HikaTextField(
                         label: l10n.signupPhoneLabel,
-                        placeholder: l10n.signupPhonePlaceholder,
                         controller: _phone,
                         errorText: errorText,
                         ltr: true,
diff --git a/test/core/widgets/hika_dropdown_field_test.dart b/test/core/widgets/hika_dropdown_field_test.dart
index f087b3d..0d07c17 100644
--- a/test/core/widgets/hika_dropdown_field_test.dart
+++ b/test/core/widgets/hika_dropdown_field_test.dart
@@ -9,7 +9,6 @@ import 'package:hika_app/core/widgets/hika_icon.dart';
 void main() {
   const label = 'المنطقة أو القرية';
   const value = 'سيدي سالم';
-  const placeholder = 'اختر المنطقة';
 
   Future<void> pump(
     WidgetTester tester, {
@@ -30,7 +29,6 @@ void main() {
               HikaDropdownField(
                 label: label,
                 value: value,
-                placeholder: placeholder,
                 onTap: onTap,
                 errorText: errorText,
               ),
@@ -69,16 +67,48 @@ void main() {
       );
     });
 
-    testWidgets('should show placeholder when value is null', (tester) async {
+    testWidgets('should rest the label inside when value is null', (
+      tester,
+    ) async {
       // Arrange + Act
       await pump(tester, value: null, onTap: () {});
 
       // Assert
-      expect(find.text(placeholder), findsOneWidget);
       expect(
         tester.widget<InputDecorator>(find.byType(InputDecorator)).isEmpty,
         isTrue,
       );
+      expect(
+        tester.getCenter(find.text(label)).dy,
+        moreOrLessEquals(
+          tester.getCenter(find.byType(InputDecorator)).dy,
+          epsilon: 1,
+        ),
+      );
+    });
+
+    testWidgets('should float the label onto the border when value is given', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, onTap: () {});
+
+      // Assert
+      expect(
+        tester.getCenter(find.text(label)).dy,
+        moreOrLessEquals(
+          tester.getTopLeft(find.byType(InputDecorator)).dy,
+          epsilon: 1,
+        ),
+      );
+    });
+
+    testWidgets('should be 52 high when value is null', (tester) async {
+      // Arrange + Act
+      await pump(tester, value: null, onTap: () {});
+
+      // Assert
+      expect(tester.getSize(find.byType(InputDecorator)).height, 52);
     });
 
     testWidgets('should expose dropdown as one button with label and value', (
diff --git a/test/core/widgets/hika_multiline_field_test.dart b/test/core/widgets/hika_multiline_field_test.dart
index 453aeda..1418c5b 100644
--- a/test/core/widgets/hika_multiline_field_test.dart
+++ b/test/core/widgets/hika_multiline_field_test.dart
@@ -39,6 +39,19 @@ void main() {
       );
 
   group('HikaMultilineField', () {
+    testWidgets('should rest the label on the first line when empty', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester);
+
+      // Assert: inside the field, above its middle.
+      final field = tester.getRect(find.byType(TextField));
+      final labelY = tester.getCenter(find.text(label)).dy;
+      expect(labelY, greaterThan(field.top));
+      expect(labelY, lessThan(field.center.dy));
+    });
+
     testWidgets('should show 0/max when empty', (tester) async {
       // Arrange + Act
       await pump(tester);
diff --git a/test/core/widgets/hika_password_field_test.dart b/test/core/widgets/hika_password_field_test.dart
index 7016fb7..56e20c0 100644
--- a/test/core/widgets/hika_password_field_test.dart
+++ b/test/core/widgets/hika_password_field_test.dart
@@ -44,6 +44,22 @@ void main() {
   Finder toggle() => find.byType(HikaPressable);
 
   group('HikaPasswordField', () {
+    testWidgets('should float the label onto the border when it has text', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester);
+
+      // Assert
+      expect(
+        tester.getCenter(find.text(label)).dy,
+        moreOrLessEquals(
+          tester.getTopLeft(find.byType(TextField)).dy,
+          epsilon: 1,
+        ),
+      );
+    });
+
     testWidgets('should obscure text by default', (tester) async {
       // Arrange + Act
       await pump(tester);
diff --git a/test/core/widgets/hika_text_field_test.dart b/test/core/widgets/hika_text_field_test.dart
index 6e8dbed..ca1f8b0 100644
--- a/test/core/widgets/hika_text_field_test.dart
+++ b/test/core/widgets/hika_text_field_test.dart
@@ -1,4 +1,5 @@
 import 'package:flutter/material.dart';
+import 'package:flutter/rendering.dart';
 import 'package:flutter_test/flutter_test.dart';
 import 'package:hika_app/core/theme/hika_colors.dart';
 import 'package:hika_app/core/theme/hika_theme.dart';
@@ -49,16 +50,126 @@ void main() {
   InputDecoration decoration(WidgetTester tester) =>
       tester.widget<TextField>(find.byType(TextField)).decoration!;
 
+  double labelCenterY(WidgetTester tester) =>
+      tester.getCenter(find.text(label)).dy;
+
+  Color? labelColor(WidgetTester tester) =>
+      tester.renderObject<RenderParagraph>(find.text(label)).text.style?.color;
+
+  Future<void> focus(WidgetTester tester) async {
+    await tester.tap(find.byType(TextField));
+    await tester.pumpAndSettle();
+  }
+
   group('HikaTextField', () {
-    testWidgets('should show label above the field', (tester) async {
-      // Arrange + Act
-      await pump(tester, field());
+    group('label', () {
+      testWidgets('should sit inside the field when it is empty', (
+        tester,
+      ) async {
+        // Arrange + Act
+        await pump(tester, field());
 
-      // Assert
-      expect(
-        tester.getBottomLeft(find.text(label)).dy,
-        lessThanOrEqualTo(tester.getTopLeft(find.byType(TextField)).dy),
-      );
+        // Assert
+        expect(
+          labelCenterY(tester),
+          moreOrLessEquals(
+            tester.getCenter(find.byType(TextField)).dy,
+            epsilon: 1,
+          ),
+        );
+      });
+
+      testWidgets('should float onto the border when focused', (tester) async {
+        // Arrange
+        await pump(tester, field());
+
+        // Act
+        await focus(tester);
+
+        // Assert
+        expect(
+          labelCenterY(tester),
+          moreOrLessEquals(
+            tester.getTopLeft(find.byType(TextField)).dy,
+            epsilon: 1,
+          ),
+        );
+      });
+
+      testWidgets('should stay on the border when the field has text', (
+        tester,
+      ) async {
+        // Arrange
+        controller.text = '01012345678';
+
+        // Act
+        await pump(tester, field());
+
+        // Assert
+        expect(
+          labelCenterY(tester),
+          moreOrLessEquals(
+            tester.getTopLeft(find.byType(TextField)).dy,
+            epsilon: 1,
+          ),
+        );
+      });
+
+      testWidgets('should have no placeholder', (tester) async {
+        // Arrange + Act
+        await pump(tester, field());
+
+        // Assert
+        expect(decoration(tester).hintText, isNull);
+      });
+
+      testWidgets('should be secondary when idle', (tester) async {
+        // Arrange + Act
+        await pump(tester, field());
+
+        // Assert
+        expect(labelColor(tester), colors.textSecondary);
+      });
+
+      testWidgets('should be primary when focused', (tester) async {
+        // Arrange
+        await pump(tester, field());
+
+        // Act
+        await focus(tester);
+
+        // Assert
+        expect(labelColor(tester), colors.primary);
+      });
+
+      testWidgets('should be error when errorText is given', (tester) async {
+        // Arrange + Act
+        await pump(tester, field(errorText: error));
+
+        // Assert
+        expect(labelColor(tester), colors.errorFg);
+      });
+
+      testWidgets('should stay error when focused with an error', (
+        tester,
+      ) async {
+        // Arrange
+        await pump(tester, field(errorText: error));
+
+        // Act
+        await focus(tester);
+
+        // Assert
+        expect(labelColor(tester), colors.errorFg);
+      });
+
+      testWidgets('should be secondary when disabled', (tester) async {
+        // Arrange + Act
+        await pump(tester, field(enabled: false));
+
+        // Assert
+        expect(labelColor(tester), colors.textSecondary);
+      });
     });
 
     testWidgets('should be 52 high', (tester) async {
@@ -161,16 +272,18 @@ void main() {
       semantics.dispose();
     });
 
-    testWidgets('should read label with the text field', (tester) async {
+    testWidgets('should read the label once with the text field', (
+      tester,
+    ) async {
       // Arrange
       final semantics = tester.ensureSemantics();
 
       // Act
       await pump(tester, field());
 
-      // Assert
+      // Assert: the exact label, so a second copy would fail it.
       expect(
-        tester.getSemantics(find.byType(TextField)),
+        tester.getSemantics(find.bySemanticsLabel(label)),
         isSemantics(label: label, isTextField: true),
       );
       semantics.dispose();
````
