# design_system-05-05 — HikaCheckRow

## Problem
- Add-ons on the item sheet need a pick-many row: checkbox + title + price, whole row tappable, and a sold-out state with a reason.

## Assumptions
- Row bg is transparent when idle (design shows `#FFFFFF` on a white card = same thing); only pressed gets `surfaceMuted`.
- `unavailableReason` is shown only when `onChanged` is null (the design shows it only on the sold-out row).
- Unavailable + `value: true` (not in the design) draws the empty muted box, like the choice chip.
- Check stroke 2.25 instead of 2.5 (accepted in plan assumption 1).

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Custom row on `HikaPressable` | Material `CheckboxListTile` | Box 24 / radius 6 / white check don't fit Material's 18 box; `HikaPressable` already gives press scale, pressed bg, checked semantics | ~150 lines we own |
| `onChanged: ValueChanged<bool>?` gets `!value` | `VoidCallback onTap` (like chips) | Same shape as Flutter `Checkbox`, caller doesn't re-read its own state | Different callback type from the chips |
| Semantics `checked = value && available` | pass `value` as is | Screen reader hears what the eye sees (empty box when sold out) | A caller bug (checked + sold out) is hidden instead of read out |
| Style table as a private class + record `switch` | `if`s in `build` | Same pattern as `HikaChoiceChip`: one place per state, compiler checks all 3 cases | One extra small class |
| Box radius 6 as a private const | New `HikaRadii` token | Used once; token on a 2nd use (same rule as 14/600 in the toggle chip) | If the radio card needs it, we move it |

## Thinking steps
1. Read the design markup (`M1-Selections`, add-ons block): 3 states, pressed bg, reason under the title.
2. Map each CSS value to a token (`borderInput`, `border`, `surfaceMuted`, `textDisabled`, `body` / `bodyStrong`, `caption`).
3. Reuse `HikaPressable` → whole-row tap, pressed flag, merged semantics for free.
4. Put the 3 states in one exhaustive `switch`; the box is its own small widget.
5. Gallery section + overflow test title, then tests + mutation checks (7 mutations, all caught).

## Files
- `lib/core/widgets/hika_check_row.dart` — the row, the 24 box, the state style table.
- `lib/core/dev/design_gallery/selection_sections.dart` — new `ChecksSection` (checked, unchecked, sold out).
- `lib/core/dev/design_gallery/design_gallery_page.dart` — adds the section.
- `test/core/dev/design_gallery/design_gallery_page_test.dart` — adds `Checks` to the overflow list.
- `test/core/widgets/hika_check_row_test.dart` — 9 widget tests.

## Principles & patterns
- **Composition over inheritance** — row = `HikaPressable` + `_CheckBox` + texts — overkill if there was only one tappable widget in the app.
- **Controlled component** — no state inside; the caller (later a Bloc) owns `value` — overkill never for design-system widgets.
- **Exhaustive `switch` on a record** — all (available, checked) cases are checked by the compiler — overkill for 2 states.
- **Null callback = disabled** — same rule as Flutter and our 04 widgets — no extra `enabled` flag to get out of sync.

## Tests
- `should call onChanged with true when unchecked row is tapped` / `with false when checked row is tapped at its edge` — both directions (one mutation `onChanged(false)` would pass a single test); edge tap proves the whole row is the target.
- `should show check in a primary box when checked` — check icon `onPrimary`, box `primary`, title 500.
- `should show empty outlined box when unchecked` — 1.5 `borderInput` on `surface`, no check.
- `should use pressed bg when pointer is down` — `surfaceMuted` while the finger is down.
- `should show reason and disabled colors when onChanged is null` / `should hide reason when onChanged is given`.
- `should be at least 56 high`.
- `should expose checked semantics with title and price` — one node, «checked», not in a mutually exclusive group.
- Not tested: press scale (covered by `HikaPressable` tests); RTL order (Row follows `Directionality`, no custom code).

## Quiz
1. Why does `onChanged` get `!value` instead of the row keeping its own `bool`?
2. What would break for TalkBack if `HikaPressable` didn't wrap everything in `MergeSemantics`?
3. Why do we need two tap tests instead of one?
4. When should the box radius 6 become a `HikaRadii` token?
5. Why is `checked` passed to semantics as `value && available` and not just `value`?

## Diff
````diff
diff --git a/lib/core/dev/design_gallery/design_gallery_page.dart b/lib/core/dev/design_gallery/design_gallery_page.dart
index e438e61..65d106b 100644
--- a/lib/core/dev/design_gallery/design_gallery_page.dart
+++ b/lib/core/dev/design_gallery/design_gallery_page.dart
@@ -31,6 +31,7 @@ class DesignGalleryPage extends StatelessWidget {
           ButtonsSection(),
           InputsSection(),
           ChipsSection(),
+          ChecksSection(),
         ],
       ),
     );
