# design_system-04-06 — HikaPasswordField + HikaMultilineField

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Sign up / login need a password field with show / hide.
- The address form needs a multiline description with a live `n/150` counter inside the border.
- Both must look and behave like `HikaTextField` (label, error, helper, borders).

## Assumptions
- Password: always LTR, `visiblePassword` keyboard, no suggestions or autocorrect. No disabled state (the design doesn't show one).
- Multiline: at least 2 lines (≥ 80 high), grows up to 5 lines and then scrolls (the design shows only 2 rows, so 5 is our choice).
- The counter counts characters the way the user sees them (`characters.length`), the same way `LengthLimitingTextInputFormatter` counts, so the counter and the limit never disagree.
- The counter is formatted with plain `'$n'` (Western digits), passed as `String` to the ARB, so the locale can't switch it to Arabic-Indic digits.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Shared parts in `hika_field_parts.dart` (`HikaFieldFrame`, `hikaFieldDecoration`, `hikaFieldTextStyle`, `hikaFieldVerticalPadding`) | copy the frame into each field / one field with many modes | 3 fields share the label, message line and borders. One place to fix | One more file. Screens shouldn't use the parts directly (said in the doc comment) |
| Spacing token `HikaSpacing.inline = 6` (separate refactor commit) | private consts per file | Your decision (a): the 6 px gap is a design rule used by 3+ widgets | A token off the 4 scale |
| Password show / hide = local `setState` | Bloc / `ValueNotifier` | Pure UI state, no business meaning | none |
| Eye button = `HikaPressable` 48 inside `suffixIcon` | Material `IconButton` | Same press behavior and semantics as all our buttons | none |
| Counter in a `Stack` over the field + extra bottom padding | `InputDecoration.counter` | The design puts the counter **inside** the border. Material draws it under the border | Two values (padding + position) must agree |
| `TextAlignVertical.top` | default (center) | Found by a test: centered text slid 5 px into the counter's row | none |
| `LengthLimitingTextInputFormatter` | `TextField.maxLength` | `maxLength` adds Material's own counter, which we'd have to hide | none |
| `ListenableBuilder` on the controller | `onChanged` + `setState` | It also updates when the text is set from code (e.g. a saved address) | none |

## Thinking steps
1. Two new fields + the 05 field = 3 users → extract the shared frame and decoration first (05 tests stay green = safe refactor).
2. Password: what changes vs 05? Obscure, toggle, LTR, no suggestions.
3. Multiline: the counter inside the border isn't a Material feature → a `Stack` + reserved padding.
4. A layout test (counter below the text) failed → measure the real rects → the text was centered → align it to the top.

## Files
- `lib/core/theme/hika_spacing.dart` — `inline` token (refactor commit before this task).
- `lib/core/widgets/hika_field_parts.dart` — shared frame, decoration, text style, padding.
- `lib/core/widgets/hika_text_field.dart` — now built from the parts (same behavior, same 17 tests).
- `lib/core/widgets/hika_password_field.dart` / `hika_multiline_field.dart` — the new fields.
- `lib/core/l10n/app_ar.arb` + `generated/*` — `passwordShow`, `passwordHide`, `fieldCounter`.
- `lib/core/dev/design_gallery/input_sections.dart` — password + 2 multiline samples.
- `test/core/widgets/hika_password_field_test.dart` (10) / `hika_multiline_field_test.dart` (8).

## Principles & patterns
- **Refactor under green tests** — move code, run the old tests, and only then add the new things.
- **Extract on the 3rd use** — the frame was private in 05 (1 user) and became shared now.
- **Overlay with reserved space** — a `Stack` plus padding that leaves room for the overlay. Overkill when the widget already has a slot for it (then use the slot).

## Tests
- Password: hidden by default, toggles both ways, the label switches show ↔ hide, the icon switches, the toggle has a 48 area, the field stays 52, LTR + no suggestions, error shown.
- Multiline: `0/max`, the counter updates when typing **and** from code, input stops at max, ≥ 80 high, the counter is inside the border, the counter is below the text, error shown.
- Checked by 11 mutations: each failed a test. One mutation first broke the compile, so it was redone to really test the counter listener (3 tests caught it).
- Not tested: the 5-line cap (scroll behavior), the counter's font weight.

## Quiz
1. Why are the shared parts in their own file and not private inside `hika_text_field.dart`?
2. Why does the counter count with `characters.length` and not `text.length`?
3. Why `ListenableBuilder` and not `onChanged` to update the counter?
4. Why `LengthLimitingTextInputFormatter` instead of `maxLength`?
5. What did the failing "counter below the text" test reveal, and how did we find the cause?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Same as the task commit. The HikaSpacing.inline token is in the refactor commit before it (c4cd5b1). -->

````diff
diff --git a/lib/core/dev/design_gallery/input_sections.dart b/lib/core/dev/design_gallery/input_sections.dart
index 1db8fdc..4eb725a 100644
--- a/lib/core/dev/design_gallery/input_sections.dart
+++ b/lib/core/dev/design_gallery/input_sections.dart
@@ -1,10 +1,13 @@
 import 'package:flutter/material.dart';
 
 import '../../theme/hika_spacing.dart';
+import '../../widgets/hika_multiline_field.dart';
+import '../../widgets/hika_password_field.dart';
 import '../../widgets/hika_text_field.dart';
 import 'gallery_section.dart';
 
-/// Every field state from `M1-Inputs`: empty, filled, error, disabled, LTR with helper.
+/// Every field state from `M1-Inputs`: empty, filled, error, disabled, LTR with helper,
+/// password, multiline with counter (empty and error).
 /// Texts are the design's Arabic examples.
 class InputsSection extends StatefulWidget {
   const InputsSection({super.key});
@@ -19,10 +22,22 @@ class _InputsSectionState extends State<InputsSection> {
   final _error = TextEditingController(text: '0101234');
   final _disabled = TextEditingController(text: 'ahmed@gmail.com');
   final _phone = TextEditingController();
+  final _password = TextEditingController(text: 'hika2026');
+  final _description = TextEditingController();
+  final _descriptionError = TextEditingController();
 
   @override
   void dispose() {
-    for (final c in [_empty, _filled, _error, _disabled, _phone]) {
+    for (final c in [
+      _empty,
+      _filled,
+      _error,
+      _disabled,
+      _phone,
+      _password,
+      _description,
+      _descriptionError,
+    ]) {
       c.dispose();
     }
     super.dispose();
@@ -68,6 +83,26 @@ class _InputsSectionState extends State<InputsSection> {
             keyboardType: TextInputType.phone,
             helperText: 'يتصل المندوب بهذا الرقم إذا لم يجد المكان',
           ),
+          gap,
+          HikaPasswordField(
+            label: 'كلمة المرور',
+            controller: _password,
+            helperText: '8 حروف على الأقل',
+          ),
+          gap,
+          HikaMultilineField(
+            label: 'وصف المكان وأقرب علامة مميزة',
+            controller: _description,
+            maxLength: 150,
+            placeholder: 'البيت المجاور لمسجد النور، البوابة الخضراء',
+          ),
+          gap,
+          HikaMultilineField(
+            label: 'وصف المكان',
+            controller: _descriptionError,
+            maxLength: 150,
+            errorText: 'الوصف مطلوب ليصل المندوب إلى البيت',
+          ),
         ],
       ),
     );
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index 5ab0799..29b1e3b 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -61,5 +61,27 @@
         "example": "220 ج.م"
       }
     }
