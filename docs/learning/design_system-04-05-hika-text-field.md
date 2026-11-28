# design_system-04-05 — HikaTextField

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Every form (sign up, address, profile) needs the same field: label always on top, a real-example placeholder, clear error and disabled states, and LTR for email / phone.

## Assumptions
- The caller owns the `TextEditingController` (creates and disposes it), so the field is a `StatelessWidget`.
- Validation isn't the field's job: the feature passes `errorText` (from its Bloc state).
- Only the params the plan lists are passed through: `keyboardType`, `textInputAction`, `autofillHints`, plus `onChanged`, which every Bloc form needs. Nothing else "just in case" (no `focusNode`, no `onSubmitted` yet).
- Error + focus → the border stays red (the error is more important than the focus).

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Material `TextField` + our own `InputDecoration` (decision 1 = c) | a custom `EditableText` | Text editing, IME, Arabic and autofill come for free | We have to override the Material defaults state by state |
| Label as our own `Text` above, not `labelText` | Material floating label | The design says the label is always on top, never floating | We link it to the field ourselves (`MergeSemantics`) |
| Error drawn by us (icon + text + `liveRegion`), not `InputDecoration.errorText` | `errorText` | The design has an icon, and the message must be announced when it appears | We pick the border per state (`enabledBorder` = red when there's an error) |
| `MergeSemantics` around label + field | `Semantics(label:)` on the field | TalkBack reads «رقم الهاتف, edit box» as one item | The error stays a separate node (on purpose: it's a live region) |
| Height from vertical padding 14 (52 = 24 line + 2×14) | `constraints: minHeight 52` | One source of height. With larger fonts the field grows instead of clipping | none |
| Lock as `prefixIcon` + start padding 0 when disabled | a `Row` outside the field | It stays inside the border, and the decoration handles alignment | none |

## Thinking steps
1. Read `M1-Inputs` → a table of states (normal, focused, error, disabled, helper, LTR).
2. Decide what Material gives (editing, borders per state) and what we draw ourselves (label, error line).
3. Accessibility: label + field = one node, error = a live region.
4. A mutation showed two things fixing the height (padding + `minHeight`) → keep one.

## Files
- `lib/core/widgets/hika_text_field.dart` — the field.
- `lib/core/dev/design_gallery/input_sections.dart` — `InputsSection` (owns and disposes 5 controllers).
- `lib/core/dev/design_gallery/design_gallery_page.dart` — adds the section.
- `test/core/widgets/hika_text_field_test.dart` — 17 widget tests.
- `test/core/dev/design_gallery/design_gallery_page_test.dart` — `Inputs` added to the overflow list.

## Principles & patterns
- **Controlled component** — state (the text) lives with the caller, and the widget only shows it. Overkill for a field whose value nobody reads (rare).
- **Wrap, don't rewrite** — reuse the platform's text editing and change only the look.
- **Live region for async messages** — use it when the message appears after the user acts. Overkill for static helper text.

## Tests
- Layout: label above, 52 high.
- Borders: idle / focused / error / error + focus / disabled. Each one is a row of the design table.
- Messages: error with icon, helper hidden on error, helper shown otherwise.
- Accessibility: error is a live region, label read with the text field.
- Disabled: lock icon, input blocked, muted fill.
- LTR on / off; typing reaches the controller.
- Checked by 9 mutations: all fail a test after the height fix (the first run caught the double height rule).
- Not tested: the lock's exact position. It's visual, and the gallery covers it.

## Quiz
1. Why don't we use `InputDecoration.labelText` or `errorText`?
2. What does `MergeSemantics` change for a TalkBack user here?
3. Why is the error a `liveRegion`, but the helper isn't?
4. Why does the field not create its own `TextEditingController`?
5. A mutation (padding 14 → 8) first passed the tests. What did that tell us about the code?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Same as the task commit. -->

````diff
diff --git a/lib/core/dev/design_gallery/design_gallery_page.dart b/lib/core/dev/design_gallery/design_gallery_page.dart
index 95c4cb1..7a40414 100644
--- a/lib/core/dev/design_gallery/design_gallery_page.dart
+++ b/lib/core/dev/design_gallery/design_gallery_page.dart
@@ -3,6 +3,7 @@ import 'package:flutter/material.dart';
 import '../../theme/hika_spacing.dart';
 import 'asset_sections.dart';
 import 'control_sections.dart';
+import 'input_sections.dart';
 import 'token_sections.dart';
 
 /// Dev-only page that shows every token and component with all its states.
@@ -27,6 +28,7 @@ class DesignGalleryPage extends StatelessWidget {
           IllustrationsSection(),
           LogoSection(),
           ButtonsSection(),
+          InputsSection(),
         ],
       ),
     );
