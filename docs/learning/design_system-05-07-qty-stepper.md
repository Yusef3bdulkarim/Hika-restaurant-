# design_system-05-07 — QtyStepper

## Problem
- Cart rows and the item sheet need a `[+] count [−]` pill with 48 touch targets, a red trash at 1, and a count that screen readers announce.

## Assumptions
- Quantity is always ≥ 1 (`assert`): the design has no 0 state; the row disappears instead.
- Large count min width 28 (`HO-C-Controls`); compact 24.
- `onDecrement` is ignored at 1 (minus is disabled or becomes trash), so callers don't have to null it themselves.
- English ARB stays empty (`@@locale` only) → falls back to the Arabic template, same as all keys so far.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Pill drawn behind (`Stack` + `Positioned.fill` with 4 inset), buttons 48 high | Pill 40 + `OverflowBox` / hit-test padding | Touch area is real layout, so `getSize` and TalkBack focus see 48; no tricks | Widget box is 48 high, not 40 (callers lay it out as 48) |
| Named ctors `.compact` / `.large` + private size enum | `size` param / two widgets | Two fixed looks from the design, no free numbers from callers | Adding a 3rd size means editing the enum |
| Trash replaces minus only when `onRemove` is given | Always trash at 1 | Item sheet can't remove (minus disabled), cart can | Caller decides by passing `onRemove` |
| Count = `Semantics(liveRegion, label: «الكمية n», excludeSemantics)` | Plain `Text` | Screen reader hears the new number on every change | Label comes from ARB, so tests need localizations |
| Each end on `HikaPressable` with `semanticLabel` | `HikaIconButton` | Different look (no circle, 40×48), plan said don't touch it | Small private `_StepButton` |

## Thinking steps
1. Read both design pages: compact 40 / 48 touch (margin −4), large 52, trash at 1 in `errorFg`, minus `textDisabled` when off.
2. Model the 3 states of the end button: minus, disabled minus, trash.
3. Keep touch area in layout (Stack) instead of drawing outside it.
4. ARB keys + `gen-l10n`, then gallery `Quantity`, then tests + 11 mutations (all caught).

## Files
- `lib/core/widgets/qty_stepper.dart` — stepper, `_StepButton`, `_StepperSize`.
- `lib/core/l10n/app_ar.arb` — `qtyIncrease`, `qtyDecrease`, `qtyRemove`, `qtyValue`.
- `lib/core/dev/design_gallery/selection_sections.dart` — `QuantitySection` (4 states).
- `lib/core/dev/design_gallery/design_gallery_page.dart` + its test — section added.
- `test/core/widgets/qty_stepper_test.dart` — 9 widget tests.

## Principles & patterns
- **Touch target ≠ visual size** — 48 hit area around a 40 pill (WCAG / Material 48 rule).
- **Enhanced enum for variants** — sizes live in one table — overkill for a single size.
- **Null callback = disabled** — same as every 04/05 widget.
- **Live region** — announce changes without moving focus — overkill for static text.

## Tests
- `should show trash in errorFg and call onRemove when quantity is 1 and removable`.
- `should disable minus when quantity is 1 and not removable` — null tap + `textDisabled`.
- `should call onDecrement when quantity is above 1` / `should call onIncrement when plus is tapped`.
- `should disable plus when onIncrement is null`.
- `should give each button a 48 touch area while the pill is 40` / `should be 52 high when large`.
- `should mark count as live region with «الكمية n»`.
- `should put plus on the right in RTL`.
- Not tested: the `assert` (debug-only guard, not behavior).

## Quiz
1. Why is the stepper widget 48 high when the pill you see is 40?
2. What does `liveRegion: true` change for a TalkBack user?
3. Why does the item sheet not pass `onRemove`?
4. Why a private enum for sizes instead of a `double height` param?
5. What would break if the `Row` used `TextDirection.ltr`?

