# design_system-05-03 — `HikaChoiceChip` (+ `HikaPressable` semantics)

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Size and time-slot pickers need a pick-one tile with 3 looks (normal, selected, unavailable) that a screen reader reads as a radio: «متوسط، 200 ج.م، محدد».
- `HikaPressable` could only say "button", not "checked" or "one of a group".

## Assumptions
- Height 48 / 64 from the plan rules. `HO-C-Controls` draws time slots at 52 with 12 px text: that's the `TimeSlotGrid` in E7, which can pass its own sizes then.
- No pressed color: the design gives none for chips. The press scale from `HikaPressable` is the feedback.
- Unavailable wins over selected (a chip can't be both): dashed look, `checked` still follows `selected`.
- Padding 4 inside (from the HO-C slot) so long text at 130 % never touches the border.
- No 2 px gap between label and caption: our line heights (24 + 20 = 44) already equal the design's (22 + 2 + 20).

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `checked: bool?` + `inMutuallyExclusiveGroup` on `HikaPressable` | `Semantics` wrapper in each widget | One node per control (the `MergeSemantics` is already there); 6 widgets in 05 reuse it | `HikaPressable` grows 2 params |
| `checked` nullable | `bool checked = false` | `false` would make every button say «غير محدد» | none |
| Dashed border = private `CustomPainter` (dash 4 / gap 3) | A dashed-border package | One use; no package for 30 lines (plan assumption 4) | Moves to `core/` on a 2nd use |
| Style in a private `_ChoiceChipStyle.of` with a record `switch` | `if/else` inside `build` | Same pattern as `_IconButtonStyle` (04); every state is one readable row | One more small class |
| Column `min` + `center` inside a `minHeight` Container | `Container(alignment: center)` | `alignment` made the chip grow to the parent's max height (test caught 600 px) | Needs a comment to explain |

## Thinking steps
1. Read the chip in `M1-Selections` (sizes, colors, line heights) and `HO-C-Controls` (time slot, padding 4).
2. Add the 2 semantics params to `HikaPressable` first, with their own tests: the chip depends on them.
3. Map each state to colors + text styles in one `switch`; `bodySemibold` (05-01) for the selected label.
4. Unavailable: no `Border`, a dashed painter on top (`foregroundPainter`) so it draws over the background.
5. Height test failed with 600 px → found the `Container.alignment` stretch, fixed it.
6. Gallery test failed after adding `Chips`: the text fields above have their own `Scrollable`, so `scrollUntilVisible` found many. Named the page list's one.
7. Mutations (each restored from backup): border 1.5 → 1, no dashed painter, chip not checked, fixed height 30 (overflow in gallery), pressable drops `checked`, pressable drops the group flag — every one failed a test.

## Files
- `lib/core/widgets/hika_pressable.dart` — `checked`, `inMutuallyExclusiveGroup` semantics
- `lib/core/widgets/hika_choice_chip.dart` — the chip, its style table, the dashed painter
- `lib/core/dev/design_gallery/selection_sections.dart` — new file, `ChipsSection` (sizes, unavailable, time slots)
- `lib/core/dev/design_gallery/design_gallery_page.dart` — adds the section
- `test/core/widgets/hika_pressable_test.dart` — 2 semantics tests
- `test/core/widgets/hika_choice_chip_test.dart` — 8 chip tests
- `test/core/dev/design_gallery/design_gallery_page_test.dart` — `Chips` title + scroll the page list by name

## Principles & patterns
- **Stateless controlled widget** — the caller owns `selected`; the chip only draws it and reports taps — overkill? No: a chip with its own state would disagree with the Bloc.
- **Composition over a new base class** — chip = `HikaPressable` + a styled box — a base `HikaSelectable` would be overkill until behavior (not just semantics) is shared.
- **State table (`switch` on a record)** — every look in one place — overkill for a widget with one state.
- **Rule of two** — dashed painter stays private until a 2nd widget needs it.

## Tests
- `should expose checked semantics when checked is true` / `… mutually exclusive …` (pressable) — the new params reach the semantics tree.
- `should use tint bg and 1.5 primary border when selected` — border width + color + label weight 600.
- `should use 1 borderStrong border on surface when not selected` — the normal look (not in the plan list; needed to cover the 3rd state).
- `should use dashed border and disabled label when onTap is null` — no solid border, painter strokes `border` at 1 px.
- `should be disabled with no tap action when unavailable` — replaces the plan's `should not call onTap when unavailable`: with `onTap: null` there is nothing that could be called, so that test could never fail.
- `should call onTap when available and tapped`.
- `should be 48 high without caption` / `64 high with caption` — caught the stretch bug.
- `should read label and caption as one node` — one radio node: label, checked, group, tap.
- Not tested: dash length / gap (visual), press scale (covered by `HikaPressable` tests).

## Quiz
1. Why is `checked` a `bool?` and not a `bool` with default `false`?
2. Why did `Container(alignment: Alignment.center)` make the chip 600 px high, and why does `Column(mainAxisSize: min)` inside `minHeight` not?
3. Why is the dashed border a `foregroundPainter`, not a `painter`?
4. The plan's "should not call onTap when unavailable" test was replaced. What makes a test unable to fail, and how do you spot it?
5. When would you move `_DashedBorderPainter` to `core/`, and what would its API need?

## Diff

````diff
diff --git a/lib/core/dev/design_gallery/design_gallery_page.dart b/lib/core/dev/design_gallery/design_gallery_page.dart
index 7a40414..e438e61 100644
--- a/lib/core/dev/design_gallery/design_gallery_page.dart
+++ b/lib/core/dev/design_gallery/design_gallery_page.dart
@@ -4,6 +4,7 @@ import '../../theme/hika_spacing.dart';
 import 'asset_sections.dart';
 import 'control_sections.dart';
 import 'input_sections.dart';
+import 'selection_sections.dart';
 import 'token_sections.dart';
 
 /// Dev-only page that shows every token and component with all its states.
@@ -29,6 +30,7 @@ class DesignGalleryPage extends StatelessWidget {
           LogoSection(),
           ButtonsSection(),
           InputsSection(),
+          ChipsSection(),
         ],
       ),
     );
