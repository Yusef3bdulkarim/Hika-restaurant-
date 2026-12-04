# design_system-04-08 — Review fixes (sub-feature 04)

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- `@code-reviewer` on the whole branch: PASS with nits. You picked: fix 1 (counter eats taps), 2 option (a) (search disabled with text), 3 (`onSubmitted`), 4 (clear 48), and the missing button tests.

## Assumptions
- Disabled search with text: the reason replaces the text on screen; the text stays in the caller's controller and comes back when enabled (your choice a).
- The clear button has no visible circle, so the 48 touch area changes nothing visually: icon center = 40/2 + 4 padding = 48/2.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `IgnorePointer` on the counter | move the counter out of the `Stack` | One wrapper, the layout stays the same | none |
| Disabled search → `TextField(controller: null)` (Flutter makes an empty inner one) | (b) caller clears the controller first / a separate `Text` widget for the reason | The hint already has the right style and position; no new widget; the caller's text is untouched | `TextField` swaps controllers when enabled changes (Flutter supports it) |
| `onSubmitted` param | `TextInputAction.done` | Search needs the search key (the reviewer's pick too) | One more param |
| Clear touch area 48, no end padding | keep 40 (design) as an exception | Project rule: every tap target ≥ 48; the visual stays the same | none |

## Thinking steps
1. Sort the review: real bugs (1-4) vs. nits vs. test gaps.
2. For each fix, write the test first in mind: what would the user feel? (tap does nothing, missing reason, dead key).
3. Fix, then break the fix on purpose: each test must fail.
4. Button test gaps: one test per missing row of the design table (text/danger disabled, reason alignment, track opacity).

## Files
- `lib/core/widgets/hika_multiline_field.dart` — `IgnorePointer` around the counter.
- `lib/core/widgets/hika_search_field.dart` — reason over typed text, `onSubmitted`, clear 48.
- `test/core/widgets/hika_multiline_field_test.dart` — tap on the counter focuses the field.
- `test/core/widgets/hika_search_field_test.dart` — 4 new tests, clear size 40 → 48.
- `test/core/widgets/hika_button_test.dart` — 6 new tests (no code change in the button).

## Principles & patterns
- **Decorative overlays never take hits** — `IgnorePointer` on anything drawn over an input — overkill when the overlay is meant to be tapped.
- **Status must not live in a placeholder** — fixed here by hiding the text while disabled — overkill if the status can never meet typed text.
- **Test every row of a design table** — a swapped value (0.3 ↔ 0.2) must fail a test — overkill for values the design doesn't specify.

## Tests
- `should focus the field when the counter is tapped` — uses `tapAt` (a plain `tap` warns because the counter no longer takes hits).
- Search: reason instead of typed text · text kept in controller · text back when enabled · search key calls `onSubmitted` · clear is 48.
- Button: text / danger disabled colors · primary reason centered · text reason start + 16 (RTL = right) · track 30 % primary / 20 % secondary.
- Not done (nits, your call later): field error read again on focus (check with TalkBack), counter over max from code, multiline error border test, `enabled` on password / multiline (add in E3 if login needs it).
- Mutations: 9, all caught.

## Quiz
1. Why does a `Text` in a `Stack` block taps to the `TextField` under it?
2. Why `controller: null` and not `controller.clear()` when disabled?
3. Why did the clear icon not move when the touch area went from 40 to 48?
4. Which test would catch swapping the 0.3 and 0.2 track opacities, and why didn't the old tests?

## Diff
````diff
diff --git a/lib/core/widgets/hika_multiline_field.dart b/lib/core/widgets/hika_multiline_field.dart
index 511e4e3..22c8d70 100644
--- a/lib/core/widgets/hika_multiline_field.dart
+++ b/lib/core/widgets/hika_multiline_field.dart
@@ -75,17 +75,20 @@ class HikaMultilineField extends StatelessWidget {
           PositionedDirectional(
             start: HikaSpacing.lg,
             bottom: _counterBottom,
-            child: ListenableBuilder(
-              listenable: controller,
-              builder: (context, _) => Text(
-                l10n.fieldCounter(
-                  '${controller.text.characters.length}',
-                  '$maxLength',
-                ),
-                textDirection: TextDirection.ltr,
-                style: context.textStyles.micro.copyWith(
-                  fontWeight: FontWeight.w400,
-                  color: colors.textSecondary,
+            child: IgnorePointer(
+              // Taps on the counter reach the field under it.
+              child: ListenableBuilder(
+                listenable: controller,
+                builder: (context, _) => Text(
+                  l10n.fieldCounter(
+                    '${controller.text.characters.length}',
+                    '$maxLength',
+                  ),
+                  textDirection: TextDirection.ltr,
+                  style: context.textStyles.micro.copyWith(
+                    fontWeight: FontWeight.w400,
+                    color: colors.textSecondary,
+                  ),
                 ),
               ),
             ),
diff --git a/lib/core/widgets/hika_search_field.dart b/lib/core/widgets/hika_search_field.dart
index 53ec2ce..811d7d9 100644
--- a/lib/core/widgets/hika_search_field.dart
+++ b/lib/core/widgets/hika_search_field.dart
@@ -13,7 +13,9 @@ import 'hika_pressable.dart';
 ///
 /// [semanticLabel] names the field for screen readers (there is no visible label).
 /// A non-null [disabledReason] disables the field and shows the reason in place
-/// of the [placeholder] (e.g. «البحث غير متاح دون إنترنت»).
+/// of the [placeholder] and of any typed text (e.g. «البحث غير متاح دون إنترنت»).
+/// The typed text stays in [controller] and comes back when the field is enabled.
+/// [onSubmitted] runs on the keyboard's search key.
 ///
 /// The caller owns [controller] and disposes it. The clear button empties it and
 /// calls [onChanged] with `''`.
@@ -24,6 +26,7 @@ class HikaSearchField extends StatelessWidget {
     this.placeholder,
     this.disabledReason,
     this.onChanged,
+    this.onSubmitted,
     super.key,
   });
 
@@ -32,9 +35,9 @@ class HikaSearchField extends StatelessWidget {
   final String? placeholder;
   final String? disabledReason;
   final ValueChanged<String>? onChanged;
+  final ValueChanged<String>? onSubmitted;
 
   static const _searchIconSize = 22.0;
-  static const _clearSize = 40.0;
   static const _clearIconSize = 20.0;
 
   /// (48 field − 24 line height) / 2.
@@ -62,9 +65,12 @@ class HikaSearchField extends StatelessWidget {
         return Semantics(
           label: semanticLabel,
           child: TextField(
-            controller: controller,
+            // Disabled: an empty inner controller, so the reason (a hint) shows
+            // even when the user had typed. Our controller keeps the text.
+            controller: enabled ? controller : null,
             enabled: enabled,
             onChanged: onChanged,
+            onSubmitted: onSubmitted,
             textInputAction: TextInputAction.search,
             style: hikaFieldTextStyle(context, enabled: enabled),
             cursorColor: colors.primary,
@@ -99,19 +105,18 @@ class HikaSearchField extends StatelessWidget {
               ),
               prefixIconConstraints: const BoxConstraints(),
               suffixIcon: hasText && enabled
-                  ? Padding(
-                      padding: const EdgeInsetsDirectional.only(end: 4),
-                      child: HikaPressable(
-                        onTap: _clear,
-                        semanticLabel: AppLocalizations.of(context).searchClear,
-                        builder: (context, _) => SizedBox.square(
-                          dimension: _clearSize,
-                          child: Center(
-                            child: HikaIcon(
-                              HikaIcons.clear,
-                              size: _clearIconSize,
-                              color: colors.textSecondary,
-                            ),
+                  // 48 touch area flush with the end: the icon center stays
+                  // where the design's 40 button + 4 padding puts it.
+                  ? HikaPressable(
+                      onTap: _clear,
+                      semanticLabel: AppLocalizations.of(context).searchClear,
+                      builder: (context, _) => SizedBox.square(
+                        dimension: HikaSpacing.minTouchTarget,
+                        child: Center(
+                          child: HikaIcon(
+                            HikaIcons.clear,
+                            size: _clearIconSize,
+                            color: colors.textSecondary,
                           ),
                         ),
                       ),
diff --git a/test/core/widgets/hika_button_test.dart b/test/core/widgets/hika_button_test.dart
index 4523e96..446c15c 100644
--- a/test/core/widgets/hika_button_test.dart
+++ b/test/core/widgets/hika_button_test.dart
@@ -193,6 +193,77 @@ void main() {
       expect(side(tester).color, colors.border);
     });
 
+    testWidgets('should use disabled text color when text is disabled', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, const HikaButton.text(label: label, onPressed: null));
+
+      // Assert
+      expect(
+        (decoration(tester).color, labelColor(tester)),
+        (Colors.transparent, colors.textDisabled),
+      );
+    });
+
+    testWidgets('should use disabled text color when danger is disabled', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const HikaButton.danger(label: label, onPressed: null),
+      );
+
+      // Assert
+      expect(
+        (decoration(tester).color, labelColor(tester)),
+        (Colors.transparent, colors.textDisabled),
+      );
+    });
+
+    testWidgets('should center reason when primary is disabled', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const HikaButton.primary(
+          label: label,
+          onPressed: null,
+          disabledReason: reason,
+        ),
+      );
+
+      // Assert
+      expect(
+        tester.widget<Text>(find.text(reason)).textAlign,
+        TextAlign.center,
+      );
+    });
+
+    testWidgets('should start reason 16 in when text is disabled', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const HikaButton.text(
+          label: label,
+          onPressed: null,
+          disabledReason: reason,
+        ),
+      );
+
+      // Assert
+      // RTL: the start side is the right.
+      expect(
+        tester.getTopRight(find.text(reason)).dx,
+        tester.getTopRight(find.byType(HikaButton)).dx - 16,
+      );
+      expect(tester.widget<Text>(find.text(reason)).textAlign, TextAlign.start);
+    });
+
     testWidgets(
       'should show reason under the button when disabled with a reason',
       (tester) async {
@@ -355,6 +426,46 @@ void main() {
       );
     });
 
+    testWidgets('should use a 30 % spinner track when primary is loading', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaButton.primary(label: label, onPressed: noop, isLoading: true),
+      );
+
+      // Assert
+      expect(
+        tester
+            .widget<CircularProgressIndicator>(
+              find.byType(CircularProgressIndicator),
+            )
+            .backgroundColor,
+        colors.onPrimary.withValues(alpha: 0.3),
+      );
+    });
+
+    testWidgets('should use a 20 % spinner track when secondary is loading', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaButton.secondary(label: label, onPressed: noop, isLoading: true),
+      );
+
+      // Assert
+      expect(
+        tester
+            .widget<CircularProgressIndicator>(
+              find.byType(CircularProgressIndicator),
+            )
+            .backgroundColor,
+        colors.textPrimary.withValues(alpha: 0.2),
+      );
+    });
+
     testWidgets('should keep the same width when loading', (tester) async {
       // Arrange: text hugs its label, so its width depends on the label.
       await pump(tester, HikaButton.text(label: label, onPressed: noop));
diff --git a/test/core/widgets/hika_multiline_field_test.dart b/test/core/widgets/hika_multiline_field_test.dart
index 0734851..453aeda 100644
--- a/test/core/widgets/hika_multiline_field_test.dart
+++ b/test/core/widgets/hika_multiline_field_test.dart
@@ -47,6 +47,26 @@ void main() {
       expect(find.text('0/$maxLength'), findsOneWidget);
     });
 
+    testWidgets('should focus the field when the counter is tapped', (
+      tester,
+    ) async {
+      // Arrange
+      await pump(tester);
+
+      // Act
+      await tester.tapAt(tester.getCenter(find.text('0/$maxLength')));
+      await tester.pump();
+
+      // Assert
+      expect(
+        tester
+            .widget<EditableText>(find.byType(EditableText))
+            .focusNode
+            .hasFocus,
+        isTrue,
+      );
+    });
+
     testWidgets('should update counter when text changes', (tester) async {
       // Arrange
       await pump(tester);
diff --git a/test/core/widgets/hika_search_field_test.dart b/test/core/widgets/hika_search_field_test.dart
index 5848fb7..1f56dfc 100644
--- a/test/core/widgets/hika_search_field_test.dart
+++ b/test/core/widgets/hika_search_field_test.dart
@@ -21,6 +21,7 @@ void main() {
     WidgetTester tester, {
     String? disabledReason,
     ValueChanged<String>? onChanged,
+    ValueChanged<String>? onSubmitted,
   }) => tester.pumpWidget(
     MaterialApp(
       theme: HikaTheme.light(),
@@ -38,6 +39,7 @@ void main() {
                 placeholder: placeholder,
                 disabledReason: disabledReason,
                 onChanged: onChanged,
+                onSubmitted: onSubmitted,
               ),
             ],
           ),
@@ -105,7 +107,7 @@ void main() {
       expect(clearButton(), findsOneWidget);
     });
 
-    testWidgets('should give the clear button a 40 square', (tester) async {
+    testWidgets('should give the clear button a 48 touch area', (tester) async {
       // Arrange
       controller.text = 'فطير';
       await pump(tester);
@@ -114,7 +116,7 @@ void main() {
       final size = tester.getSize(clearButton());
 
       // Assert
-      expect(size, const Size.square(40));
+      expect(size, const Size.square(48));
     });
 
     testWidgets('should empty the text when clear is tapped', (tester) async {
@@ -210,5 +212,62 @@ void main() {
       // Assert
       expect(clearButton(), findsNothing);
     });
+
+    testWidgets('should show reason instead of typed text when disabled', (
+      tester,
+    ) async {
+      // Arrange
+      controller.text = 'فطير';
+
+      // Act
+      await pump(tester, disabledReason: reason);
+
+      // Assert
+      expect(find.text(reason), findsOneWidget);
+      expect(find.text('فطير'), findsNothing);
+    });
+
+    testWidgets('should keep typed text in the controller when disabled', (
+      tester,
+    ) async {
+      // Arrange
+      controller.text = 'فطير';
+
+      // Act
+      await pump(tester, disabledReason: reason);
+
+      // Assert
+      expect(controller.text, 'فطير');
+    });
+
+    testWidgets('should show typed text again when enabled after disabled', (
+      tester,
+    ) async {
+      // Arrange
+      controller.text = 'فطير';
+      await pump(tester, disabledReason: reason);
+
+      // Act
+      await pump(tester);
+
+      // Assert
+      expect(find.text('فطير'), findsOneWidget);
+    });
+
+    testWidgets('should call onSubmitted when the search key is pressed', (
+      tester,
+    ) async {
+      // Arrange
+      final submitted = <String>[];
+      await pump(tester, onSubmitted: submitted.add);
+      await tester.enterText(find.byType(TextField), 'فطير');
+
+      // Act
+      await tester.testTextInput.receiveAction(TextInputAction.search);
+      await tester.pump();
+
+      // Assert
+      expect(submitted, ['فطير']);
+    });
   });
 }
````