## Diff
````diff
diff --git a/lib/core/dev/design_gallery/design_gallery_page.dart b/lib/core/dev/design_gallery/design_gallery_page.dart
index 65d106b..d8bf43f 100644
--- a/lib/core/dev/design_gallery/design_gallery_page.dart
+++ b/lib/core/dev/design_gallery/design_gallery_page.dart
@@ -32,6 +32,7 @@ class DesignGalleryPage extends StatelessWidget {
           InputsSection(),
           ChipsSection(),
           ChecksSection(),
+          QuantitySection(),
         ],
       ),
     );
diff --git a/lib/core/dev/design_gallery/selection_sections.dart b/lib/core/dev/design_gallery/selection_sections.dart
index 0d0d71c..19c4ed5 100644
--- a/lib/core/dev/design_gallery/selection_sections.dart
+++ b/lib/core/dev/design_gallery/selection_sections.dart
@@ -6,6 +6,7 @@ import '../../widgets/hika_choice_chip.dart';
 import '../../widgets/hika_icon.dart';
 import '../../widgets/hika_radio_card.dart';
 import '../../widgets/hika_toggle_chip.dart';
+import '../../widgets/qty_stepper.dart';
 import 'gallery_section.dart';
 
 /// Choice chips: normal, selected, unavailable; with and without a caption.
@@ -157,3 +158,38 @@ class ChecksSection extends StatelessWidget {
     );
   }
 }
+
+/// Qty steppers: compact at 2, compact at 1 (trash), large at 1 (minus off),
+/// large with plus off (max reached).
+class QuantitySection extends StatelessWidget {
+  const QuantitySection({super.key});
+
+  static void _noop() {}
+
+  @override
+  Widget build(BuildContext context) {
+    return const GallerySection(
+      title: 'Quantity',
+      child: Wrap(
+        spacing: HikaSpacing.lg,
+        runSpacing: HikaSpacing.md,
+        crossAxisAlignment: WrapCrossAlignment.center,
+        children: [
+          QtyStepper.compact(
+            quantity: 2,
+            onIncrement: _noop,
+            onDecrement: _noop,
+          ),
+          QtyStepper.compact(
+            quantity: 1,
+            onIncrement: _noop,
+            onDecrement: _noop,
+            onRemove: _noop,
+          ),
+          QtyStepper.large(quantity: 1, onIncrement: _noop, onDecrement: _noop),
+          QtyStepper.large(quantity: 10, onIncrement: null, onDecrement: _noop),
+        ],
+      ),
+    );
+  }
+}
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index b5e6aca..e7dfc36 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -87,5 +87,27 @@
   "searchClear": "مسح البحث",
   "@searchClear": {
     "description": "Screen-reader label of the clear button inside the search field."
+  },
+  "qtyIncrease": "زيادة الكمية",
+  "@qtyIncrease": {
+    "description": "Screen-reader label of the plus button in a quantity stepper."
+  },
+  "qtyDecrease": "تقليل الكمية",
+  "@qtyDecrease": {
+    "description": "Screen-reader label of the minus button in a quantity stepper."
+  },
+  "qtyRemove": "حذف من السلة",
+  "@qtyRemove": {
+    "description": "Screen-reader label of the trash button that replaces minus when the quantity is 1 and the item can be removed."
+  },
+  "qtyValue": "الكمية {count}",
+  "@qtyValue": {
+    "description": "Screen-reader text of the quantity stepper count, announced when it changes. count is pre-formatted with Western digits.",
+    "placeholders": {
+      "count": {
+        "type": "String",
+        "example": "2"
+      }
+    }
   }
 }