diff --git a/lib/core/dev/design_gallery/selection_sections.dart b/lib/core/dev/design_gallery/selection_sections.dart
new file mode 100644
index 0000000..879eb54
--- /dev/null
+++ b/lib/core/dev/design_gallery/selection_sections.dart
@@ -0,0 +1,80 @@
+import 'package:flutter/material.dart';
+
+import '../../theme/hika_spacing.dart';
+import '../../widgets/hika_choice_chip.dart';
+import 'gallery_section.dart';
+
+/// Choice chips: normal, selected, unavailable; with and without a caption.
+/// Labels are the design's Arabic examples.
+class ChipsSection extends StatelessWidget {
+  const ChipsSection({super.key});
+
+  static void _noop() {}
+
+  @override
+  Widget build(BuildContext context) {
+    return const GallerySection(
+      title: 'Chips',
+      child: Column(
+        crossAxisAlignment: CrossAxisAlignment.stretch,
+        children: [
+          _ChipRow([
+            HikaChoiceChip(
+              label: 'صغير',
+              caption: '150 ج.م',
+              selected: false,
+              onTap: _noop,
+            ),
+            HikaChoiceChip(
+              label: 'متوسط',
+              caption: '200 ج.م',
+              selected: true,
+              onTap: _noop,
+            ),
+            HikaChoiceChip(
+              label: 'كبير',
+              caption: '250 ج.م',
+              selected: false,
+              onTap: _noop,
+            ),
+          ]),
+          SizedBox(height: HikaSpacing.md),
+          _ChipRow([
+            HikaChoiceChip(
+              label: 'صغير',
+              caption: 'غير متاح',
+              selected: false,
+              onTap: null,
+            ),
+            HikaChoiceChip(
+              label: '9:30 – 10:00 م',
+              selected: true,
+              onTap: _noop,
+            ),
+            HikaChoiceChip(
+              label: '10:00 – 10:30 م',
+              selected: false,
+              onTap: _noop,
+            ),
+          ]),
+        ],
+      ),
+    );
+  }
+}
+
+/// Equal columns with the design's 8 gap.
+class _ChipRow extends StatelessWidget {
+  const _ChipRow(this.chips);
+
+  final List<Widget> chips;
+
+  @override
+  Widget build(BuildContext context) {
+    return Row(
+      crossAxisAlignment: CrossAxisAlignment.start,
+      spacing: HikaSpacing.sm,
+      children: [for (final chip in chips) Expanded(child: chip)],
+    );
+  }
+}
diff --git a/lib/core/widgets/hika_choice_chip.dart b/lib/core/widgets/hika_choice_chip.dart
new file mode 100644
index 0000000..f0311b3
--- /dev/null
+++ b/lib/core/widgets/hika_choice_chip.dart
@@ -0,0 +1,166 @@
+import 'package:flutter/material.dart';
+
+import '../theme/hika_radii.dart';
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import 'hika_pressable.dart';
+
+/// A pick-one tile (design `M1-Selections`): pizza size, time slot.
+///
+/// The caller owns the selection: [selected] draws it, [onTap] reports the tap.
+/// A null [onTap] means unavailable: dashed border, disabled label, and the
+/// [caption] says why («غير متاح», «مكتمل»).
+/// Label and caption are read as one radio node.
+class HikaChoiceChip extends StatelessWidget {
+  const HikaChoiceChip({
+    required this.label,
+    required this.selected,
+    required this.onTap,
+    this.caption,
+    super.key,
+  });
+
+  final String label;
+
+  /// Second line: price, or the reason when unavailable.
+  final String? caption;
+  final bool selected;
+  final VoidCallback? onTap;
+
+  static const _heightWithCaption = 64.0;
+
+  @override
+  Widget build(BuildContext context) {
+    final available = onTap != null;
+    final style = _ChoiceChipStyle.of(
+      context,
+      available: available,
+      selected: selected,
+    );
+    final caption = this.caption;
+
+    final content = Container(
+      constraints: BoxConstraints(
+        minHeight: caption == null
+            ? HikaSpacing.minTouchTarget
+            : _heightWithCaption,
+      ),
+      padding: const EdgeInsets.all(HikaSpacing.xs),
+      decoration: BoxDecoration(
+        color: style.background,
+        borderRadius: BorderRadius.circular(HikaRadii.md),
+        border: style.border,
+      ),
+      // No Container alignment: it would stretch the chip to the parent's max height.
+      // The min-size Column is pushed to the min height and centers the text itself.
+      child: Column(
+        mainAxisSize: MainAxisSize.min,
+        mainAxisAlignment: MainAxisAlignment.center,
+        children: [
+          Text(label, textAlign: TextAlign.center, style: style.label),
+          if (caption != null)
+            Text(caption, textAlign: TextAlign.center, style: style.caption),
+        ],
+      ),
+    );
+
+    return HikaPressable(
+      onTap: onTap,
+      checked: selected,
+      inMutuallyExclusiveGroup: true,
+      builder: (context, _) => available
+          ? content
+          : CustomPaint(
+              foregroundPainter: _DashedBorderPainter(
+                color: context.colors.border,
+              ),
+              child: content,
+            ),
+    );
+  }
+}
+
+/// Colors and text for one state (rules table in `05-selections.md`).
+class _ChoiceChipStyle {
+  const _ChoiceChipStyle({
+    required this.background,
+    required this.label,
+    required this.caption,
+    this.border,
+  });
+
+  factory _ChoiceChipStyle.of(
+    BuildContext context, {
+    required bool available,
+    required bool selected,
+  }) {
+    final c = context.colors;
+    final t = context.textStyles;
+    return switch ((available: available, selected: selected)) {
+      // Unavailable wins over selected: the border is painted dashed instead.
+      (available: false, selected: _) => _ChoiceChipStyle(
+        background: c.background,
+        label: t.bodyStrong.copyWith(color: c.textDisabled),
+        caption: t.caption.copyWith(color: c.textSecondary),
+      ),
+      (available: true, selected: true) => _ChoiceChipStyle(
+        background: c.primaryTint,
+        border: Border.all(color: c.primary, width: 1.5),
+        label: t.bodySemibold.copyWith(color: c.primaryDeep),
+        caption: t.caption.copyWith(
+          color: c.primaryDeep,
+          fontWeight: FontWeight.w500,
+        ),
+      ),
+      (available: true, selected: false) => _ChoiceChipStyle(
+        background: c.surface,
+        border: Border.all(color: c.borderStrong),
+        label: t.bodyStrong.copyWith(color: c.textPrimary),
+        caption: t.caption.copyWith(color: c.textSecondary),
+      ),
+    };
+  }
+
+  final Color background;
+  final Border? border;
+  final TextStyle label;
+  final TextStyle caption;
+}
+
+/// 1 px dashed rounded border (the unavailable chip). Moves to `core/` on a 2nd use.
+class _DashedBorderPainter extends CustomPainter {
+  const _DashedBorderPainter({required this.color});
+
+  final Color color;
+
+  static const _width = 1.0;
+  static const _dash = 4.0;
+  static const _gap = 3.0;
+
+  @override
+  void paint(Canvas canvas, Size size) {
+    // Inset by half the stroke so the line sits inside the box, like a CSS border.
+    final rect = (Offset.zero & size).deflate(_width / 2);
+    final outline = Path()
+      ..addRRect(
+        RRect.fromRectAndRadius(rect, const Radius.circular(HikaRadii.md)),
+      );
+    final dashes = Path();
+    for (final metric in outline.computeMetrics()) {
+      for (var d = 0.0; d < metric.length; d += _dash + _gap) {
+        dashes.addPath(metric.extractPath(d, d + _dash), Offset.zero);
+      }
+    }
+    canvas.drawPath(
+      dashes,
+      Paint()
+        ..color = color
+        ..style = PaintingStyle.stroke
+        ..strokeWidth = _width,
+    );
+  }
+
+  @override
+  bool shouldRepaint(_DashedBorderPainter oldDelegate) =>
+      oldDelegate.color != color;
+}
diff --git a/lib/core/widgets/hika_pressable.dart b/lib/core/widgets/hika_pressable.dart
index dcf1c96..f6b45ee 100644
--- a/lib/core/widgets/hika_pressable.dart
+++ b/lib/core/widgets/hika_pressable.dart
@@ -10,12 +10,16 @@ import '../theme/hika_motion.dart';
 ///
 /// A null [onTap] means disabled: no taps, and `enabled: false` for screen readers.
 /// When [semanticLabel] is given, it replaces the child's own semantics.
