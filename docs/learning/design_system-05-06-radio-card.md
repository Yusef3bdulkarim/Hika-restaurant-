# design_system-05-06 — HikaRadioCard

## Problem
- Checkout needs a pick-one payment card: radio, optional icon circle, title, subtitle.

## Assumptions
- No disabled card (not in the design) → `onTap` is required, like `HikaToggleChip`.
- Vertical padding 14 is off the spacing scale → private const. The toggle chip also uses 14 (horizontal); a `HikaSpacing` token is a user decision, not taken here.
- Icon color `textPrimary` (design `#2B2523`).

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Custom card on `HikaPressable` | Material `RadioListTile` / `Radio` | Material radio is 20, design is 22 with a 10 dot; whole card is the target | We draw the radio ourselves (~25 lines) |
| Radio drawn with two `Container`s (ring + dot) | `CustomPainter` | Simple shapes, no paint code, easy to test by decoration | Two widgets instead of one paint call |
| `icon: HikaIcons?` | `Widget? leading` | Keeps the circle + size + color fixed by the design system | Can't pass a custom image (not needed for payment) |
| `checked` + `inMutuallyExclusiveGroup: true` | Plain button semantics | TalkBack reads «radio, selected», same as the choice chip | — |

## Thinking steps
1. Read the payment block in `M1-Selections` (padding, ring 2 / dot 10, icon 22 in 40, title 600).
2. Two states only (selected / not) → plain ternaries, no style table.
3. Reuse `HikaPressable` for press scale + radio semantics.
4. Gallery: 3 payment cards added under the add-on rows in `ChecksSection`.
5. Tests per state + 8 mutations, all caught.

## Files
- `lib/core/widgets/hika_radio_card.dart` — the card + private `_RadioMark`.
- `lib/core/dev/design_gallery/selection_sections.dart` — `ChecksSection` shows cash (selected), Vodafone Cash, InstaPay.
- `test/core/widgets/hika_radio_card_test.dart` — 8 widget tests.

## Principles & patterns
- **Controlled component** — `selected` comes from the caller (later the checkout Bloc).
- **Shape + color for state** — ring + dot and a thicker border, never color only (accessibility).
- **Reuse before build** — `HikaPressable` again; a style table (like the chip) would be overkill for 2 states.

## Tests
- `should show ring and dot when selected` / `should show borderInput ring without dot when not selected`.
- `should use 1.5 primary border when selected` / `should use 1 borderStrong border when not selected`.
- `should show icon in a 40 circle when icon is given` / `should show no icon when icon is null`.
- `should call onTap when tapped`.
- `should expose checked and mutually exclusive semantics` — title + subtitle in one node.
- Not tested: press scale (covered by `HikaPressable` tests).

## Quiz
1. Why is the radio card `inMutuallyExclusiveGroup: true` but the check row is not?
2. Why two `Container`s for the radio instead of a `CustomPainter`?
3. When would a `Widget? leading` be a better API than `HikaIcons? icon`?
4. Why is `onTap` required here but nullable on `HikaChoiceChip`?
5. The tests find the dot by its 10 px size. What could make that finder break?

## Diff
````diff
diff --git a/lib/core/dev/design_gallery/selection_sections.dart b/lib/core/dev/design_gallery/selection_sections.dart
index 57a694a..0d0d71c 100644
--- a/lib/core/dev/design_gallery/selection_sections.dart
+++ b/lib/core/dev/design_gallery/selection_sections.dart
@@ -3,6 +3,8 @@ import 'package:flutter/material.dart';
 import '../../theme/hika_spacing.dart';
 import '../../widgets/hika_check_row.dart';
 import '../../widgets/hika_choice_chip.dart';
+import '../../widgets/hika_icon.dart';
+import '../../widgets/hika_radio_card.dart';
 import '../../widgets/hika_toggle_chip.dart';
 import 'gallery_section.dart';
 
@@ -93,11 +95,13 @@ class _ChipRow extends StatelessWidget {
 }
 
 /// Check rows: checked, unchecked, unavailable with a reason.
-/// Texts are the design's add-on examples.
+/// Radio cards: payment methods, one selected.
+/// Texts are the design's add-on and payment examples.
 class ChecksSection extends StatelessWidget {
   const ChecksSection({super.key});
 
   static void _noop(bool _) {}
+  static void _noopTap() {}
 
   @override
   Widget build(BuildContext context) {
@@ -126,6 +130,28 @@ class ChecksSection extends StatelessWidget {
             onChanged: null,
             unavailableReason: 'نفد اليوم',
           ),
+          SizedBox(height: HikaSpacing.sm),
+          HikaRadioCard(
+            title: 'كاش',
+            subtitle: 'الدفع للمندوب عند الاستلام',
+            icon: HikaIcons.cash,
+            selected: true,
+            onTap: _noopTap,
+          ),
+          HikaRadioCard(
+            title: 'Vodafone Cash',
+            subtitle: 'تحويل، ثم رفع صورة الإيصال',
+            icon: HikaIcons.mobileWallet,
+            selected: false,
+            onTap: _noopTap,
+          ),
+          HikaRadioCard(
+            title: 'InstaPay',
+            subtitle: 'تحويل، ثم رفع صورة الإيصال',
+            icon: HikaIcons.transfer,
+            selected: false,
+            onTap: _noopTap,
+          ),
         ],
       ),
     );