diff --git a/lib/core/widgets/qty_stepper.dart b/lib/core/widgets/qty_stepper.dart
new file mode 100644
index 0000000..8c8944d
--- /dev/null
+++ b/lib/core/widgets/qty_stepper.dart
@@ -0,0 +1,184 @@
+import 'package:flutter/material.dart';
+
+import '../l10n/generated/app_localizations.dart';
+import '../theme/hika_radii.dart';
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import '../utils/formatters.dart';
+import 'hika_icon.dart';
+import 'hika_pressable.dart';
+
+/// `[+] count [−]` pill (design `HO-C-Controls`): cart rows, item sheet.
+///
+/// The caller owns [quantity]. A null callback disables its button.
+/// At 1, [onRemove] turns minus into a red trash («حذف من السلة»);
+/// without it, minus is disabled. Plus sits on the start (right in RTL).
+/// The count is a live region, so screen readers hear «الكمية n» on change.
+class QtyStepper extends StatelessWidget {
+  /// 40 pill, each button 48 high to touch (cart row).
+  const QtyStepper.compact({
+    required this.quantity,
+    required this.onIncrement,
+    required this.onDecrement,
+    this.onRemove,
+    super.key,
+  }) : _size = _StepperSize.compact,
+       assert(quantity >= 1, 'A stepper starts at 1');
+
+  /// 52 pill, next to the fixed bottom button (item sheet).
+  const QtyStepper.large({
+    required this.quantity,
+    required this.onIncrement,
+    required this.onDecrement,
+    this.onRemove,
+    super.key,
+  }) : _size = _StepperSize.large,
+       assert(quantity >= 1, 'A stepper starts at 1');
+
+  final int quantity;
+  final VoidCallback? onIncrement;
+
+  /// Used above 1.
+  final VoidCallback? onDecrement;
+
+  /// Used at 1, in place of minus.
+  final VoidCallback? onRemove;
+  final _StepperSize _size;
+
+  @override
+  Widget build(BuildContext context) {
+    final l10n = AppLocalizations.of(context);
+    final c = context.colors;
+    final count = formatNumber(quantity);
+    final removing = quantity == 1 && onRemove != null;
+    // The pill is drawn this much inside the touch height (4 when compact).
+    final inset = (_size.touchHeight - _size.pillHeight) / 2;
+
+    return Stack(
+      children: [
+        Positioned.fill(
+          top: inset,
+          bottom: inset,
+          child: DecoratedBox(
+            decoration: BoxDecoration(
+              color: c.surface,
+              borderRadius: BorderRadius.circular(HikaRadii.full),
+              border: Border.all(color: c.borderStrong),
+            ),
+          ),
+        ),
+        Row(
+          mainAxisSize: MainAxisSize.min,
+          children: [
+            _StepButton(
+              icon: HikaIcons.plus,
+              label: l10n.qtyIncrease,
+              color: c.textPrimary,
+              size: _size,
+              onTap: onIncrement,
+            ),
+            Semantics(
+              liveRegion: true,
+              label: l10n.qtyValue(count),
+              excludeSemantics: true,
+              child: ConstrainedBox(
+                constraints: BoxConstraints(minWidth: _size.countMinWidth),
+                child: Text(
+                  count,
+                  textAlign: TextAlign.center,
+                  style: context.textStyles.title.copyWith(
+                    color: c.textPrimary,
+                  ),
+                ),
+              ),
+            ),
+            if (removing)
+              _StepButton(
+                icon: HikaIcons.trash,
+                label: l10n.qtyRemove,
+                color: c.errorFg,
+                size: _size,
+                onTap: onRemove,
+              )
+            else
+              _StepButton(
+                icon: HikaIcons.minus,
+                label: l10n.qtyDecrease,
+                color: c.textPrimary,
+                size: _size,
+                onTap: quantity > 1 ? onDecrement : null,
+              ),
+          ],
+        ),
+      ],
+    );
+  }
+}
+
+/// One end of the pill. Disabled = null [onTap], drawn in `textDisabled`.
+class _StepButton extends StatelessWidget {
+  const _StepButton({
+    required this.icon,
+    required this.label,
+    required this.color,
+    required this.size,
+    required this.onTap,
+  });
+
+  final HikaIcons icon;
+  final String label;
+  final Color color;
+  final _StepperSize size;
+  final VoidCallback? onTap;
+
+  @override
+  Widget build(BuildContext context) {
+    return HikaPressable(
+      onTap: onTap,
+      semanticLabel: label,
+      builder: (context, _) => SizedBox(
+        width: size.buttonWidth,
+        height: size.touchHeight,
+        child: Center(
+          child: HikaIcon(
+            icon,
+            size: size.iconSize,
+            color: onTap == null ? context.colors.textDisabled : color,
+          ),
+        ),
+      ),
+    );
+  }
+}
+
+/// Sizes from `HO-C-Controls`.
+enum _StepperSize {
+  compact(
+    pillHeight: 40,
+    touchHeight: HikaSpacing.minTouchTarget,
+    buttonWidth: 40,
+    iconSize: 18,
+    countMinWidth: 24,
+  ),
+  large(
+    pillHeight: 52,
+    touchHeight: 52,
+    buttonWidth: 44,
+    iconSize: 20,
+    countMinWidth: 28,
+  );
+
+  const _StepperSize({
+    required this.pillHeight,
+    required this.touchHeight,
+    required this.buttonWidth,
+    required this.iconSize,
+    required this.countMinWidth,
+  });
+
+  final double pillHeight;
+  final double touchHeight;
+  final double buttonWidth;
+  final double iconSize;
+  final double countMinWidth;
+}
diff --git a/test/core/dev/design_gallery/design_gallery_page_test.dart b/test/core/dev/design_gallery/design_gallery_page_test.dart
index d4d90dc..a5ce54c 100644
--- a/test/core/dev/design_gallery/design_gallery_page_test.dart
+++ b/test/core/dev/design_gallery/design_gallery_page_test.dart
@@ -19,6 +19,7 @@ void main() {
       'Inputs',
       'Chips',
       'Checks',
+      'Quantity',
     ];
 
     // Smallest and largest supported widths, at the largest supported font scale.