diff --git a/lib/core/dev/design_gallery/input_sections.dart b/lib/core/dev/design_gallery/input_sections.dart
new file mode 100644
index 0000000..1db8fdc
--- /dev/null
+++ b/lib/core/dev/design_gallery/input_sections.dart
@@ -0,0 +1,75 @@
+import 'package:flutter/material.dart';
+
+import '../../theme/hika_spacing.dart';
+import '../../widgets/hika_text_field.dart';
+import 'gallery_section.dart';
+
+/// Every field state from `M1-Inputs`: empty, filled, error, disabled, LTR with helper.
+/// Texts are the design's Arabic examples.
+class InputsSection extends StatefulWidget {
+  const InputsSection({super.key});
+
+  @override
+  State<InputsSection> createState() => _InputsSectionState();
+}
+
+class _InputsSectionState extends State<InputsSection> {
+  final _empty = TextEditingController();
+  final _filled = TextEditingController(text: 'أحمد محمد');
+  final _error = TextEditingController(text: '0101234');
+  final _disabled = TextEditingController(text: 'ahmed@gmail.com');
+  final _phone = TextEditingController();
+
+  @override
+  void dispose() {
+    for (final c in [_empty, _filled, _error, _disabled, _phone]) {
+      c.dispose();
+    }
+    super.dispose();
+  }
+
+  @override
+  Widget build(BuildContext context) {
+    const gap = SizedBox(height: HikaSpacing.lg);
+    return GallerySection(
+      title: 'Inputs',
+      child: Column(
+        crossAxisAlignment: CrossAxisAlignment.stretch,
+        children: [
+          HikaTextField(
+            label: 'الاسم',
+            controller: _empty,
+            placeholder: 'أحمد محمد',
+          ),
+          gap,
+          HikaTextField(label: 'الاسم', controller: _filled),
+          gap,
+          HikaTextField(
+            label: 'رقم الهاتف',
+            controller: _error,
+            ltr: true,
+            keyboardType: TextInputType.phone,
+            errorText: 'الرقم ناقص. رقم الهاتف 11 رقماً ويبدأ بـ 01',
+          ),
+          gap,
+          HikaTextField(
+            label: 'البريد الإلكتروني',
+            controller: _disabled,
+            ltr: true,
+            enabled: false,
+            helperText: 'يمكن تغيير البريد الإلكتروني من الإعدادات',
+          ),
+          gap,
+          HikaTextField(
+            label: 'رقم الهاتف',
+            controller: _phone,
+            placeholder: '01012345678',
+            ltr: true,
+            keyboardType: TextInputType.phone,
+            helperText: 'يتصل المندوب بهذا الرقم إذا لم يجد المكان',
+          ),
+        ],
+      ),
+    );
+  }
+}
diff --git a/lib/core/widgets/hika_text_field.dart b/lib/core/widgets/hika_text_field.dart
new file mode 100644
index 0000000..28acc48
--- /dev/null
+++ b/lib/core/widgets/hika_text_field.dart
@@ -0,0 +1,174 @@
+import 'package:flutter/material.dart';
+
+import '../theme/hika_radii.dart';
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import 'hika_icon.dart';
+
+/// The app's one-line text field (design `M1-Inputs`).
+///
+/// The [label] is always shown above the field, and [placeholder] is a real example.
+/// [errorText] turns the border red and shows the message under the field
+/// (announced by screen readers). Otherwise [helperText] is shown there.
+/// [ltr] is for email, phone and numbers inside the RTL layout.
+///
+/// The caller owns [controller] and disposes it.
+class HikaTextField extends StatelessWidget {
+  const HikaTextField({
+    required this.label,
+    required this.controller,
+    this.placeholder,
+    this.helperText,
+    this.errorText,
+    this.enabled = true,
+    this.ltr = false,
+    this.keyboardType,
+    this.textInputAction,
+    this.autofillHints,
+    this.onChanged,
+    super.key,
+  });
+
+  final String label;
+  final TextEditingController controller;
+  final String? placeholder;
+  final String? helperText;
+  final String? errorText;
+  final bool enabled;
+  final bool ltr;
+  final TextInputType? keyboardType;
+  final TextInputAction? textInputAction;
+  final Iterable<String>? autofillHints;
+  final ValueChanged<String>? onChanged;
+
+  // Design values with no spacing token: label ↔ field ↔ message, icon ↔ text.
+  static const _gap = 6.0;
+  // (52 field − 24 line height) / 2.
+  static const _verticalPadding = 14.0;
+  static const _lockSize = 18.0;
+  static const _errorIconSize = 16.0;
+
+  @override
+  Widget build(BuildContext context) {
+    final colors = context.colors;
+    final styles = context.textStyles;
+    final errorText = this.errorText;
+    final helperText = this.helperText;
+    final hasError = errorText != null;
+
+    OutlineInputBorder border(Color color, {double width = 1}) =>
+        OutlineInputBorder(
+          borderRadius: BorderRadius.circular(HikaRadii.md),
+          borderSide: BorderSide(color: color, width: width),
+        );
+
+    final field = TextField(
+      controller: controller,
+      enabled: enabled,
+      keyboardType: keyboardType,
+      textInputAction: textInputAction,
+      autofillHints: autofillHints,
+      onChanged: onChanged,
+      textDirection: ltr ? TextDirection.ltr : null,
+      style: styles.body.copyWith(
+        color: enabled ? colors.textPrimary : colors.textDisabled,
+      ),
+      cursorColor: colors.primary,
+      cursorWidth: 1.5,
+      decoration: InputDecoration(
+        hintText: placeholder,
+        hintStyle: styles.body.copyWith(color: colors.textSecondary),
+        hintTextDirection: ltr ? TextDirection.ltr : null,
+        filled: true,
+        fillColor: enabled ? colors.surface : colors.surfaceMuted,
+        isDense: true,
+        contentPadding: EdgeInsetsDirectional.only(
+          start: enabled ? HikaSpacing.lg : 0,
+          end: HikaSpacing.lg,
+          // 52 high at the normal font size, and it grows with larger fonts.
+          top: _verticalPadding,
+          bottom: _verticalPadding,
+        ),
+        prefixIcon: enabled
+            ? null
+            : Padding(
+                padding: const EdgeInsetsDirectional.only(
+                  start: HikaSpacing.lg,
+                  end: HikaSpacing.sm,
+                ),
+                child: HikaIcon(
+                  HikaIcons.lock,
+                  size: _lockSize,
+                  color: colors.textDisabled,
+                ),
+              ),
+        prefixIconConstraints: const BoxConstraints(),
+        enabledBorder: hasError
+            ? border(colors.errorFg, width: 1.5)
+            : border(colors.borderInput),
+        focusedBorder: border(
+          hasError ? colors.errorFg : colors.primary,
+          width: 1.5,
+        ),
+        disabledBorder: border(colors.border),
+      ),
+    );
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
+              const SizedBox(height: _gap),
+              field,
+            ],
+          ),
+        ),
+        if (hasError) ...[
+          const SizedBox(height: _gap),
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
+                const SizedBox(width: _gap),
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
+          const SizedBox(height: _gap),
+          Text(
+            helperText,
+            style: styles.caption.copyWith(color: colors.textSecondary),
+          ),
+        ],
+      ],
+    );
+  }
+}
diff --git a/test/core/dev/design_gallery/design_gallery_page_test.dart b/test/core/dev/design_gallery/design_gallery_page_test.dart
index 9beef98..b1f3b43 100644
--- a/test/core/dev/design_gallery/design_gallery_page_test.dart
+++ b/test/core/dev/design_gallery/design_gallery_page_test.dart
@@ -16,6 +16,7 @@ void main() {
       'Illustrations',
       'Logo',
       'Buttons',
+      'Inputs',
     ];
 
     // Smallest and largest supported widths, at the largest supported font scale.