diff --git a/lib/core/widgets/hika_radio_card.dart b/lib/core/widgets/hika_radio_card.dart
new file mode 100644
index 0000000..fa42e88
--- /dev/null
+++ b/lib/core/widgets/hika_radio_card.dart
@@ -0,0 +1,131 @@
+import 'package:flutter/material.dart';
+
+import '../theme/hika_radii.dart';
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import 'hika_icon.dart';
+import 'hika_pressable.dart';
+
+/// A pick-one card (design `M1-Selections`): payment method.
+///
+/// The caller owns the selection: [selected] draws it, [onTap] reports the tap.
+/// Selected = 1.5 primary border + a dot in the radio, so never color only.
+/// The design has no disabled card, so [onTap] is required.
+/// Title and subtitle are read as one radio node.
+class HikaRadioCard extends StatelessWidget {
+  const HikaRadioCard({
+    required this.title,
+    required this.selected,
+    required this.onTap,
+    this.subtitle,
+    this.icon,
+    super.key,
+  });
+
+  final String title;
+  final String? subtitle;
+
+  /// Drawn in a 40 circle between the radio and the title.
+  final HikaIcons? icon;
+  final bool selected;
+  final VoidCallback onTap;
+
+  // 14 is off the spacing scale (design value), so it stays local.
+  static const _padding = EdgeInsets.symmetric(
+    horizontal: HikaSpacing.lg,
+    vertical: 14,
+  );
+  static const _iconCircle = 40.0;
+  static const _iconSize = 22.0;
+
+  @override
+  Widget build(BuildContext context) {
+    final c = context.colors;
+    final t = context.textStyles;
+    final subtitle = this.subtitle;
+    final icon = this.icon;
+
+    return HikaPressable(
+      onTap: onTap,
+      checked: selected,
+      inMutuallyExclusiveGroup: true,
+      builder: (context, _) => Container(
+        padding: _padding,
+        decoration: BoxDecoration(
+          color: c.surface,
+          borderRadius: BorderRadius.circular(HikaRadii.md),
+          border: selected
+              ? Border.all(color: c.primary, width: 1.5)
+              : Border.all(color: c.borderStrong),
+        ),
+        child: Row(
+          spacing: HikaSpacing.md,
+          children: [
+            _RadioMark(selected: selected),
+            if (icon != null)
+              Container(
+                width: _iconCircle,
+                height: _iconCircle,
+                alignment: Alignment.center,
+                decoration: BoxDecoration(
+                  color: c.surfaceMuted,
+                  shape: BoxShape.circle,
+                ),
+                child: HikaIcon(icon, size: _iconSize, color: c.textPrimary),
+              ),
+            Expanded(
+              child: Column(
+                crossAxisAlignment: CrossAxisAlignment.start,
+                children: [
+                  Text(
+                    title,
+                    style: t.bodySemibold.copyWith(color: c.textPrimary),
+                  ),
+                  if (subtitle != null)
+                    Text(
+                      subtitle,
+                      style: t.caption.copyWith(color: c.textSecondary),
+                    ),
+                ],
+              ),
+            ),
+          ],
+        ),
+      ),
+    );
+  }
+}
+
+/// The 22 radio: 2 px ring, plus a 10 dot when selected.
+class _RadioMark extends StatelessWidget {
+  const _RadioMark({required this.selected});
+
+  final bool selected;
+
+  static const _size = 22.0;
+  static const _ring = 2.0;
+  static const _dot = 10.0;
+
+  @override
+  Widget build(BuildContext context) {
+    final c = context.colors;
+    final color = selected ? c.primary : c.borderInput;
+
+    return Container(
+      width: _size,
+      height: _size,
+      alignment: Alignment.center,
+      decoration: BoxDecoration(
+        shape: BoxShape.circle,
+        border: Border.all(color: color, width: _ring),
+      ),
+      child: selected
+          ? Container(
+              width: _dot,
+              height: _dot,
+              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
+            )
+          : null,
+    );
+  }
+}
diff --git a/test/core/widgets/hika_radio_card_test.dart b/test/core/widgets/hika_radio_card_test.dart
new file mode 100644
index 0000000..5d3f2e3
--- /dev/null
+++ b/test/core/widgets/hika_radio_card_test.dart
@@ -0,0 +1,194 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_icon.dart';
+import 'package:hika_app/core/widgets/hika_radio_card.dart';
+
+void main() {
+  const colors = HikaColors.light;
+  const title = 'كاش';
+  const subtitle = 'الدفع للمندوب عند الاستلام';
+
+  void noop() {}
+
+  Future<void> pump(WidgetTester tester, HikaRadioCard card) =>
+      tester.pumpWidget(
+        MaterialApp(
+          theme: HikaTheme.light(),
+          home: Directionality(
+            textDirection: TextDirection.rtl,
+            child: Center(child: SizedBox(width: 320, child: card)),
+          ),
+        ),
+      );
+
+  Iterable<Container> containers(WidgetTester tester) =>
+      tester.widgetList<Container>(
+        find.descendant(
+          of: find.byType(HikaRadioCard),
+          matching: find.byType(Container),
+        ),
+      );
+
+  // Containers in build order: card, radio ring, then dot / icon circle.
+  BoxDecoration card(WidgetTester tester) =>
+      containers(tester).first.decoration! as BoxDecoration;
+
+  BoxDecoration ring(WidgetTester tester) =>
+      containers(tester).elementAt(1).decoration! as BoxDecoration;
+
+  // The dot is the only 10 px container.
+  Finder dot() => find.descendant(
+    of: find.byType(HikaRadioCard),
+    matching: find.byWidgetPredicate(
+      (w) =>
+          w is Container &&
+          w.constraints == BoxConstraints.tight(const Size.square(10)),
+    ),
+  );
+
+  group('HikaRadioCard', () {
+    testWidgets('should show ring and dot when selected', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaRadioCard(title: title, selected: true, onTap: noop),
+      );
+
+      // Assert
+      expect(ring(tester).border, Border.all(color: colors.primary, width: 2));
+      expect(dot(), findsOneWidget);
+      final dotBox =
+          tester.widget<Container>(dot()).decoration! as BoxDecoration;
+      expect(dotBox.color, colors.primary);
+    });
+
+    testWidgets('should show borderInput ring without dot when not selected', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaRadioCard(title: title, selected: false, onTap: noop),
+      );
+
+      // Assert
+      expect(
+        ring(tester).border,
+        Border.all(color: colors.borderInput, width: 2),
+      );
+      expect(dot(), findsNothing);
+    });
+
+    testWidgets('should use 1.5 primary border when selected', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaRadioCard(title: title, selected: true, onTap: noop),
+      );
+
+      // Assert
+      expect(
+        card(tester).border,
+        Border.all(color: colors.primary, width: 1.5),
+      );
+    });
+
+    testWidgets('should use 1 borderStrong border when not selected', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaRadioCard(title: title, selected: false, onTap: noop),
+      );
+
+      // Assert
+      expect(card(tester).border, Border.all(color: colors.borderStrong));
+    });
+
+    testWidgets('should show icon in a 40 circle when icon is given', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaRadioCard(
+          title: title,
+          icon: HikaIcons.cash,
+          selected: false,
+          onTap: noop,
+        ),
+      );
+
+      // Assert
+      final icon = find.byType(HikaIcon);
+      expect(tester.widget<HikaIcon>(icon).size, 22);
+      final circle = find.ancestor(of: icon, matching: find.byType(Container));
+      expect(tester.getSize(circle.first), const Size.square(40));
+      final box =
+          tester.widget<Container>(circle.first).decoration! as BoxDecoration;
+      expect(box.color, colors.surfaceMuted);
+      expect(box.shape, BoxShape.circle);
+    });
+
+    testWidgets('should show no icon when icon is null', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaRadioCard(title: title, selected: false, onTap: noop),
+      );
+
+      // Assert
+      expect(find.byType(HikaIcon), findsNothing);
+    });
+
+    testWidgets('should call onTap when tapped', (tester) async {
+      // Arrange
+      var taps = 0;
+      await pump(
+        tester,
+        HikaRadioCard(title: title, selected: false, onTap: () => taps++),
+      );
+
+      // Act
+      await tester.tap(find.text(title));
+
+      // Assert
+      expect(taps, 1);
+    });
+
+    testWidgets('should expose checked and mutually exclusive semantics', (
+      tester,
+    ) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pump(
+        tester,
+        HikaRadioCard(
+          title: title,
+          subtitle: subtitle,
+          selected: true,
+          onTap: noop,
+        ),
+      );
+
+      // Assert
+      expect(
+        tester.getSemantics(find.byType(HikaRadioCard)),
+        isSemantics(
+          label: '$title\n$subtitle',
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
````