diff --git a/test/core/widgets/qty_stepper_test.dart b/test/core/widgets/qty_stepper_test.dart
new file mode 100644
index 0000000..6af22fd
--- /dev/null
+++ b/test/core/widgets/qty_stepper_test.dart
@@ -0,0 +1,211 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_icon.dart';
+import 'package:hika_app/core/widgets/hika_pressable.dart';
+import 'package:hika_app/core/widgets/qty_stepper.dart';
+
+void main() {
+  const colors = HikaColors.light;
+
+  void noop() {}
+
+  Future<void> pump(WidgetTester tester, QtyStepper stepper) =>
+      tester.pumpWidget(
+        MaterialApp(
+          theme: HikaTheme.light(),
+          locale: const Locale('ar'),
+          localizationsDelegates: AppLocalizations.localizationsDelegates,
+          supportedLocales: AppLocalizations.supportedLocales,
+          home: Center(child: stepper),
+        ),
+      );
+
+  Finder icon(HikaIcons value) =>
+      find.byWidgetPredicate((w) => w is HikaIcon && w.icon == value);
+
+  Finder button(HikaIcons value) =>
+      find.ancestor(of: icon(value), matching: find.byType(HikaPressable));
+
+  Finder pill() => find
+      .descendant(
+        of: find.byType(QtyStepper),
+        matching: find.byType(DecoratedBox),
+      )
+      .first;
+
+  group('QtyStepper', () {
+    testWidgets(
+      'should show trash in errorFg and call onRemove when quantity is 1 and removable',
+      (tester) async {
+        // Arrange
+        var removes = 0;
+        await pump(
+          tester,
+          QtyStepper.compact(
+            quantity: 1,
+            onIncrement: noop,
+            onDecrement: noop,
+            onRemove: () => removes++,
+          ),
+        );
+
+        // Act
+        await tester.tap(button(HikaIcons.trash));
+
+        // Assert
+        expect(icon(HikaIcons.minus), findsNothing);
+        expect(
+          tester.widget<HikaIcon>(icon(HikaIcons.trash)).color,
+          colors.errorFg,
+        );
+        expect(removes, 1);
+      },
+    );
+
+    testWidgets('should disable minus when quantity is 1 and not removable', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        QtyStepper.compact(quantity: 1, onIncrement: noop, onDecrement: noop),
+      );
+
+      // Assert
+      expect(icon(HikaIcons.trash), findsNothing);
+      expect(
+        tester.widget<HikaPressable>(button(HikaIcons.minus)).onTap,
+        isNull,
+      );
+      expect(
+        tester.widget<HikaIcon>(icon(HikaIcons.minus)).color,
+        colors.textDisabled,
+      );
+    });
+
+    testWidgets('should call onDecrement when quantity is above 1', (
+      tester,
+    ) async {
+      // Arrange
+      var decrements = 0;
+      await pump(
+        tester,
+        QtyStepper.compact(
+          quantity: 2,
+          onIncrement: noop,
+          onDecrement: () => decrements++,
+          onRemove: noop,
+        ),
+      );
+
+      // Act
+      await tester.tap(button(HikaIcons.minus));
+
+      // Assert
+      expect(decrements, 1);
+    });
+
+    testWidgets('should call onIncrement when plus is tapped', (tester) async {
+      // Arrange
+      var increments = 0;
+      await pump(
+        tester,
+        QtyStepper.compact(
+          quantity: 2,
+          onIncrement: () => increments++,
+          onDecrement: noop,
+        ),
+      );
+
+      // Act
+      await tester.tap(button(HikaIcons.plus));
+
+      // Assert
+      expect(increments, 1);
+    });
+
+    testWidgets('should disable plus when onIncrement is null', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        QtyStepper.compact(quantity: 2, onIncrement: null, onDecrement: noop),
+      );
+
+      // Assert
+      expect(
+        tester.widget<HikaPressable>(button(HikaIcons.plus)).onTap,
+        isNull,
+      );
+      expect(
+        tester.widget<HikaIcon>(icon(HikaIcons.plus)).color,
+        colors.textDisabled,
+      );
+    });
+
+    testWidgets(
+      'should give each button a 48 touch area while the pill is 40',
+      (tester) async {
+        // Arrange + Act
+        await pump(
+          tester,
+          QtyStepper.compact(quantity: 2, onIncrement: noop, onDecrement: noop),
+        );
+
+        // Assert
+        expect(tester.getSize(button(HikaIcons.plus)), const Size(40, 48));
+        expect(tester.getSize(button(HikaIcons.minus)), const Size(40, 48));
+        expect(tester.getSize(pill()).height, 40);
+      },
+    );
+
+    testWidgets('should be 52 high when large', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        QtyStepper.large(quantity: 2, onIncrement: noop, onDecrement: noop),
+      );
+
+      // Assert
+      expect(tester.getSize(find.byType(QtyStepper)).height, 52);
+      expect(tester.getSize(pill()).height, 52);
+      expect(tester.getSize(button(HikaIcons.plus)).width, 44);
+    });
+
+    testWidgets('should mark count as live region with «الكمية n»', (
+      tester,
+    ) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pump(
+        tester,
+        QtyStepper.compact(quantity: 3, onIncrement: noop, onDecrement: noop),
+      );
+
+      // Assert
+      expect(
+        tester.getSemantics(find.text('3')),
+        isSemantics(label: 'الكمية 3', isLiveRegion: true),
+      );
+      semantics.dispose();
+    });
+
+    testWidgets('should put plus on the right in RTL', (tester) async {
+      // Arrange + Act (the app is forced to `ar`, so RTL)
+      await pump(
+        tester,
+        QtyStepper.compact(quantity: 2, onIncrement: noop, onDecrement: noop),
+      );
+
+      // Assert
+      expect(
+        tester.getCenter(button(HikaIcons.plus)).dx,
+        greaterThan(tester.getCenter(button(HikaIcons.minus)).dx),
+      );
+    });
+  });
+}
````
