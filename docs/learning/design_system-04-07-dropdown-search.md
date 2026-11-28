# design_system-04-07 — HikaDropdownField + HikaSearchField

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- The address form needs a dropdown («المنطقة أو القرية») that looks like our fields but opens a picker.
- The menu needs a search bar: 48 high, pill shape, clear button, and a disabled state with a reason (no internet).

## Assumptions
- Dropdown: `onTap: null` = disabled (same rule as buttons). Disabled reuses the field look (muted fill + lock).
- Dropdown takes `errorText` (a required area in checkout), but no `helperText` (no use case yet).
- Dropdown uses `HikaPressable`, so it also scales to 97 % when pressed, like every tap target.
- Search: a non-null `disabledReason` disables it (one param, no `enabled` + reason combos that make no sense).
- Search: no visible label → `semanticLabel` is required; the placeholder is read after it as an example.
- Search icon color: `textSecondary` when empty, `textPrimary` while typing, `textDisabled` when disabled (from the design's `currentColor`).
- The design's clear-button padding `0 4px 0 16px` is physical CSS (wrong side in RTL). We used the intent: 4 at the end.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Dropdown = `InputDecorator` + `hikaFieldDecoration` | draw the border by hand / Material `DropdownButtonFormField` | Same borders, placeholder, lock and padding as the other fields for free. Material's dropdown opens its own menu; our picker is a bottom sheet (06) | `.copyWith(enabled:)` needed, because `InputDecorator` reads `enabled` from the decoration |
| Dropdown only calls `onTap` | dropdown owns the list + picker | The picker comes in 06; the screen's Bloc owns the chosen value | The caller wires the sheet each time |
| Search = own `InputDecoration` (not `hikaFieldDecoration`) | add a "search" mode to the shared helper | Different radius, fill, borders, height and icons. A mode flag would make the helper hard to read | Some lines look alike |
| `ValueListenableBuilder` on the controller | `onChanged` + `setState` | Clear button also updates when text is set or cleared from code | The whole `TextField` rebuilds per keystroke (cheap here) |
| Clear calls `onChanged('')` | only `controller.clear()` | `clear()` from code doesn't fire `onChanged`, so the Bloc would never see the empty query | none |
| No clear button while disabled | show it | Clearing a disabled search makes no sense | none |

## Thinking steps
1. What already exists? `HikaFieldFrame` (label + error) and `hikaFieldDecoration` → the dropdown is "a field without typing".
2. The dropdown is one button → `HikaPressable` inside the frame's `MergeSemantics` → probe the semantics tree: one node «label\nvalue», button, tap.
3. The search bar differs in every token → its own decoration; measure 48 = 24 line + 12 + 12.
4. Probe semantics again: the field node gets the label, the clear button stays its own button node (merge boundary).
5. Mutation-check every test (7 + 1 mutations, all caught).

## Files
- `lib/core/widgets/hika_dropdown_field.dart` — the dropdown field.
- `lib/core/widgets/hika_search_field.dart` — the search bar.
- `lib/core/l10n/app_ar.arb` + `generated/*` — `searchClear` («مسح البحث»).
- `lib/core/dev/design_gallery/input_sections.dart` — dropdown (value / placeholder toggle, disabled) + search (empty, typed, disabled).
- `test/core/widgets/hika_dropdown_field_test.dart`, `test/core/widgets/hika_search_field_test.dart`.

## Principles & patterns
- **Reuse before writing** — the dropdown is 3 existing parts glued together — overkill only if the shared parts had to bend to fit.
- **Controlled component** — fields never own the value or controller; the caller (Bloc) does — overkill for a one-off throwaway widget.
- **Make invalid states unrepresentable** — `disabledReason` instead of `enabled` + `reason` — overkill when "disabled without a reason" is a real case.

## Tests
- Dropdown: tap calls `onTap` · value shown · placeholder when null · one button «label\nvalue» · 52 high · chevron 16 from the end · disabled look + lock · error border.
- Search: 48 + full radius + no border · primary 1.5 focus border · placeholder · clear hidden when empty / shown after typing · clear 40 square · clear empties + hides · clear calls `onChanged('')` · field named by `semanticLabel` · clear is a labeled button · disabled shows reason and blocks input · no clear while disabled.
- Not tested: the 97 % press scale on the dropdown (covered by `HikaPressable` tests); the search icon color per state (visual, checked in the gallery).

## Quiz
1. Why does the clear button call `onChanged('')` itself, and what bug would we get without it?
2. Why `InputDecorator` for the dropdown and not `TextField(readOnly: true)`?
3. What does `ValueListenableBuilder` catch that `onChanged` + `setState` would miss?
4. Why is `disabledReason` one param instead of `enabled` + `disabledReason`?
5. The search field's semantics label is «name\nplaceholder». Is that good for a screen-reader user? Why?

## Diff
````diff
diff --git a/lib/core/dev/design_gallery/input_sections.dart b/lib/core/dev/design_gallery/input_sections.dart
index 4eb725a..7332969 100644
--- a/lib/core/dev/design_gallery/input_sections.dart
+++ b/lib/core/dev/design_gallery/input_sections.dart
@@ -1,13 +1,16 @@
 import 'package:flutter/material.dart';
 
 import '../../theme/hika_spacing.dart';
+import '../../widgets/hika_dropdown_field.dart';
 import '../../widgets/hika_multiline_field.dart';
 import '../../widgets/hika_password_field.dart';
+import '../../widgets/hika_search_field.dart';
 import '../../widgets/hika_text_field.dart';
 import 'gallery_section.dart';
 
 /// Every field state from `M1-Inputs`: empty, filled, error, disabled, LTR with helper,
-/// password, multiline with counter (empty and error).
+/// password, multiline with counter (empty and error), dropdown (value, placeholder,
+/// disabled), search (empty, typed, disabled with a reason).
 /// Texts are the design's Arabic examples.
 class InputsSection extends StatefulWidget {
   const InputsSection({super.key});
@@ -25,6 +28,10 @@ class _InputsSectionState extends State<InputsSection> {
   final _password = TextEditingController(text: 'hika2026');
   final _description = TextEditingController();
   final _descriptionError = TextEditingController();
+  final _searchEmpty = TextEditingController();
+  final _searchTyped = TextEditingController(text: 'فطير');
+  final _searchDisabled = TextEditingController();
+  String? _area = 'سيدي سالم';
 
   @override
   void dispose() {
@@ -37,6 +44,9 @@ class _InputsSectionState extends State<InputsSection> {
       _password,
       _description,
       _descriptionError,
+      _searchEmpty,
+      _searchTyped,
+      _searchDisabled,
     ]) {
       c.dispose();
     }
@@ -103,6 +113,38 @@ class _InputsSectionState extends State<InputsSection> {
             maxLength: 150,
             errorText: 'الوصف مطلوب ليصل المندوب إلى البيت',
           ),
+          gap,
+          // The picker comes in 06 (bottom sheet); here a tap toggles the value.
+          HikaDropdownField(
+            label: 'المنطقة أو القرية',
+            value: _area,
+            placeholder: 'اختر المنطقة',
+            onTap: () =>
+                setState(() => _area = _area == null ? 'سيدي سالم' : null),
+          ),
+          gap,
+          const HikaDropdownField(
+            label: 'المنطقة أو القرية',
+            value: 'سيدي سالم',
+            onTap: null,
+          ),
+          gap,
+          HikaSearchField(
+            semanticLabel: 'البحث في القائمة',
+            controller: _searchEmpty,
+            placeholder: 'بيتزا ميكس لحوم، فطير حلو، كريب...',
+          ),
+          gap,
+          HikaSearchField(
+            semanticLabel: 'البحث في القائمة',
+            controller: _searchTyped,
+          ),
+          gap,
+          HikaSearchField(
+            semanticLabel: 'البحث في القائمة',
+            controller: _searchDisabled,
+            disabledReason: 'البحث غير متاح دون إنترنت',
+          ),
         ],
       ),
     );
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index 29b1e3b..b5e6aca 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -83,5 +83,9 @@
         "example": "150"
       }
     }