+/// [checked] makes it a selectable control (chip, radio, segment): `null` = not one.
+/// [inMutuallyExclusiveGroup] marks a pick-one group (radio).
 class HikaPressable extends StatefulWidget {
   const HikaPressable({
     required this.onTap,
     required this.builder,
     this.semanticLabel,
     this.semanticHint,
+    this.checked,
+    this.inMutuallyExclusiveGroup = false,
     super.key,
   });
 
@@ -23,6 +27,8 @@ class HikaPressable extends StatefulWidget {
   final Widget Function(BuildContext context, bool pressed) builder;
   final String? semanticLabel;
   final String? semanticHint;
+  final bool? checked;
+  final bool inMutuallyExclusiveGroup;
 
   @override
   State<HikaPressable> createState() => _HikaPressableState();
@@ -56,6 +62,8 @@ class _HikaPressableState extends State<HikaPressable> {
         enabled: enabled,
         label: widget.semanticLabel,
         hint: widget.semanticHint,
+        checked: widget.checked,
+        inMutuallyExclusiveGroup: widget.inMutuallyExclusiveGroup,
         excludeSemantics: widget.semanticLabel != null,
         onTap: widget.onTap,
         child: GestureDetector(
diff --git a/test/core/dev/design_gallery/design_gallery_page_test.dart b/test/core/dev/design_gallery/design_gallery_page_test.dart
index b1f3b43..4e4db8e 100644
--- a/test/core/dev/design_gallery/design_gallery_page_test.dart
+++ b/test/core/dev/design_gallery/design_gallery_page_test.dart
@@ -17,6 +17,7 @@ void main() {
       'Logo',
       'Buttons',
       'Inputs',
+      'Chips',
     ];
 
     // Smallest and largest supported widths, at the largest supported font scale.
@@ -52,8 +53,19 @@ void main() {
 
           // Assert: the list is lazy, so scroll to each section in turn.
           // A missing section fails the find; an overflow is reported as an exception.
+          // Text fields have their own Scrollable, so name the page list's one.
+          final page = find
+              .descendant(
+                of: find.byType(ListView),
+                matching: find.byType(Scrollable),
+              )
+              .first;
           for (final title in sections) {
-            await tester.scrollUntilVisible(find.text(title), 300);
+            await tester.scrollUntilVisible(
+              find.text(title),
+              300,
+              scrollable: page,
+            );
             expect(find.text(title), findsOneWidget);
             expect(tester.takeException(), isNull, reason: title);
           }
diff --git a/test/core/widgets/hika_choice_chip_test.dart b/test/core/widgets/hika_choice_chip_test.dart
new file mode 100644
index 0000000..9d2a758
--- /dev/null
+++ b/test/core/widgets/hika_choice_chip_test.dart
@@ -0,0 +1,205 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_choice_chip.dart';
+
+void main() {
+  const colors = HikaColors.light;
+  const label = 'متوسط';
+  const caption = '200 ج.م';
+
+  void noop() {}
+
+  Future<void> pump(WidgetTester tester, HikaChoiceChip chip) =>
+      tester.pumpWidget(
+        MaterialApp(
+          theme: HikaTheme.light(),
+          home: Directionality(
+            textDirection: TextDirection.rtl,
+            child: Center(child: SizedBox(width: 110, child: chip)),
+          ),
+        ),
+      );
+
+  BoxDecoration decoration(WidgetTester tester) =>
+      tester
+              .widget<Container>(
+                find.descendant(
+                  of: find.byType(HikaChoiceChip),
+                  matching: find.byType(Container),
+                ),
+              )
+              .decoration!
+          as BoxDecoration;
+
+  Color? textColor(WidgetTester tester, String text) =>
+      tester.widget<Text>(find.text(text)).style!.color;
+
+  group('HikaChoiceChip', () {
+    testWidgets('should use tint bg and 1.5 primary border when selected', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaChoiceChip(label: label, selected: true, onTap: noop),
+      );
+
+      // Assert
+      final box = decoration(tester);
+      expect(box.color, colors.primaryTint);
+      expect(box.border, Border.all(color: colors.primary, width: 1.5));
+      final style = tester.widget<Text>(find.text(label)).style!;
+      expect(style.color, colors.primaryDeep);
+      expect(style.fontWeight, FontWeight.w600);
+    });
+
+    testWidgets(
+      'should use 1 borderStrong border on surface when not selected',
+      (tester) async {
+        // Arrange + Act
+        await pump(
+          tester,
+          HikaChoiceChip(label: label, selected: false, onTap: noop),
+        );
+
+        // Assert
+        final box = decoration(tester);
+        expect(box.color, colors.surface);
+        expect(box.border, Border.all(color: colors.borderStrong));
+        expect(textColor(tester, label), colors.textPrimary);
+      },
+    );
+
+    testWidgets(
+      'should use dashed border and disabled label when onTap is null',
+      (tester) async {
+        // Arrange + Act
+        await pump(
+          tester,
+          const HikaChoiceChip(
+            label: 'صغير',
+            caption: 'غير متاح',
+            selected: false,
+            onTap: null,
+          ),
+        );
+
+        // Assert: no solid border; the painter draws the border color as a stroke.
+        final box = decoration(tester);
+        expect(box.border, isNull);
+        expect(box.color, colors.background);
+        expect(
+          find.descendant(
+            of: find.byType(HikaChoiceChip),
+            matching: find.byType(CustomPaint),
+          ),
+          paints..path(
+            color: colors.border,
+            style: PaintingStyle.stroke,
+            strokeWidth: 1,
+          ),
+        );
+        expect(textColor(tester, 'صغير'), colors.textDisabled);
+        expect(textColor(tester, 'غير متاح'), colors.textSecondary);
+      },
+    );
+
+    testWidgets('should be disabled with no tap action when unavailable', (
+      tester,
+    ) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pump(
+        tester,
+        const HikaChoiceChip(label: label, selected: false, onTap: null),
+      );
+
+      // Assert
+      expect(
+        tester.getSemantics(find.byType(HikaChoiceChip)),
+        isSemantics(
+          hasEnabledState: true,
+          isEnabled: false,
+          hasTapAction: false,
+        ),
+      );
+      semantics.dispose();
+    });
+
+    testWidgets('should call onTap when available and tapped', (tester) async {
+      // Arrange
+      var taps = 0;
+      await pump(
+        tester,
+        HikaChoiceChip(label: label, selected: false, onTap: () => taps++),
+      );
+
+      // Act
+      await tester.tap(find.text(label));
+
+      // Assert
+      expect(taps, 1);
+    });
+
+    testWidgets('should be 48 high without caption', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaChoiceChip(label: label, selected: false, onTap: noop),
+      );
+
+      // Assert
+      expect(tester.getSize(find.byType(HikaChoiceChip)).height, 48);
+    });
+
+    testWidgets('should be 64 high with caption', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaChoiceChip(
+          label: label,
+          caption: caption,
+          selected: false,
+          onTap: noop,
+        ),
+      );
+
+      // Assert
+      expect(tester.getSize(find.byType(HikaChoiceChip)).height, 64);
+    });
+
+    testWidgets('should read label and caption as one node', (tester) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pump(
+        tester,
+        HikaChoiceChip(
+          label: label,
+          caption: caption,
+          selected: true,
+          onTap: noop,
+        ),
+      );
+
+      // Assert
+      expect(
+        tester.getSemantics(find.byType(HikaChoiceChip)),
+        isSemantics(
+          label: '$label\n$caption',
+          isButton: true,
+          hasCheckedState: true,
+          isChecked: true,
+          isInMutuallyExclusiveGroup: true,
+          hasTapAction: true,
+        ),
+      );
+      semantics.dispose();
+    });
+  });
+}
diff --git a/test/core/widgets/hika_pressable_test.dart b/test/core/widgets/hika_pressable_test.dart
index d23bf73..25d3b49 100644
--- a/test/core/widgets/hika_pressable_test.dart
+++ b/test/core/widgets/hika_pressable_test.dart
@@ -20,9 +20,13 @@ void main() {
     VoidCallback? onTap,
     void Function(bool pressed)? onBuild,
     String? semanticLabel,
+    bool? checked,
+    bool inMutuallyExclusiveGroup = false,
   }) => HikaPressable(
     onTap: onTap,
     semanticLabel: semanticLabel,
+    checked: checked,
+    inMutuallyExclusiveGroup: inMutuallyExclusiveGroup,
     builder: (context, pressed) {
       onBuild?.call(pressed);
       return const SizedBox(
@@ -205,5 +209,52 @@ void main() {
       expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
       semantics.dispose();
     });
+
+    testWidgets('should expose checked semantics when checked is true', (
+      tester,
+    ) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await tester.pumpWidget(app(pressable(onTap: () {}, checked: true)));
+
+      // Assert
+      expect(
+        tester.getSemantics(find.byType(HikaPressable)),
+        isSemantics(hasCheckedState: true, isChecked: true),
+      );
+      semantics.dispose();
+    });
+
+    testWidgets(
+      'should expose mutually exclusive semantics when inMutuallyExclusiveGroup is true',
+      (tester) async {
+        // Arrange
+        final semantics = tester.ensureSemantics();
+
+        // Act
+        await tester.pumpWidget(
+          app(
+            pressable(
+              onTap: () {},
+              checked: false,
+              inMutuallyExclusiveGroup: true,
+            ),
+          ),
+        );
+
+        // Assert
+        expect(
+          tester.getSemantics(find.byType(HikaPressable)),
+          isSemantics(
+            hasCheckedState: true,
+            isChecked: false,
+            isInMutuallyExclusiveGroup: true,
+          ),
+        );
+        semantics.dispose();
+      },
+    );
   });
 }
````