diff --git a/lib/core/dev/design_gallery/selection_sections.dart b/lib/core/dev/design_gallery/selection_sections.dart
index f965cfe..57a694a 100644
--- a/lib/core/dev/design_gallery/selection_sections.dart
+++ b/lib/core/dev/design_gallery/selection_sections.dart
@@ -1,6 +1,7 @@
 import 'package:flutter/material.dart';
 
 import '../../theme/hika_spacing.dart';
+import '../../widgets/hika_check_row.dart';
 import '../../widgets/hika_choice_chip.dart';
 import '../../widgets/hika_toggle_chip.dart';
 import 'gallery_section.dart';
@@ -90,3 +91,43 @@ class _ChipRow extends StatelessWidget {
     );
   }
 }
+
+/// Check rows: checked, unchecked, unavailable with a reason.
+/// Texts are the design's add-on examples.
+class ChecksSection extends StatelessWidget {
+  const ChecksSection({super.key});
+
+  static void _noop(bool _) {}
+
+  @override
+  Widget build(BuildContext context) {
+    return const GallerySection(
+      title: 'Checks',
+      child: Column(
+        crossAxisAlignment: CrossAxisAlignment.stretch,
+        spacing: HikaSpacing.sm,
+        children: [
+          HikaCheckRow(
+            title: 'بطاطس بالجبن',
+            trailing: '+45 ج.م',
+            value: true,
+            onChanged: _noop,
+          ),
+          HikaCheckRow(
+            title: 'صوص رانش',
+            trailing: '+30 ج.م',
+            value: false,
+            onChanged: _noop,
+          ),
+          HikaCheckRow(
+            title: 'بطاطس استريبس بالجبن',
+            trailing: '+60 ج.م',
+            value: false,
+            onChanged: null,
+            unavailableReason: 'نفد اليوم',
+          ),
+        ],
+      ),
+    );
+  }
+}
diff --git a/lib/core/widgets/hika_check_row.dart b/lib/core/widgets/hika_check_row.dart
new file mode 100644
index 0000000..4194e71
--- /dev/null
+++ b/lib/core/widgets/hika_check_row.dart
@@ -0,0 +1,165 @@
+import 'package:flutter/material.dart';
+
+import '../theme/hika_radii.dart';
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import 'hika_icon.dart';
+import 'hika_pressable.dart';
+
+/// A pick-many add-on row (design `M1-Selections`): checkbox, title, price.
+///
+/// The whole row is the tap target. The caller owns the value: [value] draws
+/// it, [onChanged] gets the opposite value on tap.
+/// A null [onChanged] means unavailable: disabled colors, and
+/// [unavailableReason] («نفد اليوم») is shown under the title.
+/// Title, reason and price are read as one checkbox node.
+class HikaCheckRow extends StatelessWidget {
+  const HikaCheckRow({
+    required this.title,
+    required this.value,
+    required this.onChanged,
+    this.trailing,
+    this.unavailableReason,
+    super.key,
+  });
+
+  final String title;
+
+  /// Price, already formatted (`l10n.money`).
+  final String? trailing;
+  final bool value;
+  final ValueChanged<bool>? onChanged;
+  final String? unavailableReason;
+
+  static const _minHeight = 56.0;
+
+  @override
+  Widget build(BuildContext context) {
+    final onChanged = this.onChanged;
+    final available = onChanged != null;
+    final style = _CheckRowStyle.of(
+      context,
+      available: available,
+      checked: value,
+    );
+    final trailing = this.trailing;
+    final reason = available ? null : unavailableReason;
+    // Unavailable draws an empty box, so screen readers hear the same.
+    final checked = value && available;
+
+    return HikaPressable(
+      onTap: available ? () => onChanged(!value) : null,
+      checked: checked,
+      builder: (context, pressed) => Container(
+        constraints: const BoxConstraints(minHeight: _minHeight),
+        padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.md),
+        decoration: BoxDecoration(
+          color: pressed ? context.colors.surfaceMuted : null,
+          borderRadius: BorderRadius.circular(HikaRadii.md),
+        ),
+        child: Row(
+          spacing: HikaSpacing.md,
+          children: [
+            _CheckBox(style: style, checked: checked),
+            Expanded(
+              child: Column(
+                mainAxisSize: MainAxisSize.min,
+                crossAxisAlignment: CrossAxisAlignment.start,
+                children: [
+                  Text(title, style: style.text),
+                  if (reason != null)
+                    Text(
+                      reason,
+                      style: context.textStyles.caption.copyWith(
+                        color: context.colors.textSecondary,
+                      ),
+                    ),
+                ],
+              ),
+            ),
+            if (trailing != null) Text(trailing, style: style.trailing),
+          ],
+        ),
+      ),
+    );
+  }
+}
+
+/// The 24 box: filled with a check, outlined, or muted when unavailable.
+class _CheckBox extends StatelessWidget {
+  const _CheckBox({required this.style, required this.checked});
+
+  final _CheckRowStyle style;
+  final bool checked;
+
+  static const _size = 24.0;
+  static const _checkSize = 16.0;
+
+  // 6 is used only here, so no radius token yet.
+  static const _radius = 6.0;
+
+  @override
+  Widget build(BuildContext context) {
+    return Container(
+      width: _size,
+      height: _size,
+      alignment: Alignment.center,
+      decoration: BoxDecoration(
+        color: style.boxFill,
+        borderRadius: BorderRadius.circular(_radius),
+        border: style.boxBorder,
+      ),
+      child: checked
+          ? HikaIcon(
+              HikaIcons.check,
+              size: _checkSize,
+              color: context.colors.onPrimary,
+            )
+          : null,
+    );
+  }
+}
+
+/// Colors and text for one state (rules table in `05-selections.md`).
+class _CheckRowStyle {
+  const _CheckRowStyle({
+    required this.boxFill,
+    required this.text,
+    required this.trailing,
+    this.boxBorder,
+  });
+
+  factory _CheckRowStyle.of(
+    BuildContext context, {
+    required bool available,
+    required bool checked,
+  }) {
+    final c = context.colors;
+    final t = context.textStyles;
+    return switch ((available: available, checked: checked)) {
+      // Unavailable wins over checked, same as the choice chip.
+      (available: false, checked: _) => _CheckRowStyle(
+        boxFill: c.surfaceMuted,
+        boxBorder: Border.all(color: c.border, width: 1.5),
+        text: t.body.copyWith(color: c.textDisabled),
+        trailing: t.body.copyWith(color: c.textDisabled),
+      ),
+      (available: true, checked: true) => _CheckRowStyle(
+        boxFill: c.primary,
+        text: t.bodyStrong.copyWith(color: c.textPrimary),
+        trailing: t.bodyStrong.copyWith(color: c.textPrimary),
+      ),
+      (available: true, checked: false) => _CheckRowStyle(
+        boxFill: c.surface,
+        boxBorder: Border.all(color: c.borderInput, width: 1.5),
+        text: t.body.copyWith(color: c.textPrimary),
+        trailing: t.body.copyWith(color: c.textSecondary),
+      ),
+    };
+  }
+
+  final Color boxFill;
+  final Border? boxBorder;
+  final TextStyle text;
+  final TextStyle trailing;
+}
diff --git a/test/core/dev/design_gallery/design_gallery_page_test.dart b/test/core/dev/design_gallery/design_gallery_page_test.dart
index 4e4db8e..d4d90dc 100644
--- a/test/core/dev/design_gallery/design_gallery_page_test.dart
+++ b/test/core/dev/design_gallery/design_gallery_page_test.dart
@@ -18,6 +18,7 @@ void main() {
       'Buttons',
       'Inputs',
       'Chips',
+      'Checks',
     ];
 
     // Smallest and largest supported widths, at the largest supported font scale.
