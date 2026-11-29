# design_system-05-08 — HikaSegmented<T>

## Problem
- Delivery / pickup (and later other 2-3 option switches) need a pill segmented control with a sliding white thumb.

## Assumptions
- Curve `Curves.easeInOut`: the design gives only the time (200 ms), and `HikaMotion` has no standard curve token.
- Height is **min** 52 (thumb 44 + 4 + 4), not fixed: at 130 % font a long label wraps instead of being cut.
- 8 px side padding inside each segment so text never touches the thumb edge (not in the design).
- `selected` must be one of the values, and 2+ segments (`assert`s).
- Gallery section is stateful (`setState`, local demo state) so the slide can be checked by hand.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Custom on `HikaPressable` | Material `SegmentedButton` | M3 segmented has outlined segments + check icon, no sliding thumb | Own ~150 lines |
| Thumb = `AnimatedAlign` + `FractionallySizedBox(1/n)` | `AnimatedPositioned` + `LayoutBuilder` | No size math; `AlignmentDirectional` handles RTL for free | Alignment formula `-1 + 2i/(n-1)` needs a comment |
| Duration `zero` when `disableAnimationsOf` | Always animate | Reduced-motion rule from 01 tokens | — |
| Tapping the selected segment does nothing | Call `onChanged` anyway | Caller (Bloc) gets only real changes, no duplicate events | Tap gives no feedback beyond press scale |
| Generic `T` + `HikaSegment<T>` | `int index` | Caller works with its own enum (e.g. `FulfillmentType`) | Generic private `_SegmentButton<T>` |
| Each segment's tap area = full track height (52) | Only the 44 thumb area | Meets the 48 touch rule | Touch areas touch each other (no gap) — fine for a pick-one |

## Thinking steps
1. Read `M1-Selections` + `HO-C-Controls`: track, thumb, weights, icon 20 + gap 6, 200 ms.
2. Split layers: track (decoration) → thumb (animated) → labels (taps) in a `Stack`.
3. Align thumb and labels on the same 4 px side padding so they line up exactly.
4. Reduced motion, semantics (radio per segment), RTL by `AlignmentDirectional`.
5. Gallery `Segmented`, tests, 8 mutations (all caught).

## Files
- `lib/core/widgets/hika_segmented.dart` — `HikaSegment<T>`, `HikaSegmented<T>`, `_SegmentButton`.
- `lib/core/dev/design_gallery/selection_sections.dart` — `SegmentedSection` (2 with icons, 3 text-only), tappable.
- `lib/core/dev/design_gallery/design_gallery_page.dart` + its test — section added.
- `test/core/widgets/hika_segmented_test.dart` — 7 widget tests.

## Principles & patterns
- **Implicit animation** (`AnimatedAlign`) — Flutter owns the controller; explicit `AnimationController` would be overkill here.
- **Directional layout** — `AlignmentDirectional` / `Row` follow `Directionality`, no `if (rtl)`.
- **Generics for type-safe values** — overkill if the control only ever took strings.
- **Controlled component** — selection lives in the caller.

## Tests
- `should call onChanged with the tapped value` / `should not call onChanged when the selected segment is tapped`.
- `should move thumb to the selected segment` — thumb center = label center after settle.
- `should not animate when animations are disabled` — thumb is at the target after one frame.
- `should put the first segment on the right in RTL`.
- `should give each segment equal width and at least 48 touch` — 156 + 156 in a 320 track.
- `should expose checked semantics on the selected segment` — both segments: checked / not, mutually exclusive.
- Not tested: label weight 600 / 500 (same `bodySemibold` / `bodyStrong` switch as the chips).

## Quiz
1. What does `AlignmentDirectional(-1 + 2 * i / (n - 1), 0)` give for i = 1 of 3, and where is that in RTL?
2. Why is the thumb in `Positioned.fill` while the labels row is not positioned?
3. Why does tapping the selected segment not call `onChanged`?
4. How does the reduced-motion test prove there is no animation?
5. When would `AnimationController` be a better choice than `AnimatedAlign`?

## Diff
````diff
diff --git a/lib/core/dev/design_gallery/design_gallery_page.dart b/lib/core/dev/design_gallery/design_gallery_page.dart
index d8bf43f..29ed892 100644
--- a/lib/core/dev/design_gallery/design_gallery_page.dart
+++ b/lib/core/dev/design_gallery/design_gallery_page.dart
@@ -33,6 +33,7 @@ class DesignGalleryPage extends StatelessWidget {
           ChipsSection(),
           ChecksSection(),
           QuantitySection(),
+          SegmentedSection(),
         ],
       ),
     );
