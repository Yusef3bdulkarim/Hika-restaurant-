# design_system-06-05 — `HikaButton.dangerTonal`

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Dialogs (06-06) need a filled destructive button («تسجيل الخروج», «حذف العنوان»): `errorBg` fill, `errorFg` text, full width (decision 3).
- The existing `HikaButton.danger` is transparent and hugs its label, so it can't be that button.

## Assumptions
- Pressed: the design has no pressed color and no darker `errorBg` token exists, so the background stays `errorBg` and the `HikaPressable` scale (0.97) is the only press feedback.
- Disabled = same as primary (`surfaceMuted` / `textDisabled`): it's a filled button, so it should look like the other filled one.
- `size` param (52 / 48) like primary: dialog buttons are 52 (`large`).
- No `icon` and no `price`: the design's dialog buttons have neither.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| New variant + named ctor in `HikaButton` | Separate `HikaDangerButton` · `filled: true` flag on `.danger` | Gets loading, disabled reason, press, semantics and sizes for free; a flag would mix two shapes in one ctor | `HikaButton` grows to 5 variants |
| Added to `_fillsWidth` | Caller wraps it in a full-width box | Same rule as primary / secondary: filled buttons fill | — |
| Pressed = same bg | Use `errorFg` at low alpha · add a token | No design value; inventing a color breaks "token-only" | Less press feedback than primary |

## Thinking steps
1. Read decision 3 + `HO-C-Overlays`: `#FDECEC` (`errorBg`) bg, `#C4161C` (`errorFg`) text, 52 high, radius full, 15/600.
2. Check `HikaButton`: variants are an enum + a `switch` in `_ButtonStyle.of` → one enum value, one ctor, two `switch` rows, one `_fillsWidth` line.
3. Tests for colors, width, disabled, pressed, large size; then 5 mutations (no fill, disabled bg, pressed color, text color, no `size` param): each failed a test.

## Files
- `lib/core/widgets/hika_button.dart` — `dangerTonal` variant, ctor, style rows, fills width
- `lib/core/dev/design_gallery/control_sections.dart` — 2 samples in `Buttons` (large enabled, disabled)
- `test/core/widgets/hika_button_test.dart` — 5 new tests

## Principles & patterns
- **Open for extension via enum + exhaustive `switch`** — adding a variant makes the compiler point at every place that needs a row — overkill to make variants pluggable classes for 5 fixed design variants.
- **Named constructors per variant** — each one only accepts the params that variant supports (no `price` on danger) — overkill if all variants took the same params.

## Tests
- `should use errorBg and errorFg when variant is dangerTonal` — the design colors.
- `should fill the width when variant is dangerTonal` — dialog buttons are full width.
- `should use disabled colors when dangerTonal is disabled` — filled disabled look.
- `should keep errorBg when dangerTonal is pressed` — locks the "no pressed color" choice.
- `should be 52 high when dangerTonal size is large` — dialog size.
- Not tested again: loading, reason, semantics, press scale — shared code, already tested on the other variants.

## Quiz
1. Why didn't adding the enum value compile until the `switch` got its rows? What does that protect?
2. Why a new named ctor and not a `filled` flag on `HikaButton.danger`?
3. Why does the disabled `dangerTonal` look like the disabled primary and not like the disabled danger?
4. What feedback does the user get on press, given the background doesn't change?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Same as the task commit. -->

````diff
diff --git a/lib/core/dev/design_gallery/control_sections.dart b/lib/core/dev/design_gallery/control_sections.dart
index 2bae2f9..89ed0b1 100644
--- a/lib/core/dev/design_gallery/control_sections.dart
+++ b/lib/core/dev/design_gallery/control_sections.dart
@@ -87,6 +87,14 @@ class ButtonsSection extends StatelessWidget {
             disabledReason: 'بدأ تحضير الطلب',
           ),
           gap,