diff --git a/test/core/widgets/hika_check_row_test.dart b/test/core/widgets/hika_check_row_test.dart
new file mode 100644
index 0000000..ddcd273
--- /dev/null
+++ b/test/core/widgets/hika_check_row_test.dart
@@ -0,0 +1,244 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_check_row.dart';
+import 'package:hika_app/core/widgets/hika_icon.dart';
+
+void main() {
+  const colors = HikaColors.light;
+  const title = 'بطاطس بالجبن';
+  const price = '+45 ج.م';
+  const reason = 'نفد اليوم';
+
+  void noop(bool _) {}
+
+  Future<void> pump(WidgetTester tester, HikaCheckRow row) => tester.pumpWidget(
+    MaterialApp(
+      theme: HikaTheme.light(),
+      home: Directionality(
+        textDirection: TextDirection.rtl,
+        child: Center(child: SizedBox(width: 320, child: row)),
+      ),
+    ),
+  );
+
+  Finder check() =>
+      find.byWidgetPredicate((w) => w is HikaIcon && w.icon == HikaIcons.check);
+
+  // Row background first, then the 24 box.
+  BoxDecoration rowDecoration(WidgetTester tester) =>
+      tester
+              .widgetList<Container>(
+                find.descendant(
+                  of: find.byType(HikaCheckRow),
+                  matching: find.byType(Container),
+                ),
+              )
+              .first
+              .decoration!
+          as BoxDecoration;
+
+  BoxDecoration boxDecoration(WidgetTester tester) =>
+      tester
+              .widgetList<Container>(
+                find.descendant(
+                  of: find.byType(HikaCheckRow),
+                  matching: find.byType(Container),
+                ),
+              )
+              .last
+              .decoration!
+          as BoxDecoration;
+
+  group('HikaCheckRow', () {
+    testWidgets(
+      'should call onChanged with true when unchecked row is tapped',
+      (tester) async {
+        // Arrange
+        final values = <bool>[];
+        await pump(
+          tester,
+          HikaCheckRow(
+            title: title,
+            trailing: price,
+            value: false,
+            onChanged: values.add,
+          ),
+        );
+
+        // Act
+        await tester.tap(find.text(title));
+
+        // Assert
+        expect(values, [true]);
+      },
+    );
+
+    testWidgets(
+      'should call onChanged with false when checked row is tapped at its edge',
+      (tester) async {
+        // Arrange
+        final values = <bool>[];
+        await pump(
+          tester,
+          HikaCheckRow(
+            title: title,
+            trailing: price,
+            value: true,
+            onChanged: values.add,
+          ),
+        );
+
+        // Act: the padding corner, away from box, title and price.
+        await tester.tapAt(
+          tester.getTopLeft(find.byType(HikaCheckRow)) + const Offset(4, 4),
+        );
+
+        // Assert
+        expect(values, [false]);
+      },
+    );
+
+    testWidgets('should show check in a primary box when checked', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaCheckRow(title: title, value: true, onChanged: noop),
+      );
+
+      // Assert
+      expect(check(), findsOneWidget);
+      expect(tester.widget<HikaIcon>(check()).color, colors.onPrimary);
+      expect(boxDecoration(tester).color, colors.primary);
+      final style = tester.widget<Text>(find.text(title)).style!;
+      expect(style.fontWeight, FontWeight.w500);
+    });
+
+    testWidgets('should show empty outlined box when unchecked', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaCheckRow(title: title, value: false, onChanged: noop),
+      );
+
+      // Assert
+      expect(check(), findsNothing);
+      final box = boxDecoration(tester);
+      expect(box.color, colors.surface);
+      expect(box.border, Border.all(color: colors.borderInput, width: 1.5));
+    });
+
+    testWidgets('should use pressed bg when pointer is down', (tester) async {
+      // Arrange
+      await pump(
+        tester,
+        HikaCheckRow(title: title, value: false, onChanged: noop),
+      );
+
+      // Act
+      final gesture = await tester.startGesture(
+        tester.getCenter(find.text(title)),
+      );
+      await tester.pump();
+
+      // Assert
+      expect(rowDecoration(tester).color, colors.surfaceMuted);
+      await gesture.up();
+    });
+
+    testWidgets(
+      'should show reason and disabled colors when onChanged is null',
+      (tester) async {
+        // Arrange + Act
+        await pump(
+          tester,
+          const HikaCheckRow(
+            title: title,
+            trailing: price,
+            value: false,
+            onChanged: null,
+            unavailableReason: reason,
+          ),
+        );
+
+        // Assert
+        expect(find.text(reason), findsOneWidget);
+        expect(
+          tester.widget<Text>(find.text(title)).style!.color,
+          colors.textDisabled,
+        );
+        expect(
+          tester.widget<Text>(find.text(price)).style!.color,
+          colors.textDisabled,
+        );
+        final box = boxDecoration(tester);
+        expect(box.color, colors.surfaceMuted);
+        expect(box.border, Border.all(color: colors.border, width: 1.5));
+      },
+    );
+
+    testWidgets('should hide reason when onChanged is given', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaCheckRow(
+          title: title,
+          value: false,
+          onChanged: noop,
+          unavailableReason: reason,
+        ),
+      );
+
+      // Assert
+      expect(find.text(reason), findsNothing);
+    });
+
+    testWidgets('should be at least 56 high', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaCheckRow(title: title, value: false, onChanged: noop),
+      );
+
+      // Assert
+      expect(tester.getSize(find.byType(HikaCheckRow)).height, 56);
+    });
+
+    testWidgets('should expose checked semantics with title and price', (
+      tester,
+    ) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pump(
+        tester,
+        HikaCheckRow(
+          title: title,
+          trailing: price,
+          value: true,
+          onChanged: noop,
+        ),
+      );
+
+      // Assert: pick-many, so not in a mutually exclusive group.
+      expect(
+        tester.getSemantics(find.byType(HikaCheckRow)),
+        isSemantics(
+          label: '$title\n$price',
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