diff --git a/test/core/widgets/hika_text_field_test.dart b/test/core/widgets/hika_text_field_test.dart
new file mode 100644
index 0000000..6e8dbed
--- /dev/null
+++ b/test/core/widgets/hika_text_field_test.dart
@@ -0,0 +1,254 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_icon.dart';
+import 'package:hika_app/core/widgets/hika_text_field.dart';
+
+void main() {
+  const colors = HikaColors.light;
+  const label = 'رقم الهاتف';
+  const error = 'الرقم ناقص';
+  const helper = 'يتصل المندوب بهذا الرقم';
+
+  late TextEditingController controller;
+
+  setUp(() => controller = TextEditingController());
+  tearDown(() => controller.dispose());
+
+  Future<void> pump(WidgetTester tester, HikaTextField field) =>
+      tester.pumpWidget(
+        MaterialApp(
+          theme: HikaTheme.light(),
+          home: Directionality(
+            textDirection: TextDirection.rtl,
+            child: Scaffold(
+              body: Padding(
+                padding: const EdgeInsets.all(16),
+                child: Column(children: [field]),
+              ),
+            ),
+          ),
+        ),
+      );
+
+  HikaTextField field({
+    String? errorText,
+    String? helperText,
+    bool enabled = true,
+    bool ltr = false,
+  }) => HikaTextField(
+    label: label,
+    controller: controller,
+    errorText: errorText,
+    helperText: helperText,
+    enabled: enabled,
+    ltr: ltr,
+  );
+
+  InputDecoration decoration(WidgetTester tester) =>
+      tester.widget<TextField>(find.byType(TextField)).decoration!;
+
+  group('HikaTextField', () {
+    testWidgets('should show label above the field', (tester) async {
+      // Arrange + Act
+      await pump(tester, field());
+
+      // Assert
+      expect(
+        tester.getBottomLeft(find.text(label)).dy,
+        lessThanOrEqualTo(tester.getTopLeft(find.byType(TextField)).dy),
+      );
+    });
+
+    testWidgets('should be 52 high', (tester) async {
+      // Arrange + Act
+      await pump(tester, field());
+
+      // Assert
+      expect(tester.getSize(find.byType(TextField)).height, 52);
+    });
+
+    testWidgets('should use the input border when idle', (tester) async {
+      // Arrange + Act
+      await pump(tester, field());
+
+      // Assert
+      expect(
+        decoration(tester).enabledBorder!.borderSide,
+        const BorderSide(color: Color(0xFF8F8378)),
+      );
+    });
+
+    testWidgets('should use a 1.5 primary border when focused', (tester) async {
+      // Arrange + Act
+      await pump(tester, field());
+
+      // Assert
+      expect(
+        decoration(tester).focusedBorder!.borderSide,
+        BorderSide(color: colors.primary, width: 1.5),
+      );
+    });
+
+    testWidgets('should use a 1.5 error border when errorText is given', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, field(errorText: error));
+
+      // Assert
+      expect(
+        decoration(tester).enabledBorder!.borderSide,
+        BorderSide(color: colors.errorFg, width: 1.5),
+      );
+    });
+
+    testWidgets('should keep the error border when focused with an error', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, field(errorText: error));
+
+      // Assert
+      expect(
+        decoration(tester).focusedBorder!.borderSide.color,
+        colors.errorFg,
+      );
+    });
+
+    testWidgets(
+      'should show error text with an error icon when errorText is given',
+      (tester) async {
+        // Arrange + Act
+        await pump(tester, field(errorText: error));
+
+        // Assert
+        final icon = tester.widget<HikaIcon>(find.byType(HikaIcon));
+        expect(find.text(error), findsOneWidget);
+        expect((icon.icon, icon.color), (HikaIcons.error, colors.errorFg));
+      },
+    );
+
+    testWidgets('should hide helper when error is shown', (tester) async {
+      // Arrange + Act
+      await pump(tester, field(errorText: error, helperText: helper));
+
+      // Assert
+      expect(find.text(helper), findsNothing);
+    });
+
+    testWidgets('should show helper when there is no error', (tester) async {
+      // Arrange + Act
+      await pump(tester, field(helperText: helper));
+
+      // Assert
+      expect(find.text(helper), findsOneWidget);
+    });
+
+    testWidgets('should mark error as live region', (tester) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pump(tester, field(errorText: error));
+
+      // Assert
+      expect(
+        tester.getSemantics(find.text(error)),
+        isSemantics(isLiveRegion: true),
+      );
+      semantics.dispose();
+    });
+
+    testWidgets('should read label with the text field', (tester) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pump(tester, field());
+
+      // Assert
+      expect(
+        tester.getSemantics(find.byType(TextField)),
+        isSemantics(label: label, isTextField: true),
+      );
+      semantics.dispose();
+    });
+
+    testWidgets('should show lock icon when disabled', (tester) async {
+      // Arrange + Act
+      await pump(tester, field(enabled: false));
+
+      // Assert
+      expect(
+        tester.widget<HikaIcon>(find.byType(HikaIcon)).icon,
+        HikaIcons.lock,
+      );
+    });
+
+    testWidgets('should block input when disabled', (tester) async {
+      // Arrange
+      await pump(tester, field(enabled: false));
+
+      // Act
+      await tester.enterText(find.byType(TextField), '010');
+
+      // Assert
+      expect(controller.text, isEmpty);
+    });
+
+    testWidgets('should use muted fill and light border when disabled', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, field(enabled: false));
+
+      // Assert
+      expect(
+        (
+          decoration(tester).fillColor,
+          decoration(tester).disabledBorder!.borderSide.color,
+        ),
+        (colors.surfaceMuted, colors.border),
+      );
+    });
+
+    testWidgets('should use LTR text direction when ltr is true', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, field(ltr: true));
+
+      // Assert
+      expect(
+        tester.widget<TextField>(find.byType(TextField)).textDirection,
+        TextDirection.ltr,
+      );
+    });
+
+    testWidgets('should follow the layout direction when ltr is false', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, field());
+
+      // Assert
+      expect(
+        tester.widget<TextField>(find.byType(TextField)).textDirection,
+        isNull,
+      );
+    });
+
+    testWidgets('should write typed text into the controller', (tester) async {
+      // Arrange
+      await pump(tester, field());
+
+      // Act
+      await tester.enterText(find.byType(TextField), 'أحمد');
+
+      // Assert
+      expect(controller.text, 'أحمد');
+    });
+  });
+}
````
