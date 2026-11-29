# design_system-05-12 — Review fixes (sub-feature 05)

## Problem
- `@code-reviewer` (sonnet) on `develop...feat/ds-selections`: PASS, no must-fix; 5 should-fix + 5 nits. This task applies them.

## Assumptions
- User decisions: stepper buttons stay **40 wide × 48 high** (design rule «الشكل 40، بس مساحة اللمس 48 من فوق وتحت»); disabled + on switch gets a `textDisabled` thumb.
- Finding 10 (chip padding / 0.5 px shift) needs no code: E7's grid gives the chip its width; check in the manual 360 / 130 % pass.

## Decisions
| Finding | Fix | Why | Alternative |
|---|---|---|---|
| Stepper test name says «48» but asserts 40×48 | Renamed to `40 x 48 touch area` | A test name is a promise; design wants 40 wide | 48 wide (pill 128 → 144) — user said no |
| Disabled + on switch: white thumb on muted track (~1.1:1) | Thumb `textDisabled` when disabled + on, + test | Visible, still at the «on» end | Faded primary track (not a token) |
| Chip announced «محدد» while unavailable | `checked: selected && available`, + test | Same rule as `HikaCheckRow`: screen reader hears what the eye sees | — |
| Segmented: only n = 2 tested; no icon test | 3-segment thumb test + icon tint test | The alignment formula only matters for n ≥ 3 | — |
| Segmented: `assert` gone in release → hidden thumb | `throw ArgumentError` when `selected` is not a value, + test | «No silent failures» | Clamp (would show a wrong choice) |
| Radio card `Column` max size | `MainAxisSize.min` | Same as the other rows; no stretch in a bounded parent | — |
| `StarRating.max` name | `maxStars`; doc: a rating can change, not be cleared | Clearer, no clash with `dart:math max` | Private `_max` (tests use it) |
| Stepper `assert(quantity >= 1)` | Doc: caller drops the stepper instead of passing 0 | Bloc owner knows the rule | — |
| Switch test «should not toggle…» proved nothing about a tap | Renamed `should disable switch and title when onChanged is null` | Name matches what it asserts | — |

## Thinking steps
1. Sort findings: design questions (2) → ask the user; the rest → code.
2. Smallest change per finding, each with a test that fails without it.
3. 5 mutations on the new code, all caught; full suite 297.

## Files
- `lib/core/widgets/hika_choice_chip.dart`, `hika_switch.dart`, `hika_segmented.dart`, `hika_radio_card.dart`, `star_rating.dart`, `qty_stepper.dart` — fixes above.
- `test/core/widgets/hika_choice_chip_test.dart`, `hika_switch_test.dart`, `hika_segmented_test.dart`, `star_rating_test.dart`, `qty_stepper_test.dart` — new / renamed tests.

## Principles & patterns
- **One rule across a family** — disabled item is never announced as checked (chip, check row).
- **Fail loudly** — `throw` over `assert` when a wrong input would silently hide state in release.
- **Test the general case** — a generic widget (n options) needs a test beyond the minimum (n = 2).

## Tests
- `should not read as checked when selected but unavailable` (chip).
- `should use textDisabled thumb on muted track when disabled and on` (switch).
- `should put thumb under each of 3 segments` / `should tint the icon like the label when icon is given` / `should throw when selected is not a segment value` (segmented).
- Renamed: stepper `40 x 48 touch area`, switch `should disable switch and title when onChanged is null`.

## Quiz
1. Why does a test that passes but asserts less than its name claim count as a bug?
2. Why `throw` in `HikaSegmented` but `assert` in `QtyStepper`?
3. Which mutation of the alignment formula passes with 2 segments but fails with 3?
4. Why must the chip and the check row agree on «checked when unavailable»?
5. What trade-off did we accept by keeping the stepper buttons 40 wide?