+          HikaButton.dangerTonal(
+            label: 'تسجيل الخروج',
+            size: HikaButtonSize.large,
+            onPressed: _noop,
+          ),
+          gap,
+          HikaButton.dangerTonal(label: 'حذف العنوان', onPressed: null),
+          gap,
           Wrap(
             children: [
               HikaIconButton.neutral(
diff --git a/lib/core/widgets/hika_button.dart b/lib/core/widgets/hika_button.dart
index e440106..15d1c44 100644
--- a/lib/core/widgets/hika_button.dart
+++ b/lib/core/widgets/hika_button.dart
@@ -9,7 +9,7 @@ import 'hika_icon.dart';
 import 'hika_pressable.dart';
 import 'hika_spinner.dart';
 
-enum HikaButtonVariant { primary, secondary, text, danger }
+enum HikaButtonVariant { primary, secondary, text, danger, dangerTonal }
 
 /// Height: [large] 52 for fixed bottom buttons, [medium] 48 everywhere else.
 enum HikaButtonSize {
@@ -24,7 +24,9 @@ enum HikaButtonSize {
 
 /// The app's text button (design `M1-Buttons`).
 ///
-/// - [HikaButton.primary] and [HikaButton.secondary] fill the width they get.
+/// - [HikaButton.primary], [HikaButton.secondary] and [HikaButton.dangerTonal]
+///   fill the width they get. [HikaButton.dangerTonal] is the destructive action
+///   of a dialog (design `HO-C-Overlays`).
 /// - [HikaButton.text] and [HikaButton.danger] hug their label and are always 48.
 ///
 /// A null `onPressed` disables it. A [disabledReason] is then shown under it
@@ -78,6 +80,17 @@ class HikaButton extends StatelessWidget {
        size = HikaButtonSize.medium,
        price = null;
 
+  const HikaButton.dangerTonal({
+    required this.label,
+    required this.onPressed,
+    this.size = HikaButtonSize.medium,
+    this.isLoading = false,
+    this.disabledReason,
+    super.key,
+  }) : variant = HikaButtonVariant.dangerTonal,
+       icon = null,
+       price = null;
+
   final String label;
   final VoidCallback? onPressed;
   final HikaButtonVariant variant;
@@ -91,7 +104,8 @@ class HikaButton extends StatelessWidget {
 
   bool get _fillsWidth =>
       variant == HikaButtonVariant.primary ||
-      variant == HikaButtonVariant.secondary;
+      variant == HikaButtonVariant.secondary ||
+      variant == HikaButtonVariant.dangerTonal;
 
   @override
   Widget build(BuildContext context) {
@@ -278,6 +292,15 @@ class _ButtonStyle {
         background: pressed ? c.errorBg : Colors.transparent,
         foreground: c.errorFg,
       ),
+      HikaButtonVariant.dangerTonal when !enabled => _ButtonStyle(
+        background: c.surfaceMuted,
+        foreground: c.textDisabled,
+      ),
+      // No pressed color in the design: the press scale is the feedback.
+      HikaButtonVariant.dangerTonal => _ButtonStyle(
+        background: c.errorBg,
+        foreground: c.errorFg,
+      ),
     };
   }
 
diff --git a/test/core/widgets/hika_button_test.dart b/test/core/widgets/hika_button_test.dart
index 446c15c..af95b1a 100644
--- a/test/core/widgets/hika_button_test.dart
+++ b/test/core/widgets/hika_button_test.dart
@@ -136,6 +136,19 @@ void main() {
       },
     );
 
+    testWidgets('should use errorBg and errorFg when variant is dangerTonal', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, HikaButton.dangerTonal(label: label, onPressed: noop));
+
+      // Assert
+      expect(
+        (decoration(tester).color, labelColor(tester)),
+        (colors.errorBg, colors.errorFg),
+      );
+    });
+
     testWidgets('should use pressed background when pointer is down', (
       tester,
     ) async {
@@ -222,6 +235,53 @@ void main() {
       );
     });
 
+    testWidgets('should use disabled colors when dangerTonal is disabled', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const HikaButton.dangerTonal(label: label, onPressed: null),
+      );
+
+      // Assert
+      expect(
+        (decoration(tester).color, labelColor(tester)),
+        (colors.surfaceMuted, colors.textDisabled),
+      );
+    });
+
+    testWidgets('should keep errorBg when dangerTonal is pressed', (
+      tester,
+    ) async {
+      // Arrange
+      await pump(tester, HikaButton.dangerTonal(label: label, onPressed: noop));
+
+      // Act
+      await tester.startGesture(tester.getCenter(body()));
+      await tester.pump();
+
+      // Assert
+      expect(decoration(tester).color, colors.errorBg);
+    });
+
+    testWidgets('should be 52 high when dangerTonal size is large', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaButton.dangerTonal(
+          label: label,
+          size: HikaButtonSize.large,
+          onPressed: noop,
+        ),
+      );
+
+      // Assert
+      expect(tester.getSize(body()).height, 52);
+    });
+
     testWidgets('should center reason when primary is disabled', (
       tester,
     ) async {
@@ -340,6 +400,16 @@ void main() {
       expect(tester.getSize(body()).width, width);
     });
 
+    testWidgets('should fill the width when variant is dangerTonal', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, HikaButton.dangerTonal(label: label, onPressed: noop));
+
+      // Assert
+      expect(tester.getSize(body()).width, width);
+    });
+
     testWidgets('should hug content when variant is text', (tester) async {
       // Arrange + Act
       await pump(tester, HikaButton.text(label: label, onPressed: noop));
````