+  },
+  "searchClear": "مسح البحث",
+  "@searchClear": {
+    "description": "Screen-reader label of the clear button inside the search field."
   }
 }
diff --git a/lib/core/widgets/hika_dropdown_field.dart b/lib/core/widgets/hika_dropdown_field.dart
new file mode 100644
index 0000000..81ac18e
--- /dev/null
+++ b/lib/core/widgets/hika_dropdown_field.dart
@@ -0,0 +1,78 @@
+import 'package:flutter/material.dart';
+
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import 'hika_field_parts.dart';
+import 'hika_icon.dart';
+import 'hika_pressable.dart';
+
+/// A field that opens a picker (design `M1-Inputs`): the field look with a
+/// chevron at the end. The whole field is one button.
+///
+/// It only shows [value] (or [placeholder] while [value] is null) and calls
+/// [onTap]. The caller opens the picker and passes the chosen value back.
+/// A null [onTap] disables it.
+class HikaDropdownField extends StatelessWidget {
+  const HikaDropdownField({
+    required this.label,
+    required this.value,
+    required this.onTap,
+    this.placeholder,
+    this.errorText,
+    super.key,
+  });
+
+  final String label;
+  final String? value;
+  final VoidCallback? onTap;
+  final String? placeholder;
+  final String? errorText;
+
+  static const _chevronSize = 20.0;
+
+  @override
+  Widget build(BuildContext context) {
+    final enabled = onTap != null;
+    final value = this.value;
+
+    return HikaFieldFrame(
+      label: label,
+      enabled: enabled,
+      errorText: errorText,
+      helperText: null,
+      field: HikaPressable(
+        onTap: onTap,
+        builder: (context, _) => InputDecorator(
+          isEmpty: value == null,
+          decoration: hikaFieldDecoration(
+            context,
+            enabled: enabled,
+            hasError: errorText != null,
+            placeholder: placeholder,
+            top: hikaFieldVerticalPadding,
+            bottom: hikaFieldVerticalPadding,
+            end: HikaSpacing.sm,
+            suffixIcon: Padding(
+              padding: const EdgeInsetsDirectional.only(end: HikaSpacing.lg),
+              child: HikaIcon(
+                HikaIcons.chevronDown,
+                size: _chevronSize,
+                color: enabled
+                    ? context.colors.textSecondary
+                    : context.colors.textDisabled,
+              ),
+            ),
+          ).copyWith(enabled: enabled),
+          child: value == null
+              ? null
+              : Text(
+                  value,
+                  maxLines: 1,
+                  overflow: TextOverflow.ellipsis,
+                  style: hikaFieldTextStyle(context, enabled: enabled),
+                ),
+        ),
+      ),
+    );
+  }
+}
diff --git a/lib/core/widgets/hika_search_field.dart b/lib/core/widgets/hika_search_field.dart
new file mode 100644
index 0000000..53ec2ce
--- /dev/null
+++ b/lib/core/widgets/hika_search_field.dart
@@ -0,0 +1,132 @@
+import 'package:flutter/material.dart';
+
+import '../l10n/generated/app_localizations.dart';
+import '../theme/hika_radii.dart';
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import 'hika_field_parts.dart';
+import 'hika_icon.dart';
+import 'hika_pressable.dart';
+
+/// The search bar (design `M1-Inputs`): 48 high, pill-shaped, muted fill,
+/// a search icon at the start and a clear button at the end while there is text.
+///
+/// [semanticLabel] names the field for screen readers (there is no visible label).
+/// A non-null [disabledReason] disables the field and shows the reason in place
+/// of the [placeholder] (e.g. «البحث غير متاح دون إنترنت»).
+///
+/// The caller owns [controller] and disposes it. The clear button empties it and
+/// calls [onChanged] with `''`.
+class HikaSearchField extends StatelessWidget {
+  const HikaSearchField({
+    required this.semanticLabel,
+    required this.controller,
+    this.placeholder,
+    this.disabledReason,
+    this.onChanged,
+    super.key,
+  });
+
+  final String semanticLabel;
+  final TextEditingController controller;
+  final String? placeholder;
+  final String? disabledReason;
+  final ValueChanged<String>? onChanged;
+
+  static const _searchIconSize = 22.0;
+  static const _clearSize = 40.0;
+  static const _clearIconSize = 20.0;
+
+  /// (48 field − 24 line height) / 2.
+  static const _verticalPadding = 12.0;
+
+  void _clear() {
+    controller.clear();
+    onChanged?.call('');
+  }
+
+  @override
+  Widget build(BuildContext context) {
+    final colors = context.colors;
+    final enabled = disabledReason == null;
+
+    OutlineInputBorder border(BorderSide side) => OutlineInputBorder(
+      borderRadius: BorderRadius.circular(HikaRadii.full),
+      borderSide: side,
+    );
+
+    return ValueListenableBuilder<TextEditingValue>(
+      valueListenable: controller,
+      builder: (context, value, _) {
+        final hasText = value.text.isNotEmpty;
+        return Semantics(
+          label: semanticLabel,
+          child: TextField(
+            controller: controller,
+            enabled: enabled,
+            onChanged: onChanged,
+            textInputAction: TextInputAction.search,
+            style: hikaFieldTextStyle(context, enabled: enabled),
+            cursorColor: colors.primary,
+            cursorWidth: 1.5,
+            decoration: InputDecoration(
+              hintText: disabledReason ?? placeholder,
+              hintStyle: context.textStyles.body.copyWith(
+                color: enabled ? colors.textSecondary : colors.textDisabled,
+              ),
+              filled: true,
+              fillColor: colors.surfaceMuted,
+              isDense: true,
+              contentPadding: EdgeInsetsDirectional.only(
+                end: hasText && enabled ? 0 : HikaSpacing.lg,
+                top: _verticalPadding,
+                bottom: _verticalPadding,
+              ),
+              prefixIcon: Padding(
+                padding: const EdgeInsetsDirectional.only(
+                  start: HikaSpacing.lg,
+                  end: HikaSpacing.sm,
+                ),
+                child: HikaIcon(
+                  HikaIcons.search,
+                  size: _searchIconSize,
+                  color: switch ((enabled: enabled, hasText: hasText)) {
+                    (enabled: false, hasText: _) => colors.textDisabled,
+                    (enabled: true, hasText: true) => colors.textPrimary,
+                    (enabled: true, hasText: false) => colors.textSecondary,
+                  },
+                ),
+              ),
+              prefixIconConstraints: const BoxConstraints(),
+              suffixIcon: hasText && enabled
+                  ? Padding(
+                      padding: const EdgeInsetsDirectional.only(end: 4),
+                      child: HikaPressable(
+                        onTap: _clear,
+                        semanticLabel: AppLocalizations.of(context).searchClear,
+                        builder: (context, _) => SizedBox.square(
+                          dimension: _clearSize,
+                          child: Center(
+                            child: HikaIcon(
+                              HikaIcons.clear,
+                              size: _clearIconSize,
+                              color: colors.textSecondary,
+                            ),
+                          ),
+                        ),
+                      ),
+                    )
+                  : null,
+              suffixIconConstraints: const BoxConstraints(),
+              enabledBorder: border(BorderSide.none),
+              disabledBorder: border(BorderSide.none),
+              focusedBorder: border(
+                BorderSide(color: colors.primary, width: 1.5),
+              ),
+            ),
+          ),
+        );
+      },
+    );
+  }
+}
diff --git a/test/core/widgets/hika_dropdown_field_test.dart b/test/core/widgets/hika_dropdown_field_test.dart
new file mode 100644
index 0000000..f087b3d
--- /dev/null
+++ b/test/core/widgets/hika_dropdown_field_test.dart
@@ -0,0 +1,158 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_dropdown_field.dart';
+import 'package:hika_app/core/widgets/hika_icon.dart';
+
+void main() {
+  const label = 'المنطقة أو القرية';
+  const value = 'سيدي سالم';
+  const placeholder = 'اختر المنطقة';
+
+  Future<void> pump(
+    WidgetTester tester, {
+    String? value = value,
+    VoidCallback? onTap,
+    String? errorText,
+  }) => tester.pumpWidget(
+    MaterialApp(
+      theme: HikaTheme.light(),
+      locale: const Locale('ar'),
+      localizationsDelegates: AppLocalizations.localizationsDelegates,
+      supportedLocales: AppLocalizations.supportedLocales,
+      home: Scaffold(
+        body: Padding(
+          padding: const EdgeInsets.all(16),
+          child: Column(
+            children: [
+              HikaDropdownField(
+                label: label,
+                value: value,
+                placeholder: placeholder,
+                onTap: onTap,
+                errorText: errorText,
+              ),
+            ],
+          ),
+        ),
+      ),
+    ),
+  );
+
+  InputDecoration decoration(WidgetTester tester) =>
+      tester.widget<InputDecorator>(find.byType(InputDecorator)).decoration;
+
+  group('HikaDropdownField', () {
+    testWidgets('should call onTap when dropdown is tapped', (tester) async {
+      // Arrange
+      var taps = 0;
+      await pump(tester, onTap: () => taps++);
+
+      // Act
+      await tester.tap(find.byType(HikaDropdownField));
+
+      // Assert
+      expect(taps, 1);
+    });
+
+    testWidgets('should show value when value is given', (tester) async {
+      // Arrange + Act
+      await pump(tester, onTap: () {});
+
+      // Assert
+      expect(find.text(value), findsOneWidget);
+      expect(
+        tester.widget<InputDecorator>(find.byType(InputDecorator)).isEmpty,
+        isFalse,
+      );
+    });
+
+    testWidgets('should show placeholder when value is null', (tester) async {
+      // Arrange + Act
+      await pump(tester, value: null, onTap: () {});
+
+      // Assert
+      expect(find.text(placeholder), findsOneWidget);
+      expect(
+        tester.widget<InputDecorator>(find.byType(InputDecorator)).isEmpty,
+        isTrue,
+      );
+    });
+
+    testWidgets('should expose dropdown as one button with label and value', (
+      tester,
+    ) async {
+      // Arrange
+      final handle = tester.ensureSemantics();
+      await pump(tester, onTap: () {});
+
+      // Act
+      final node = tester.getSemantics(find.text(label));
+
+      // Assert
+      expect(
+        node,
+        matchesSemantics(
+          label: '$label\n$value',
+          isButton: true,
+          hasEnabledState: true,
+          isEnabled: true,
+          hasTapAction: true,
+        ),
+      );
+      handle.dispose();
+    });
+
+    testWidgets('should be 52 high', (tester) async {
+      // Arrange + Act
+      await pump(tester, onTap: () {});
+
+      // Assert
+      expect(tester.getSize(find.byType(InputDecorator)).height, 52);
+    });
+
+    testWidgets('should show chevron at the end', (tester) async {
+      // Arrange + Act
+      await pump(tester, onTap: () {});
+
+      // Assert
+      final chevron = find.byWidgetPredicate(
+        (w) => w is HikaIcon && w.icon == HikaIcons.chevronDown,
+      );
+      final field = tester.getRect(find.byType(InputDecorator));
+      // RTL: the end side is the left.
+      expect(tester.getRect(chevron).left, field.left + 16);
+    });
+
+    testWidgets('should use disabled look and lock when onTap is null', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester);
+
+      // Assert
+      expect(decoration(tester).enabled, isFalse);
+      expect(decoration(tester).fillColor, HikaColors.light.surfaceMuted);
+      expect(
+        find.byWidgetPredicate(
+          (w) => w is HikaIcon && w.icon == HikaIcons.lock,
+        ),
+        findsOneWidget,
+      );
+    });
+
+    testWidgets('should show error border when errorText is given', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, onTap: () {}, errorText: 'اختر المنطقة');
+
+      // Assert
+      final border = decoration(tester).enabledBorder! as OutlineInputBorder;
+      expect(border.borderSide.color, HikaColors.light.errorFg);
+      expect(border.borderSide.width, 1.5);
+    });
+  });
+}
diff --git a/test/core/widgets/hika_search_field_test.dart b/test/core/widgets/hika_search_field_test.dart
new file mode 100644
index 0000000..5848fb7
--- /dev/null
+++ b/test/core/widgets/hika_search_field_test.dart
@@ -0,0 +1,214 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_radii.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_pressable.dart';
+import 'package:hika_app/core/widgets/hika_search_field.dart';
+
+void main() {
+  const semanticLabel = 'البحث في القائمة';
+  const placeholder = 'بيتزا ميكس لحوم، فطير حلو، كريب...';
+  const reason = 'البحث غير متاح دون إنترنت';
+
+  late TextEditingController controller;
+
+  setUp(() => controller = TextEditingController());
+  tearDown(() => controller.dispose());
+
+  Future<void> pump(
+    WidgetTester tester, {
+    String? disabledReason,
+    ValueChanged<String>? onChanged,
+  }) => tester.pumpWidget(
+    MaterialApp(
+      theme: HikaTheme.light(),
+      locale: const Locale('ar'),
+      localizationsDelegates: AppLocalizations.localizationsDelegates,
+      supportedLocales: AppLocalizations.supportedLocales,
+      home: Scaffold(
+        body: Padding(
+          padding: const EdgeInsets.all(16),
+          child: Column(
+            children: [
+              HikaSearchField(
+                semanticLabel: semanticLabel,
+                controller: controller,
+                placeholder: placeholder,
+                disabledReason: disabledReason,
+                onChanged: onChanged,
+              ),
+            ],
+          ),
+        ),
+      ),
+    ),
+  );
+
+  TextField textField(WidgetTester tester) =>
+      tester.widget<TextField>(find.byType(TextField));
+
+  Finder clearButton() => find.byType(HikaPressable);
+
+  group('HikaSearchField', () {
+    testWidgets('should be 48 high with full radius', (tester) async {
+      // Arrange + Act
+      await pump(tester);
+
+      // Assert
+      expect(tester.getSize(find.byType(TextField)).height, 48);
+      final border =
+          textField(tester).decoration!.enabledBorder! as OutlineInputBorder;
+      expect(border.borderRadius, BorderRadius.circular(HikaRadii.full));
+      expect(border.borderSide, BorderSide.none);
+    });
+
+    testWidgets('should use primary border when focused', (tester) async {
+      // Arrange + Act
+      await pump(tester);
+
+      // Assert
+      final border =
+          textField(tester).decoration!.focusedBorder! as OutlineInputBorder;
+      expect(border.borderSide.color, HikaColors.light.primary);
+      expect(border.borderSide.width, 1.5);
+    });
+
+    testWidgets('should show placeholder when text is empty', (tester) async {
+      // Arrange + Act
+      await pump(tester);
+
+      // Assert
+      expect(find.text(placeholder), findsOneWidget);
+    });
+
+    testWidgets('should hide clear button when text is empty', (tester) async {
+      // Arrange + Act
+      await pump(tester);
+
+      // Assert
+      expect(clearButton(), findsNothing);
+    });
+
+    testWidgets('should show clear button when text is not empty', (
+      tester,
+    ) async {
+      // Arrange
+      await pump(tester);
+
+      // Act
+      await tester.enterText(find.byType(TextField), 'فطير');
+      await tester.pump();
+
+      // Assert
+      expect(clearButton(), findsOneWidget);
+    });
+
+    testWidgets('should give the clear button a 40 square', (tester) async {
+      // Arrange
+      controller.text = 'فطير';
+      await pump(tester);
+
+      // Act
+      final size = tester.getSize(clearButton());
+
+      // Assert
+      expect(size, const Size.square(40));
+    });
+
+    testWidgets('should empty the text when clear is tapped', (tester) async {
+      // Arrange
+      controller.text = 'فطير';
+      await pump(tester);
+
+      // Act
+      await tester.tap(clearButton());
+      await tester.pump();
+
+      // Assert
+      expect(controller.text, isEmpty);
+      expect(clearButton(), findsNothing);
+    });
+
+    testWidgets('should call onChanged with empty text when clear is tapped', (
+      tester,
+    ) async {
+      // Arrange
+      controller.text = 'فطير';
+      final changes = <String>[];
+      await pump(tester, onChanged: changes.add);
+
+      // Act
+      await tester.tap(clearButton());
+      await tester.pump();
+
+      // Assert
+      expect(changes, ['']);
+    });
+
+    testWidgets('should name the text field with semanticLabel when rendered', (
+      tester,
+    ) async {
+      // Arrange
+      final handle = tester.ensureSemantics();
+      await pump(tester);
+
+      // Act
+      final node = tester.getSemantics(find.byType(TextField));
+
+      // Assert
+      // The placeholder is read after the name, as an example.
+      expect(node.label, '$semanticLabel\n$placeholder');
+      expect(node.flagsCollection.isTextField, isTrue);
+      handle.dispose();
+    });
+
+    testWidgets('should expose clear as a labeled button when there is text', (
+      tester,
+    ) async {
+      // Arrange
+      final handle = tester.ensureSemantics();
+      controller.text = 'فطير';
+      await pump(tester);
+
+      // Act + Assert
+      expect(
+        tester.getSemantics(clearButton()),
+        matchesSemantics(
+          label: 'مسح البحث',
+          isButton: true,
+          hasEnabledState: true,
+          isEnabled: true,
+          hasTapAction: true,
+        ),
+      );
+      handle.dispose();
+    });
+
+    testWidgets('should show disabled reason and block input when disabled', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, disabledReason: reason);
+
+      // Assert
+      expect(find.text(reason), findsOneWidget);
+      expect(find.text(placeholder), findsNothing);
+      expect(textField(tester).enabled, isFalse);
+    });
+
+    testWidgets('should hide clear button when disabled with text', (
+      tester,
+    ) async {
+      // Arrange
+      controller.text = 'فطير';
+
+      // Act
+      await pump(tester, disabledReason: reason);
+
+      // Assert
+      expect(clearButton(), findsNothing);
+    });
+  });
+}
````