diff --git a/lib/core/dev/design_gallery/selection_sections.dart b/lib/core/dev/design_gallery/selection_sections.dart
index 19c4ed5..161f10d 100644
--- a/lib/core/dev/design_gallery/selection_sections.dart
+++ b/lib/core/dev/design_gallery/selection_sections.dart
@@ -5,6 +5,7 @@ import '../../widgets/hika_check_row.dart';
 import '../../widgets/hika_choice_chip.dart';
 import '../../widgets/hika_icon.dart';
 import '../../widgets/hika_radio_card.dart';
+import '../../widgets/hika_segmented.dart';
 import '../../widgets/hika_toggle_chip.dart';
 import '../../widgets/qty_stepper.dart';
 import 'gallery_section.dart';
@@ -193,3 +194,55 @@ class QuantitySection extends StatelessWidget {
     );
   }
 }
+
+/// Segmented: delivery / pickup with icons, and 3 text options.
+/// Tappable (local state) so the thumb slide can be checked by hand.
+class SegmentedSection extends StatefulWidget {
+  const SegmentedSection({super.key});
+
+  @override
+  State<SegmentedSection> createState() => _SegmentedSectionState();
+}
+
+class _SegmentedSectionState extends State<SegmentedSection> {
+  var _method = 'delivery';
+  var _period = 1;
+
+  @override
+  Widget build(BuildContext context) {
+    return GallerySection(
+      title: 'Segmented',
+      child: Column(
+        crossAxisAlignment: CrossAxisAlignment.stretch,
+        spacing: HikaSpacing.md,
+        children: [
+          HikaSegmented<String>(
+            segments: const [
+              HikaSegment(
+                value: 'delivery',
+                label: 'توصيل',
+                icon: HikaIcons.delivery,
+              ),
+              HikaSegment(
+                value: 'pickup',
+                label: 'استلام من الفرع',
+                icon: HikaIcons.branch,
+              ),
+            ],
+            selected: _method,
+            onChanged: (value) => setState(() => _method = value),
+          ),
+          HikaSegmented<int>(
+            segments: const [
+              HikaSegment(value: 0, label: 'اليوم'),
+              HikaSegment(value: 1, label: 'الأسبوع'),
+              HikaSegment(value: 2, label: 'الشهر'),
+            ],
+            selected: _period,
+            onChanged: (value) => setState(() => _period = value),
+          ),
+        ],
+      ),
+    );
+  }
+}
diff --git a/lib/core/widgets/hika_segmented.dart b/lib/core/widgets/hika_segmented.dart
new file mode 100644
index 0000000..42b92bb
--- /dev/null
+++ b/lib/core/widgets/hika_segmented.dart
@@ -0,0 +1,152 @@
+import 'package:flutter/material.dart';
+
+import '../theme/hika_motion.dart';
+import '../theme/hika_radii.dart';
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import 'hika_icon.dart';
+import 'hika_pressable.dart';
+
+/// One option of a [HikaSegmented].
+class HikaSegment<T> {
+  const HikaSegment({required this.value, required this.label, this.icon});
+
+  final T value;
+  final String label;
+  final HikaIcons? icon;
+}
+
+/// Pick-one segmented control (design `M1-Selections`): delivery / pickup.
+///
+/// Equal columns on a muted pill track. A white thumb marks [selected] and
+/// slides to a new choice over [HikaMotion.base] (no slide with reduced motion).
+/// The caller owns the selection; [onChanged] gets a newly tapped value only.
+/// The first segment sits on the start (right in RTL).
+class HikaSegmented<T> extends StatelessWidget {
+  const HikaSegmented({
+    required this.segments,
+    required this.selected,
+    required this.onChanged,
+    super.key,
+  }) : assert(segments.length >= 2, 'A segmented control needs 2+ options');
+
+  final List<HikaSegment<T>> segments;
+  final T selected;
+  final ValueChanged<T> onChanged;
+
+  static const _trackPadding = HikaSpacing.xs;
+
+  // Thumb 44 + track padding 4 above and below.
+  static const _minHeight = 52.0;
+
+  @override
+  Widget build(BuildContext context) {
+    final c = context.colors;
+    final index = segments.indexWhere((s) => s.value == selected);
+    assert(index != -1, 'selected must be one of the segment values');
+    final n = segments.length;
+
+    return Container(
+      decoration: BoxDecoration(
+        color: c.surfaceMuted,
+        borderRadius: BorderRadius.circular(HikaRadii.full),
+      ),
+      child: Stack(
+        children: [
+          Positioned.fill(
+            child: Padding(
+              padding: const EdgeInsets.all(_trackPadding),
+              child: AnimatedAlign(
+                // -1 = start, 1 = end, spread evenly between.
+                alignment: AlignmentDirectional(-1 + 2 * index / (n - 1), 0),
+                duration: MediaQuery.disableAnimationsOf(context)
+                    ? Duration.zero
+                    : HikaMotion.base,
+                curve: Curves.easeInOut,
+                child: FractionallySizedBox(
+                  widthFactor: 1 / n,
+                  heightFactor: 1,
+                  child: DecoratedBox(
+                    decoration: BoxDecoration(
+                      color: c.surface,
+                      borderRadius: BorderRadius.circular(HikaRadii.full),
+                      border: Border.all(color: c.borderStrong),
+                    ),
+                  ),
+                ),
+              ),
+            ),
+          ),
+          Padding(
+            padding: const EdgeInsets.symmetric(horizontal: _trackPadding),
+            child: Row(
+              children: [
+                for (final segment in segments)
+                  Expanded(
+                    child: _SegmentButton(
+                      segment: segment,
+                      selected: segment.value == selected,
+                      onTap: () {
+                        if (segment.value != selected) onChanged(segment.value);
+                      },
+                    ),
+                  ),
+              ],
+            ),
+          ),
+        ],
+      ),
+    );
+  }
+}
+
+/// Label (and icon) of one segment. Its tap area is the full track height.
+class _SegmentButton<T> extends StatelessWidget {
+  const _SegmentButton({
+    required this.segment,
+    required this.selected,
+    required this.onTap,
+  });
+
+  final HikaSegment<T> segment;
+  final bool selected;
+  final VoidCallback onTap;
+
+  static const _iconSize = 20.0;
+
+  @override
+  Widget build(BuildContext context) {
+    final c = context.colors;
+    final t = context.textStyles;
+    final color = selected ? c.textPrimary : c.textSecondary;
+    final icon = segment.icon;
+
+    return HikaPressable(
+      onTap: onTap,
+      checked: selected,
+      inMutuallyExclusiveGroup: true,
+      builder: (context, _) => ConstrainedBox(
+        constraints: const BoxConstraints(minHeight: HikaSegmented._minHeight),
+        child: Padding(
+          padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.sm),
+          child: Row(
+            mainAxisAlignment: MainAxisAlignment.center,
+            spacing: HikaSpacing.inline,
+            children: [
+              if (icon != null) HikaIcon(icon, size: _iconSize, color: color),
+              Flexible(
+                child: Text(
+                  segment.label,
+                  textAlign: TextAlign.center,
+                  style: (selected ? t.bodySemibold : t.bodyStrong).copyWith(
+                    color: color,
+                  ),
+                ),
+              ),
+            ],
+          ),
+        ),
+      ),
+    );
+  }
+}
diff --git a/test/core/dev/design_gallery/design_gallery_page_test.dart b/test/core/dev/design_gallery/design_gallery_page_test.dart
index a5ce54c..803973f 100644
--- a/test/core/dev/design_gallery/design_gallery_page_test.dart
+++ b/test/core/dev/design_gallery/design_gallery_page_test.dart
@@ -20,6 +20,7 @@ void main() {
       'Chips',
       'Checks',
       'Quantity',
+      'Segmented',
     ];
 
     // Smallest and largest supported widths, at the largest supported font scale.