+  },
+  "passwordShow": "إظهار كلمة المرور",
+  "@passwordShow": {
+    "description": "Screen-reader label of the eye button while the password is hidden."
+  },
+  "passwordHide": "إخفاء كلمة المرور",
+  "@passwordHide": {
+    "description": "Screen-reader label of the eye button while the password is shown."
+  },
+  "fieldCounter": "{count}/{max}",
+  "@fieldCounter": {
+    "description": "Character counter inside a multiline field, e.g. 0/150. Both numbers are pre-formatted with Western digits.",
+    "placeholders": {
+      "count": {
+        "type": "String",
+        "example": "0"
+      },
+      "max": {
+        "type": "String",
+        "example": "150"
+      }
+    }
   }
 }
diff --git a/lib/core/widgets/hika_field_parts.dart b/lib/core/widgets/hika_field_parts.dart
new file mode 100644
index 0000000..0116360
--- /dev/null
+++ b/lib/core/widgets/hika_field_parts.dart
@@ -0,0 +1,165 @@
+import 'package:flutter/material.dart';
+
+import '../theme/hika_radii.dart';
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import 'hika_icon.dart';
+
+// Shared by HikaTextField, HikaPasswordField and HikaMultilineField (design `M1-Inputs`).
+// Screens use those fields, not these parts.
+
+/// Label above the [field], then the error (announced) or the helper under it.
+class HikaFieldFrame extends StatelessWidget {
+  const HikaFieldFrame({
+    required this.label,
+    required this.enabled,
+    required this.errorText,
+    required this.helperText,
+    required this.field,
+    super.key,
+  });
+
+  final String label;
+  final bool enabled;
+  final String? errorText;
+  final String? helperText;
+  final Widget field;
+
+  static const _errorIconSize = 16.0;
+
+  @override
+  Widget build(BuildContext context) {
+    final colors = context.colors;
+    final styles = context.textStyles;
+    final errorText = this.errorText;
+    final helperText = this.helperText;
+
+    return Column(
+      mainAxisSize: MainAxisSize.min,
+      crossAxisAlignment: CrossAxisAlignment.stretch,
+      children: [
+        // One node for the screen reader: "label, text field".
+        MergeSemantics(
+          child: Column(
+            mainAxisSize: MainAxisSize.min,
+            crossAxisAlignment: CrossAxisAlignment.stretch,
+            children: [
+              Text(
+                label,
+                style: styles.label.copyWith(
+                  color: enabled ? colors.textPrimary : colors.textSecondary,
+                ),
+              ),
+              const SizedBox(height: HikaSpacing.inline),
+              field,
+            ],
+          ),
+        ),
+        if (errorText != null) ...[
+          const SizedBox(height: HikaSpacing.inline),
+          Semantics(
+            liveRegion: true,
+            child: Row(
+              crossAxisAlignment: CrossAxisAlignment.start,
+              children: [
+                Padding(
+                  // Centers the 16 icon on the first 20-high caption line.
+                  padding: const EdgeInsets.only(top: 2),
+                  child: HikaIcon(
+                    HikaIcons.error,
+                    size: _errorIconSize,
+                    color: colors.errorFg,
+                  ),
+                ),
+                const SizedBox(width: HikaSpacing.inline),
+                Expanded(
+                  child: Text(
+                    errorText,
+                    style: styles.caption.copyWith(color: colors.errorFg),
+                  ),
+                ),
+              ],
+            ),
+          ),
+        ] else if (helperText != null) ...[
+          const SizedBox(height: HikaSpacing.inline),
+          Text(
+            helperText,
+            style: styles.caption.copyWith(color: colors.textSecondary),
+          ),
+        ],
+      ],
+    );
+  }
+}
+
+/// Top and bottom padding of a one-line field: (52 field − 24 line height) / 2.
+/// The field is 52 at the normal font size, and it grows with larger fonts.
+const hikaFieldVerticalPadding = 14.0;
+
+/// Typed text: `body`, dimmed when disabled.
+TextStyle hikaFieldTextStyle(BuildContext context, {required bool enabled}) =>
+    context.textStyles.body.copyWith(
+      color: enabled ? context.colors.textPrimary : context.colors.textDisabled,
+    );
+
+/// Borders, fill, placeholder and the disabled lock for every state.
+/// [top] / [bottom] / [end] set the inner padding (start is 16, or the lock when disabled).
+InputDecoration hikaFieldDecoration(
+  BuildContext context, {
+  required bool enabled,
+  required bool hasError,
+  required double top,
+  required double bottom,
+  double end = HikaSpacing.lg,
+  String? placeholder,
+  bool ltr = false,
+  Widget? suffixIcon,
+}) {
+  final colors = context.colors;
+
+  OutlineInputBorder border(Color color, {double width = 1}) =>
+      OutlineInputBorder(
+        borderRadius: BorderRadius.circular(HikaRadii.md),
+        borderSide: BorderSide(color: color, width: width),
+      );
+
+  return InputDecoration(
+    hintText: placeholder,
+    hintStyle: context.textStyles.body.copyWith(color: colors.textSecondary),
+    hintTextDirection: ltr ? TextDirection.ltr : null,
+    filled: true,
+    fillColor: enabled ? colors.surface : colors.surfaceMuted,
+    isDense: true,
+    contentPadding: EdgeInsetsDirectional.only(
+      start: enabled ? HikaSpacing.lg : 0,
+      end: end,
+      top: top,
+      bottom: bottom,
+    ),
+    prefixIcon: enabled
+        ? null
+        : Padding(
+            padding: const EdgeInsetsDirectional.only(
+              start: HikaSpacing.lg,
+              end: HikaSpacing.sm,
+            ),
+            child: HikaIcon(
+              HikaIcons.lock,
+              size: 18,
+              color: colors.textDisabled,
+            ),
+          ),
+    prefixIconConstraints: const BoxConstraints(),
+    suffixIcon: suffixIcon,
+    suffixIconConstraints: const BoxConstraints(),
+    enabledBorder: hasError
+        ? border(colors.errorFg, width: 1.5)
+        : border(colors.borderInput),
+    focusedBorder: border(
+      hasError ? colors.errorFg : colors.primary,
+      width: 1.5,
+    ),
+    disabledBorder: border(colors.border),
+  );
+}
diff --git a/lib/core/widgets/hika_multiline_field.dart b/lib/core/widgets/hika_multiline_field.dart
new file mode 100644
index 0000000..511e4e3
--- /dev/null
+++ b/lib/core/widgets/hika_multiline_field.dart
@@ -0,0 +1,97 @@
+import 'package:flutter/material.dart';
+import 'package:flutter/services.dart';
+
+import '../l10n/generated/app_localizations.dart';
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import 'hika_field_parts.dart';
+
+/// A multiline field with a live `count/max` counter inside its border
+/// (design `M1-Inputs`). At least 2 lines (≥ 80 high), it grows up to 5 lines, then scrolls.
+/// Input stops at [maxLength] characters.
+///
+/// The caller owns [controller] and disposes it.
+class HikaMultilineField extends StatelessWidget {
+  const HikaMultilineField({
+    required this.label,
+    required this.controller,
+    required this.maxLength,
+    this.placeholder,
+    this.helperText,
+    this.errorText,
+    this.onChanged,
+    super.key,
+  });
+
+  final String label;
+  final TextEditingController controller;
+  final int maxLength;
+  final String? placeholder;
+  final String? helperText;
+  final String? errorText;
+  final ValueChanged<String>? onChanged;
+
+  static const _minLines = 2;
+  static const _maxLines = 5;
+  static const _top = 14.0;
+  // The counter's row (16) sits on the design's 8 bottom padding.
+  static const _counterBottom = HikaSpacing.sm;
+  static const _counterHeight = 16.0;
+
+  @override
+  Widget build(BuildContext context) {
+    final colors = context.colors;
+    final l10n = AppLocalizations.of(context);
+
+    return HikaFieldFrame(
+      label: label,
+      enabled: true,
+      errorText: errorText,
+      helperText: helperText,
+      field: Stack(
+        children: [
+          TextField(
+            controller: controller,
+            minLines: _minLines,
+            // Default centers the text and pushes it into the counter's row.
+            textAlignVertical: TextAlignVertical.top,
+            maxLines: _maxLines,
+            keyboardType: TextInputType.multiline,
+            inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
+            onChanged: onChanged,
+            style: hikaFieldTextStyle(context, enabled: true),
+            cursorColor: colors.primary,
+            cursorWidth: 1.5,
+            decoration: hikaFieldDecoration(
+              context,
+              enabled: true,
+              hasError: errorText != null,
+              placeholder: placeholder,
+              top: _top,
+              // Leaves room for the counter inside the border.
+              bottom: _counterBottom + _counterHeight,
+            ),
+          ),
+          PositionedDirectional(
+            start: HikaSpacing.lg,
+            bottom: _counterBottom,
+            child: ListenableBuilder(
+              listenable: controller,
+              builder: (context, _) => Text(
+                l10n.fieldCounter(
+                  '${controller.text.characters.length}',
+                  '$maxLength',
+                ),
+                textDirection: TextDirection.ltr,
+                style: context.textStyles.micro.copyWith(
+                  fontWeight: FontWeight.w400,
+                  color: colors.textSecondary,
+                ),
+              ),
+            ),
+          ),
+        ],
+      ),
+    );
+  }
+}
diff --git a/lib/core/widgets/hika_password_field.dart b/lib/core/widgets/hika_password_field.dart
new file mode 100644
index 0000000..9327452
--- /dev/null
+++ b/lib/core/widgets/hika_password_field.dart
@@ -0,0 +1,98 @@
+import 'package:flutter/material.dart';
+
+import '../l10n/generated/app_localizations.dart';
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import 'hika_field_parts.dart';
+import 'hika_icon.dart';
+import 'hika_pressable.dart';
+
+/// A password field (design `M1-Inputs`): hidden by default, with an eye button
+/// (48 touch) on the end side that shows or hides it. The text is always LTR.
+///
+/// The caller owns [controller] and disposes it.
+class HikaPasswordField extends StatefulWidget {
+  const HikaPasswordField({
+    required this.label,
+    required this.controller,
+    this.helperText,
+    this.errorText,
+    this.textInputAction,
+    this.autofillHints,
+    this.onChanged,
+    super.key,
+  });
+
+  final String label;
+  final TextEditingController controller;
+  final String? helperText;
+  final String? errorText;
+  final TextInputAction? textInputAction;
+  final Iterable<String>? autofillHints;
+  final ValueChanged<String>? onChanged;
+
+  @override
+  State<HikaPasswordField> createState() => _HikaPasswordFieldState();
+}
+
+class _HikaPasswordFieldState extends State<HikaPasswordField> {
+  bool _obscured = true;
+
+  static const _eyeSize = 22.0;
+
+  @override
+  Widget build(BuildContext context) {
+    final l10n = AppLocalizations.of(context);
+    final colors = context.colors;
+
+    final toggle = Padding(
+      // The design's 2 px between the eye's touch area and the border.
+      padding: const EdgeInsetsDirectional.only(end: 2),
+      child: HikaPressable(
+        onTap: () => setState(() => _obscured = !_obscured),
+        semanticLabel: _obscured ? l10n.passwordShow : l10n.passwordHide,
+        builder: (context, _) => SizedBox.square(
+          dimension: HikaSpacing.minTouchTarget,
+          child: Center(
+            child: HikaIcon(
+              _obscured ? HikaIcons.eye : HikaIcons.eyeOff,
+              size: _eyeSize,
+              color: _obscured ? colors.textSecondary : colors.textPrimary,
+            ),
+          ),
+        ),
+      ),
+    );
+
+    return HikaFieldFrame(
+      label: widget.label,
+      enabled: true,
+      errorText: widget.errorText,
+      helperText: widget.helperText,
+      field: TextField(
+        controller: widget.controller,
+        obscureText: _obscured,
+        keyboardType: TextInputType.visiblePassword,
+        autocorrect: false,
+        enableSuggestions: false,
+        textInputAction: widget.textInputAction,
+        autofillHints: widget.autofillHints,
+        onChanged: widget.onChanged,
+        textDirection: TextDirection.ltr,
+        style: hikaFieldTextStyle(context, enabled: true),
+        cursorColor: colors.primary,
+        cursorWidth: 1.5,
+        decoration: hikaFieldDecoration(
+          context,
+          enabled: true,
+          hasError: widget.errorText != null,
+          ltr: true,
+          top: hikaFieldVerticalPadding,
+          bottom: hikaFieldVerticalPadding,
+          end: 0,
+          suffixIcon: toggle,
+        ),
+      ),
+    );
+  }
+}
diff --git a/lib/core/widgets/hika_text_field.dart b/lib/core/widgets/hika_text_field.dart
index a0bbe8a..f789500 100644
--- a/lib/core/widgets/hika_text_field.dart
+++ b/lib/core/widgets/hika_text_field.dart
@@ -1,9 +1,7 @@
 import 'package:flutter/material.dart';
 
