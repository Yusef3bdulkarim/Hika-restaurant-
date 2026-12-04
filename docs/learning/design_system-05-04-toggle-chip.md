# design_system-05-04 — `HikaToggleChip`

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Pick-many choices (rating reasons «الطعم / التغليف / المندوب», later filters) need a pill that shows "selected" by shape too, not only color.

## Assumptions
- Source: `HO-C-Controls` «Chips متعددة» (`M1-Selections` has no toggle chip).
- No disabled state: the design draws none → `onTap` is required (not nullable). Add a disabled look only when a screen needs it.
- Label 14/500 = the `label` token; selected 14/600 is a one-off `copyWith` (one use → no token yet).
- Width hugs the text (CSS `inline-flex`); a long label wraps inside the pill (`Flexible`) instead of overflowing.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `onTap` required | Nullable like the choice chip | No design for disabled; a null would draw an undefined look | Breaking change if a disabled chip is needed later |
| Semantics `checked` without `inMutuallyExclusiveGroup` | Material `FilterChip` | Same look/press path as the choice chip (`HikaPressable`); `FilterChip` has its own sizes and ink | We own ~70 lines |
| Check icon only when selected (not hidden with opacity) | Always laid out, faded | Design: the pill grows when the check appears | Neighbours in a `Wrap` move a little on tap |
| `fontWeight: selected ? w600 : null` in one `copyWith` | Two style branches | `copyWith(null)` keeps the token's weight; one place to read | none |

## Thinking steps
1. Find the design: not in `M1-Selections`, found in `HO-C-Controls` (min 48, padding 0 14, gap 6, check 16).
2. Reuse what 05-02 and 05-03 added: `HikaIcons.check`, `HikaPressable(checked:)`.
3. Leave out what the design doesn't show (disabled, pressed colors).
4. Gallery: a `Wrap` under the choice chips, like the design's flex-wrap row.
5. Mutations (restored from backup): check always shown, border 1, no `checked`, no min height, weight 500 — each failed a test.

## Files
- `lib/core/widgets/hika_toggle_chip.dart` — the pill
- `lib/core/dev/design_gallery/selection_sections.dart` — toggle row in `ChipsSection`
- `test/core/widgets/hika_toggle_chip_test.dart` — 6 tests

## Principles & patterns
- **YAGNI** — no disabled state until a screen needs it — would be wrong to skip if the design showed one.
- **Never color only (WCAG 1.4.1)** — the check mark + thicker border carry "selected" — overkill nowhere: it's a hard rule in this design.
- **Reuse small building blocks** — `HikaPressable` + `HikaIcon` — a shared "chip base" would be overkill with two chips that look different.

## Tests
- `should show check icon when selected` / `should not show check icon when not selected` — split from the plan's single test (one behavior per test).
- `should use tint bg and 1.5 primary border when selected` — not in the plan list; covers bg, border and 600 label.
- `should be 48 high`, `should call onTap when tapped`.
- `should expose checked semantics when selected` — checked, and **not** in a mutually exclusive group (pick-many).
- Not tested: gap 6 and padding 14 (visual, gallery check).

## Quiz
1. Why is `onTap` required here but nullable in `HikaChoiceChip`?
2. What does `inMutuallyExclusiveGroup` change for a TalkBack user, and why is it false here?
3. Why `Flexible` around the `Text` inside a `Row(mainAxisSize: min)`?
4. What does `TextStyle.copyWith(fontWeight: null)` do?
5. Why split "check only when selected" into two tests?

## Diff

````diff
diff --git a/lib/core/dev/design_gallery/selection_sections.dart b/lib/core/dev/design_gallery/selection_sections.dart
index 879eb54..f965cfe 100644
--- a/lib/core/dev/design_gallery/selection_sections.dart
+++ b/lib/core/dev/design_gallery/selection_sections.dart
@@ -2,9 +2,11 @@ import 'package:flutter/material.dart';
 
 import '../../theme/hika_spacing.dart';
 import '../../widgets/hika_choice_chip.dart';
+import '../../widgets/hika_toggle_chip.dart';
 import 'gallery_section.dart';
 
 /// Choice chips: normal, selected, unavailable; with and without a caption.
+/// Toggle chips: selected (with check) and not.
 /// Labels are the design's Arabic examples.
 class ChipsSection extends StatelessWidget {
   const ChipsSection({super.key});
@@ -57,6 +59,16 @@ class ChipsSection extends StatelessWidget {
               onTap: _noop,
             ),
           ]),
+          SizedBox(height: HikaSpacing.md),
+          Wrap(
+            spacing: HikaSpacing.sm,
+            runSpacing: HikaSpacing.sm,
+            children: [
+              HikaToggleChip(label: 'الطعم', selected: true, onTap: _noop),
+              HikaToggleChip(label: 'التغليف', selected: false, onTap: _noop),
+              HikaToggleChip(label: 'المندوب', selected: true, onTap: _noop),
+            ],
+          ),
         ],
       ),
     );