diff --git a/test/core/widgets/hika_segmented_test.dart b/test/core/widgets/hika_segmented_test.dart
new file mode 100644
index 0000000..cc7389e
--- /dev/null
+++ b/test/core/widgets/hika_segmented_test.dart
@@ -0,0 +1,176 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_segmented.dart';
+
+void main() {
+  const delivery = 'توصيل';
+  const pickup = 'استلام';
+
+  const segments = [
+    HikaSegment(value: 'd', label: delivery),
+    HikaSegment(value: 'p', label: pickup),
+  ];
+
+  void noop(String _) {}
+
+  Future<void> pump(
+    WidgetTester tester, {
+    required String selected,
+    ValueChanged<String>? onChanged,
+    bool disableAnimations = false,
+  }) => tester.pumpWidget(
+    MaterialApp(
+      theme: HikaTheme.light(),
+      home: MediaQuery(
+        data: MediaQueryData(disableAnimations: disableAnimations),
+        child: Directionality(
+          textDirection: TextDirection.rtl,
+          child: Center(
+            child: SizedBox(
+              width: 320,
+              child: HikaSegmented<String>(
+                segments: segments,
+                selected: selected,
+                onChanged: onChanged ?? noop,
+              ),
+            ),
+          ),
+        ),
+      ),
+    ),
+  );
+
+  // The thumb is the only FractionallySizedBox.
+  double thumbX(WidgetTester tester) =>
+      tester.getCenter(find.byType(FractionallySizedBox)).dx;
+
+  double labelX(WidgetTester tester, String label) =>
+      tester.getCenter(find.text(label)).dx;
+
+  group('HikaSegmented', () {
+    testWidgets('should call onChanged with the tapped value', (tester) async {
+      // Arrange
+      final values = <String>[];
+      await pump(tester, selected: 'd', onChanged: values.add);
+
+      // Act
+      await tester.tap(find.text(pickup));
+
+      // Assert
+      expect(values, ['p']);
+    });
+
+    testWidgets(
+      'should not call onChanged when the selected segment is tapped',
+      (tester) async {
+        // Arrange
+        final values = <String>[];
+        await pump(tester, selected: 'd', onChanged: values.add);
+
+        // Act
+        await tester.tap(find.text(delivery));
+
+        // Assert
+        expect(values, isEmpty);
+      },
+    );
+
+    testWidgets('should move thumb to the selected segment', (tester) async {
+      // Arrange
+      await pump(tester, selected: 'd');
+      expect(thumbX(tester), moreOrLessEquals(labelX(tester, delivery)));
+
+      // Act
+      await pump(tester, selected: 'p');
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(thumbX(tester), moreOrLessEquals(labelX(tester, pickup)));
+    });
+
+    testWidgets('should not animate when animations are disabled', (
+      tester,
+    ) async {
+      // Arrange
+      await pump(tester, selected: 'd', disableAnimations: true);
+
+      // Act: one frame, no time passes.
+      await pump(tester, selected: 'p', disableAnimations: true);
+
+      // Assert
+      expect(thumbX(tester), moreOrLessEquals(labelX(tester, pickup)));
+    });
+
+    testWidgets('should put the first segment on the right in RTL', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, selected: 'd');
+
+      // Assert
+      expect(labelX(tester, delivery), greaterThan(labelX(tester, pickup)));
+    });
+
+    testWidgets('should give each segment equal width and at least 48 touch', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, selected: 'd');
+
+      // Assert: 320 track − 4 + 4 padding = 312, split in 2.
+      final buttons = find.descendant(
+        of: find
+            .descendant(
+              of: find.byType(HikaSegmented<String>),
+              matching: find.byType(Row),
+            )
+            .first,
+        matching: find.byType(Expanded),
+      );
+      expect(buttons, findsNWidgets(2));
+      for (final size in [
+        tester.getSize(buttons.at(0)),
+        tester.getSize(buttons.at(1)),
+      ]) {
+        expect(size.width, 156);
+        expect(size.height, greaterThanOrEqualTo(48));
+      }
+    });
+
+    testWidgets('should expose checked semantics on the selected segment', (
+      tester,
+    ) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pump(tester, selected: 'd');
+
+      // Assert
+      expect(
+        tester.getSemantics(find.text(delivery)),
+        isSemantics(
+          label: delivery,
+          isButton: true,
+          hasCheckedState: true,
+          isChecked: true,
+          isInMutuallyExclusiveGroup: true,
+          hasTapAction: true,
+        ),
+      );
+      expect(
+        tester.getSemantics(find.text(pickup)),
+        isSemantics(
+          label: pickup,
+          isButton: true,
+          hasCheckedState: true,
+          isChecked: false,
+          isInMutuallyExclusiveGroup: true,
+          hasTapAction: true,
+        ),
+      );
+      semantics.dispose();
+    });
+  });
+}
````