-import '../theme/hika_radii.dart';
-import '../theme/hika_spacing.dart';
 import '../theme/theme_context.dart';
-import 'hika_icon.dart';
+import 'hika_field_parts.dart';
 
 /// The app's one-line text field (design `M1-Inputs`).
 ///
@@ -41,132 +39,34 @@ class HikaTextField extends StatelessWidget {
   final Iterable<String>? autofillHints;
   final ValueChanged<String>? onChanged;
 
-  // (52 field − 24 line height) / 2.
-  static const _verticalPadding = 14.0;
-  static const _lockSize = 18.0;
-  static const _errorIconSize = 16.0;
-
   @override
   Widget build(BuildContext context) {
-    final colors = context.colors;
-    final styles = context.textStyles;
-    final errorText = this.errorText;
-    final helperText = this.helperText;
-    final hasError = errorText != null;
-
-    OutlineInputBorder border(Color color, {double width = 1}) =>
-        OutlineInputBorder(
-          borderRadius: BorderRadius.circular(HikaRadii.md),
-          borderSide: BorderSide(color: color, width: width),
-        );
-
-    final field = TextField(
-      controller: controller,
+    return HikaFieldFrame(
+      label: label,
       enabled: enabled,
-      keyboardType: keyboardType,
-      textInputAction: textInputAction,
-      autofillHints: autofillHints,
-      onChanged: onChanged,
-      textDirection: ltr ? TextDirection.ltr : null,
-      style: styles.body.copyWith(
-        color: enabled ? colors.textPrimary : colors.textDisabled,
-      ),
-      cursorColor: colors.primary,
-      cursorWidth: 1.5,
-      decoration: InputDecoration(
-        hintText: placeholder,
-        hintStyle: styles.body.copyWith(color: colors.textSecondary),
-        hintTextDirection: ltr ? TextDirection.ltr : null,
-        filled: true,
-        fillColor: enabled ? colors.surface : colors.surfaceMuted,
-        isDense: true,
-        contentPadding: EdgeInsetsDirectional.only(
-          start: enabled ? HikaSpacing.lg : 0,
-          end: HikaSpacing.lg,
-          // 52 high at the normal font size, and it grows with larger fonts.
-          top: _verticalPadding,
-          bottom: _verticalPadding,
+      errorText: errorText,
+      helperText: helperText,
+      field: TextField(
+        controller: controller,
+        enabled: enabled,
+        keyboardType: keyboardType,
+        textInputAction: textInputAction,
+        autofillHints: autofillHints,
+        onChanged: onChanged,
+        textDirection: ltr ? TextDirection.ltr : null,
+        style: hikaFieldTextStyle(context, enabled: enabled),
+        cursorColor: context.colors.primary,
+        cursorWidth: 1.5,
+        decoration: hikaFieldDecoration(
+          context,
+          enabled: enabled,
+          hasError: errorText != null,
+          placeholder: placeholder,
+          ltr: ltr,
+          top: hikaFieldVerticalPadding,
+          bottom: hikaFieldVerticalPadding,
         ),
-        prefixIcon: enabled
-            ? null
-            : Padding(
-                padding: const EdgeInsetsDirectional.only(
-                  start: HikaSpacing.lg,
-                  end: HikaSpacing.sm,
-                ),
-                child: HikaIcon(
-                  HikaIcons.lock,
-                  size: _lockSize,
-                  color: colors.textDisabled,
-                ),
-              ),
-        prefixIconConstraints: const BoxConstraints(),
-        enabledBorder: hasError
-            ? border(colors.errorFg, width: 1.5)
-            : border(colors.borderInput),
-        focusedBorder: border(
-          hasError ? colors.errorFg : colors.primary,
-          width: 1.5,
-        ),
-        disabledBorder: border(colors.border),
       ),
     );
-
-    return Column(
-      mainAxisSize: MainAxisSize.min,
-      crossAxisAlignment: CrossAxisAlignment.stretch,
-      children: [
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
-        if (hasError) ...[
-          const SizedBox(height: HikaSpacing.inline),
-          Semantics(
-            liveRegion: true,
-            child: Row(
-              crossAxisAlignment: CrossAxisAlignment.start,
-              children: [
-                Padding(
-                  // Centers the 16 icon on the first 20-high caption line.
-                  padding: const EdgeInsets.only(top: 2),
-                  child: HikaIcon(
-                    HikaIcons.error,
-                    size: _errorIconSize,
-                    color: colors.errorFg,
-                  ),
-                ),
-                const SizedBox(width: HikaSpacing.inline),
-                Expanded(
-                  child: Text(
-                    errorText,
-                    style: styles.caption.copyWith(color: colors.errorFg),
-                  ),
-                ),
-              ],
-            ),
-          ),
-        ] else if (helperText != null) ...[
-          const SizedBox(height: HikaSpacing.inline),
-          Text(
-            helperText,
-            style: styles.caption.copyWith(color: colors.textSecondary),
-          ),
-        ],
-      ],
-    );
   }
 }
diff --git a/test/core/widgets/hika_multiline_field_test.dart b/test/core/widgets/hika_multiline_field_test.dart
new file mode 100644
index 0000000..0734851
--- /dev/null
+++ b/test/core/widgets/hika_multiline_field_test.dart
@@ -0,0 +1,137 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_multiline_field.dart';
+
+void main() {
+  const label = 'وصف المكان';
+  const maxLength = 10;
+
+  late TextEditingController controller;
+
+  setUp(() => controller = TextEditingController());
+  tearDown(() => controller.dispose());
+
+  Future<void> pump(WidgetTester tester, {String? errorText}) =>
+      tester.pumpWidget(
+        MaterialApp(
+          theme: HikaTheme.light(),
+          locale: const Locale('ar'),
+          localizationsDelegates: AppLocalizations.localizationsDelegates,
+          supportedLocales: AppLocalizations.supportedLocales,
+          home: Scaffold(
+            body: Padding(
+              padding: const EdgeInsets.all(16),
+              child: Column(
+                children: [
+                  HikaMultilineField(
+                    label: label,
+                    controller: controller,
+                    maxLength: maxLength,
+                    errorText: errorText,
+                  ),
+                ],
+              ),
+            ),
+          ),
+        ),
+      );
+
+  group('HikaMultilineField', () {
+    testWidgets('should show 0/max when empty', (tester) async {
+      // Arrange + Act
+      await pump(tester);
+
+      // Assert
+      expect(find.text('0/$maxLength'), findsOneWidget);
+    });
+
+    testWidgets('should update counter when text changes', (tester) async {
+      // Arrange
+      await pump(tester);
+
+      // Act
+      await tester.enterText(find.byType(TextField), 'بيت');
+      await tester.pump();
+
+      // Assert
+      expect(find.text('3/$maxLength'), findsOneWidget);
+    });
+
+    testWidgets('should update counter when text is set from code', (
+      tester,
+    ) async {
+      // Arrange
+      await pump(tester);
+
+      // Act
+      controller.text = 'مسجد';
+      await tester.pump();
+
+      // Assert
+      expect(find.text('4/$maxLength'), findsOneWidget);
+    });
+
+    testWidgets('should stop input at max length', (tester) async {
+      // Arrange
+      await pump(tester);
+
+      // Act
+      await tester.enterText(find.byType(TextField), 'البوابة الخضراء');
+
+      // Assert
+      expect(controller.text.length, maxLength);
+    });
+
+    testWidgets('should be at least 80 high', (tester) async {
+      // Arrange + Act
+      await pump(tester);
+
+      // Assert
+      expect(
+        tester.getSize(find.byType(TextField)).height,
+        greaterThanOrEqualTo(80),
+      );
+    });
+
+    testWidgets('should keep the counter inside the field border', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester);
+
+      // Assert
+      final field = tester.getRect(find.byType(TextField));
+      final counter = tester.getRect(find.text('0/$maxLength'));
+      expect(field.contains(counter.bottomLeft), isTrue);
+    });
+
+    testWidgets('should keep the counter below the typed lines', (
+      tester,
+    ) async {
+      // Arrange
+      await pump(tester);
+
+      // Act
+      await tester.enterText(find.byType(TextField), 'بيت\nبيت');
+      await tester.pump();
+
+      // Assert
+      final counterTop = tester.getTopLeft(find.text('7/$maxLength')).dy;
+      final textBottom = tester.getBottomLeft(find.byType(EditableText)).dy;
+      expect(counterTop, greaterThanOrEqualTo(textBottom));
+    });
+
+    testWidgets(
+      'should show the error under the field when errorText is given',
+      (tester) async {
+        // Arrange + Act
+        await pump(tester, errorText: 'الوصف مطلوب');
+
+        // Assert
+        expect(find.text('الوصف مطلوب'), findsOneWidget);
+      },
+    );
+  });
+}
diff --git a/test/core/widgets/hika_password_field_test.dart b/test/core/widgets/hika_password_field_test.dart
new file mode 100644
index 0000000..7016fb7
--- /dev/null
+++ b/test/core/widgets/hika_password_field_test.dart
@@ -0,0 +1,171 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_icon.dart';
+import 'package:hika_app/core/widgets/hika_password_field.dart';
+import 'package:hika_app/core/widgets/hika_pressable.dart';
+
+void main() {
+  const label = 'كلمة المرور';
+
+  late TextEditingController controller;
+
+  setUp(() => controller = TextEditingController(text: 'hika2026'));
+  tearDown(() => controller.dispose());
+
+  Future<void> pump(WidgetTester tester, {String? errorText}) =>
+      tester.pumpWidget(
+        MaterialApp(
+          theme: HikaTheme.light(),
+          locale: const Locale('ar'),
+          localizationsDelegates: AppLocalizations.localizationsDelegates,
+          supportedLocales: AppLocalizations.supportedLocales,
+          home: Scaffold(
+            body: Padding(
+              padding: const EdgeInsets.all(16),
+              child: Column(
+                children: [
+                  HikaPasswordField(
+                    label: label,
+                    controller: controller,
+                    errorText: errorText,
+                  ),
+                ],
+              ),
+            ),
+          ),
+        ),
+      );
+
+  TextField textField(WidgetTester tester) =>
+      tester.widget<TextField>(find.byType(TextField));
+
+  Finder toggle() => find.byType(HikaPressable);
+
+  group('HikaPasswordField', () {
+    testWidgets('should obscure text by default', (tester) async {
+      // Arrange + Act
+      await pump(tester);
+
+      // Assert
+      expect(textField(tester).obscureText, isTrue);
+    });
+
+    testWidgets('should show text when toggle is tapped', (tester) async {
+      // Arrange
+      await pump(tester);
+
+      // Act
+      await tester.tap(toggle());
+      await tester.pump();
+
+      // Assert
+      expect(textField(tester).obscureText, isFalse);
+    });
+
+    testWidgets('should hide text again when toggle is tapped twice', (
+      tester,
+    ) async {
+      // Arrange
+      await pump(tester);
+
+      // Act
+      await tester.tap(toggle());
+      await tester.pump();
+      await tester.tap(toggle());
+      await tester.pump();
+
+      // Assert
+      expect(textField(tester).obscureText, isTrue);
+    });
+
+    testWidgets('should label toggle as show when text is hidden', (
+      tester,
+    ) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pump(tester);
+
+      // Assert
+      expect(find.bySemanticsLabel('إظهار كلمة المرور'), findsOneWidget);
+      semantics.dispose();
+    });
+
+    testWidgets('should switch toggle label to hide when text is shown', (
+      tester,
+    ) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+      await pump(tester);
+
+      // Act
+      await tester.tap(toggle());
+      await tester.pump();
+
+      // Assert
+      expect(find.bySemanticsLabel('إخفاء كلمة المرور'), findsOneWidget);
+      semantics.dispose();
+    });
+
+    testWidgets('should switch the icon to eye-off when text is shown', (
+      tester,
+    ) async {
+      // Arrange
+      await pump(tester);
+
+      // Act
+      await tester.tap(toggle());
+      await tester.pump();
+
+      // Assert
+      expect(
+        tester.widget<HikaIcon>(find.byType(HikaIcon)).icon,
+        HikaIcons.eyeOff,
+      );
+    });
+
+    testWidgets('should give the toggle a 48 touch area', (tester) async {
+      // Arrange + Act
+      await pump(tester);
+
+      // Assert
+      expect(tester.getSize(toggle()), const Size.square(48));
+    });
+
+    testWidgets('should keep the toggle inside the 52 field', (tester) async {
+      // Arrange + Act
+      await pump(tester);
+
+      // Assert
+      expect(tester.getSize(find.byType(TextField)).height, 52);
+    });
+
+    testWidgets('should keep text LTR and turn off suggestions', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester);
+
+      // Assert
+      final field = textField(tester);
+      expect(
+        (field.textDirection, field.enableSuggestions, field.autocorrect),
+        (TextDirection.ltr, false, false),
+      );
+    });
+
+    testWidgets(
+      'should show the error under the field when errorText is given',
+      (tester) async {
+        // Arrange + Act
+        await pump(tester, errorText: 'كلمة المرور قصيرة');
+
+        // Assert
+        expect(find.text('كلمة المرور قصيرة'), findsOneWidget);
+      },
+    );
+  });
+}
````