diff --git a/lib/core/widgets/hika_toggle_chip.dart b/lib/core/widgets/hika_toggle_chip.dart
new file mode 100644
index 0000000..d588671
--- /dev/null
+++ b/lib/core/widgets/hika_toggle_chip.dart
@@ -0,0 +1,70 @@
+import 'package:flutter/material.dart';
+
+import '../theme/hika_radii.dart';
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import 'hika_icon.dart';
+import 'hika_pressable.dart';
+
+/// A pick-many pill (design `HO-C-Controls`): rating reasons, filters.
+///
+/// The caller owns the selection: [selected] draws it, [onTap] reports the tap.
+/// Selected adds a check mark, so the state is never shown by color only.
+/// The design has no disabled look, so [onTap] is required.
+class HikaToggleChip extends StatelessWidget {
+  const HikaToggleChip({
+    required this.label,
+    required this.selected,
+    required this.onTap,
+    super.key,
+  });
+
+  final String label;
+  final bool selected;
+  final VoidCallback onTap;
+
+  static const _paddingX = 14.0;
+  static const _checkSize = 16.0;
+
+  @override
+  Widget build(BuildContext context) {
+    final c = context.colors;
+    final foreground = selected ? c.primaryDeep : c.textPrimary;
+
+    return HikaPressable(
+      onTap: onTap,
+      checked: selected,
+      builder: (context, _) => Container(
+        constraints: const BoxConstraints(
+          minHeight: HikaSpacing.minTouchTarget,
+        ),
+        padding: const EdgeInsets.symmetric(horizontal: _paddingX),
+        decoration: BoxDecoration(
+          color: selected ? c.primaryTint : c.surface,
+          borderRadius: BorderRadius.circular(HikaRadii.full),
+          border: selected
+              ? Border.all(color: c.primary, width: 1.5)
+              : Border.all(color: c.borderStrong),
+        ),
+        child: Row(
+          mainAxisSize: MainAxisSize.min,
+          spacing: HikaSpacing.inline,
+          children: [
+            if (selected)
+              HikaIcon(HikaIcons.check, size: _checkSize, color: foreground),
+            Flexible(
+              child: Text(
+                label,
+                // 14 / 600 is used only here, so no token yet.
+                style: context.textStyles.label.copyWith(
+                  color: foreground,
+                  fontWeight: selected ? FontWeight.w600 : null,
+                ),
+              ),
+            ),
+          ],
+        ),
+      ),
+    );
+  }
+}
diff --git a/test/core/widgets/hika_toggle_chip_test.dart b/test/core/widgets/hika_toggle_chip_test.dart
new file mode 100644
index 0000000..0af1ec4
--- /dev/null
+++ b/test/core/widgets/hika_toggle_chip_test.dart
@@ -0,0 +1,125 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_icon.dart';
+import 'package:hika_app/core/widgets/hika_toggle_chip.dart';
+
+void main() {
+  const colors = HikaColors.light;
+  const label = 'الطعم';
+
+  void noop() {}
+
+  Future<void> pump(WidgetTester tester, HikaToggleChip chip) =>
+      tester.pumpWidget(
+        MaterialApp(
+          theme: HikaTheme.light(),
+          home: Directionality(
+            textDirection: TextDirection.rtl,
+            child: Center(child: chip),
+          ),
+        ),
+      );
+
+  Finder check() =>
+      find.byWidgetPredicate((w) => w is HikaIcon && w.icon == HikaIcons.check);
+
+  group('HikaToggleChip', () {
+    testWidgets('should show check icon when selected', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaToggleChip(label: label, selected: true, onTap: noop),
+      );
+
+      // Assert
+      expect(check(), findsOneWidget);
+      expect(tester.widget<HikaIcon>(check()).color, colors.primaryDeep);
+    });
+
+    testWidgets('should not show check icon when not selected', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaToggleChip(label: label, selected: false, onTap: noop),
+      );
+
+      // Assert
+      expect(check(), findsNothing);
+    });
+
+    testWidgets('should use tint bg and 1.5 primary border when selected', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaToggleChip(label: label, selected: true, onTap: noop),
+      );
+
+      // Assert
+      final box =
+          tester.widget<Container>(find.byType(Container)).decoration!
+              as BoxDecoration;
+      expect(box.color, colors.primaryTint);
+      expect(box.border, Border.all(color: colors.primary, width: 1.5));
+      final style = tester.widget<Text>(find.text(label)).style!;
+      expect(style.color, colors.primaryDeep);
+      expect(style.fontWeight, FontWeight.w600);
+    });
+
+    testWidgets('should be 48 high', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaToggleChip(label: label, selected: false, onTap: noop),
+      );
+
+      // Assert
+      expect(tester.getSize(find.byType(HikaToggleChip)).height, 48);
+    });
+
+    testWidgets('should call onTap when tapped', (tester) async {
+      // Arrange
+      var taps = 0;
+      await pump(
+        tester,
+        HikaToggleChip(label: label, selected: false, onTap: () => taps++),
+      );
+
+      // Act
+      await tester.tap(find.text(label));
+
+      // Assert
+      expect(taps, 1);
+    });
+
+    testWidgets('should expose checked semantics when selected', (
+      tester,
+    ) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pump(
+        tester,
+        HikaToggleChip(label: label, selected: true, onTap: noop),
+      );
+
+      // Assert: pick-many, so not in a mutually exclusive group.
+      expect(
+        tester.getSemantics(find.byType(HikaToggleChip)),
+        isSemantics(
+          label: label,
+          isButton: true,
+          hasCheckedState: true,
+          isChecked: true,
+          isInMutuallyExclusiveGroup: false,
+          hasTapAction: true,
+        ),
+      );
+      semantics.dispose();
+    });
+  });
+}
````