## Diff
````diff
diff --git a/lib/core/widgets/hika_choice_chip.dart b/lib/core/widgets/hika_choice_chip.dart
index f0311b3..2b99e40 100644
--- a/lib/core/widgets/hika_choice_chip.dart
+++ b/lib/core/widgets/hika_choice_chip.dart
@@ -66,7 +66,8 @@ class HikaChoiceChip extends StatelessWidget {
 
     return HikaPressable(
       onTap: onTap,
-      checked: selected,
+      // Unavailable draws as not selected, so screen readers hear the same.
+      checked: selected && available,
       inMutuallyExclusiveGroup: true,
       builder: (context, _) => available
           ? content
diff --git a/lib/core/widgets/hika_radio_card.dart b/lib/core/widgets/hika_radio_card.dart
index fa42e88..ecaae86 100644
--- a/lib/core/widgets/hika_radio_card.dart
+++ b/lib/core/widgets/hika_radio_card.dart
@@ -75,6 +75,7 @@ class HikaRadioCard extends StatelessWidget {
               ),
             Expanded(
               child: Column(
+                mainAxisSize: MainAxisSize.min,
                 crossAxisAlignment: CrossAxisAlignment.start,
                 children: [
                   Text(
diff --git a/lib/core/widgets/hika_segmented.dart b/lib/core/widgets/hika_segmented.dart
index 42b92bb..db32e1c 100644
--- a/lib/core/widgets/hika_segmented.dart
+++ b/lib/core/widgets/hika_segmented.dart
@@ -43,7 +43,14 @@ class HikaSegmented<T> extends StatelessWidget {
   Widget build(BuildContext context) {
     final c = context.colors;
     final index = segments.indexWhere((s) => s.value == selected);
-    assert(index != -1, 'selected must be one of the segment values');
+    // Fail loudly in release too: a missing value would hide the thumb.
+    if (index == -1) {
+      throw ArgumentError.value(
+        selected,
+        'selected',
+        'must be one of the segment values',
+      );
+    }
     final n = segments.length;
 
     return Container(
diff --git a/lib/core/widgets/hika_switch.dart b/lib/core/widgets/hika_switch.dart
index 4af8691..7e73e8b 100644
--- a/lib/core/widgets/hika_switch.dart
+++ b/lib/core/widgets/hika_switch.dart
@@ -36,12 +36,17 @@ class HikaSwitch extends StatelessWidget {
       value: value,
       onChanged: onChanged,
       thumbColor: WidgetStateProperty.resolveWith((states) {
-        if (states.contains(WidgetState.selected)) return c.onPrimary;
-        if (states.contains(WidgetState.disabled)) return c.borderStrong;
+        final disabled = states.contains(WidgetState.disabled);
+        if (states.contains(WidgetState.selected)) {
+          // Disabled + on is not in the design: a grey thumb on the muted
+          // track (a white one would vanish), still at the "on" end.
+          return disabled ? c.textDisabled : c.onPrimary;
+        }
+        if (disabled) return c.borderStrong;
         return c.textSecondary;
       }),
       trackColor: WidgetStateProperty.resolveWith((states) {
-        // Disabled + on is not in the design: muted like disabled off.
+        // Disabled + on uses the muted track too (see the thumb above).
         if (states.contains(WidgetState.disabled)) return c.surfaceMuted;
         if (states.contains(WidgetState.selected)) return onColor;
         return c.surfaceMuted;
diff --git a/lib/core/widgets/qty_stepper.dart b/lib/core/widgets/qty_stepper.dart
index 8c8944d..f650f1b 100644
--- a/lib/core/widgets/qty_stepper.dart
+++ b/lib/core/widgets/qty_stepper.dart
@@ -35,6 +35,8 @@ class QtyStepper extends StatelessWidget {
   }) : _size = _StepperSize.large,
        assert(quantity >= 1, 'A stepper starts at 1');
 
+  /// 1 or more (asserted). When the last one is removed, the caller drops
+  /// the stepper instead of passing 0.
   final int quantity;
   final VoidCallback? onIncrement;
 
diff --git a/lib/core/widgets/star_rating.dart b/lib/core/widgets/star_rating.dart
index 185c849..3a3fb0d 100644
--- a/lib/core/widgets/star_rating.dart
+++ b/lib/core/widgets/star_rating.dart
@@ -11,16 +11,17 @@ import 'hika_pressable.dart';
 /// Stars 1..[value] are filled in `star`, the rest are a `borderStrong`
 /// outline. Star 1 sits on the start (fills from the right in RTL).
 /// Each star is a radio «n من 5، …»; only star [value] reads as checked.
-/// The caller owns [value] (0 = not rated yet). A null [onChanged] makes it
+/// The caller owns [value] (0 = not rated yet). Tapping star n always reports
+/// n, so a rating can change but not be cleared. A null [onChanged] makes it
 /// read-only.
 class StarRating extends StatelessWidget {
   const StarRating({required this.value, required this.onChanged, super.key})
-    : assert(value >= 0 && value <= max, 'value is 0 to 5');
+    : assert(value >= 0 && value <= maxStars, 'value is 0 to 5');
 
   final int value;
   final ValueChanged<int>? onChanged;
 
-  static const max = 5;
+  static const maxStars = 5;
   static const _starSize = 40.0;
   static const _gap = HikaSpacing.xs;
 
@@ -42,7 +43,7 @@ class StarRating extends StatelessWidget {
       mainAxisAlignment: MainAxisAlignment.center,
       spacing: _gap,
       children: [
-        for (var n = 1; n <= max; n++)
+        for (var n = 1; n <= maxStars; n++)
           HikaPressable(
             onTap: onChanged == null ? null : () => onChanged(n),
             semanticLabel: labels[n - 1],
diff --git a/test/core/widgets/hika_choice_chip_test.dart b/test/core/widgets/hika_choice_chip_test.dart
index 9d2a758..e46852d 100644
--- a/test/core/widgets/hika_choice_chip_test.dart
+++ b/test/core/widgets/hika_choice_chip_test.dart
@@ -201,5 +201,38 @@ void main() {
       );
       semantics.dispose();
     });
+
+    testWidgets('should not read as checked when selected but unavailable', (
+      tester,
+    ) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act: a picked slot that became full.
+      await pump(
+        tester,
+        const HikaChoiceChip(
+          label: label,
+          caption: 'مكتمل',
+          selected: true,
+          onTap: null,
+        ),
+      );
+
+      // Assert
+      expect(
+        tester.getSemantics(find.byType(HikaChoiceChip)),
+        isSemantics(
+          label: '$label\nمكتمل',
+          isButton: true,
+          hasCheckedState: true,
+          isChecked: false,
+          isInMutuallyExclusiveGroup: true,
+          hasEnabledState: true,
+          isEnabled: false,
+        ),
+      );
+      semantics.dispose();
+    });
   });
 }
diff --git a/test/core/widgets/hika_segmented_test.dart b/test/core/widgets/hika_segmented_test.dart
index cc7389e..03559a7 100644
--- a/test/core/widgets/hika_segmented_test.dart
+++ b/test/core/widgets/hika_segmented_test.dart
@@ -1,6 +1,8 @@
 import 'package:flutter/material.dart';
 import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
 import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_icon.dart';
 import 'package:hika_app/core/widgets/hika_segmented.dart';
 
 void main() {
@@ -17,6 +19,7 @@ void main() {
   Future<void> pump(
     WidgetTester tester, {
     required String selected,
+    List<HikaSegment<String>> items = segments,
     ValueChanged<String>? onChanged,
     bool disableAnimations = false,
   }) => tester.pumpWidget(
@@ -30,7 +33,7 @@ void main() {
             child: SizedBox(
               width: 320,
               child: HikaSegmented<String>(
-                segments: segments,
+                segments: items,
                 selected: selected,
                 onChanged: onChanged ?? noop,
               ),
@@ -172,5 +175,63 @@ void main() {
       );
       semantics.dispose();
     });
+
+    testWidgets('should put thumb under each of 3 segments', (tester) async {
+      // Arrange
+      const three = [
+        HikaSegment(value: 'a', label: 'اليوم'),
+        HikaSegment(value: 'b', label: 'الأسبوع'),
+        HikaSegment(value: 'c', label: 'الشهر'),
+      ];
+
+      for (final segment in three) {
+        // Act
+        await pump(
+          tester,
+          items: three,
+          selected: segment.value,
+          disableAnimations: true,
+        );
+
+        // Assert
+        expect(
+          thumbX(tester),
+          moreOrLessEquals(labelX(tester, segment.label)),
+          reason: segment.label,
+        );
+      }
+    });
+
+    testWidgets('should tint the icon like the label when icon is given', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        items: const [
+          HikaSegment(value: 'd', label: delivery, icon: HikaIcons.delivery),
+          HikaSegment(value: 'p', label: pickup, icon: HikaIcons.branch),
+        ],
+        selected: 'd',
+      );
+
+      // Assert
+      HikaIcon icon(HikaIcons value) => tester.widget<HikaIcon>(
+        find.byWidgetPredicate((w) => w is HikaIcon && w.icon == value),
+      );
+      expect(icon(HikaIcons.delivery).size, 20);
+      expect(icon(HikaIcons.delivery).color, HikaColors.light.textPrimary);
+      expect(icon(HikaIcons.branch).color, HikaColors.light.textSecondary);
+    });
+
+    testWidgets('should throw when selected is not a segment value', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, selected: 'x');
+
+      // Assert
+      expect(tester.takeException(), isArgumentError);
+    });
   });
 }
diff --git a/test/core/widgets/hika_switch_test.dart b/test/core/widgets/hika_switch_test.dart
index d764fc5..58df60e 100644
--- a/test/core/widgets/hika_switch_test.dart
+++ b/test/core/widgets/hika_switch_test.dart
@@ -76,6 +76,23 @@ void main() {
         expect(s.thumbColor!.resolve(disabledOff), colors.borderStrong);
       },
     );
+
+    testWidgets(
+      'should use textDisabled thumb on muted track when disabled and on',
+      (tester) async {
+        // Arrange
+        const disabledOn = {WidgetState.disabled, WidgetState.selected};
+
+        // Act
+        await pump(tester, const HikaSwitch(value: true, onChanged: null));
+
+        // Assert
+        final s = material(tester);
+        expect(s.thumbColor!.resolve(disabledOn), colors.textDisabled);
+        expect(s.trackColor!.resolve(disabledOn), colors.surfaceMuted);
+        expect(s.trackOutlineColor!.resolve(disabledOn), colors.border);
+      },
+    );
   });
 
   group('HikaSwitchRow', () {
@@ -113,7 +130,9 @@ void main() {
       expect(values, [false]);
     });
 
-    testWidgets('should not toggle when onChanged is null', (tester) async {
+    testWidgets('should disable switch and title when onChanged is null', (
+      tester,
+    ) async {
       // Arrange
       await pump(
         tester,
diff --git a/test/core/widgets/qty_stepper_test.dart b/test/core/widgets/qty_stepper_test.dart
index 6af22fd..87375ee 100644
--- a/test/core/widgets/qty_stepper_test.dart
+++ b/test/core/widgets/qty_stepper_test.dart
@@ -146,7 +146,7 @@ void main() {
     });
 
     testWidgets(
-      'should give each button a 48 touch area while the pill is 40',
+      'should give each button a 40 x 48 touch area while the pill is 40',
       (tester) async {
         // Arrange + Act
         await pump(
diff --git a/test/core/widgets/star_rating_test.dart b/test/core/widgets/star_rating_test.dart
index 1e6bb43..35431f1 100644
--- a/test/core/widgets/star_rating_test.dart
+++ b/test/core/widgets/star_rating_test.dart
@@ -70,7 +70,7 @@ void main() {
       await pump(tester, StarRating(value: 0, onChanged: noop));
 
       // Assert
-      for (var n = 1; n <= StarRating.max; n++) {
+      for (var n = 1; n <= StarRating.maxStars; n++) {
         expect(tester.getSize(star(n)), const Size.square(48));
       }
     });
@@ -101,7 +101,7 @@ void main() {
         '4 من 5، جيد',
         '5 من 5، ممتاز',
       ];
-      for (var n = 1; n <= StarRating.max; n++) {
+      for (var n = 1; n <= StarRating.maxStars; n++) {
         expect(
           tester.getSemantics(star(n)),
           isSemantics(
@@ -128,7 +128,7 @@ void main() {
       await tester.pump();
 
       // Assert
-      for (var n = 1; n <= StarRating.max; n++) {
+      for (var n = 1; n <= StarRating.maxStars; n++) {
         expect(tester.widget<HikaPressable>(star(n)).onTap, isNull);
       }
       expect(stars(tester).where((s) => s.filled).length, 2);
````
