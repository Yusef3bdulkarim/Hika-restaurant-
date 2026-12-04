# design_system-05-10 — StarRating

## Problem
- The order rating screen needs 5 big stars (48 touch each), filled from the right in RTL, each one labelled for screen readers.

## Assumptions
- Labels and semantics from `HO-C-Controls` («1 من 5، سيئ جداً» … «5 من 5، ممتاز»); `M1-Selections` had older labels («نجمة واحدة»).
- Only star `value` reads «checked» (radio group), like the design's `aria-checked`.
- `value` 0 = not rated yet (all outline); `assert` 0..5.
- Read-only (`onChanged: null`) = 5 disabled radios. If E8 shows a past rating, a single «4 من 5» label may read better — decide there.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| 5 × `HikaPressable` (radio semantics) | One `Slider`-like control with adjust actions | Matches the design (radio group), each star is a direct tap target | 5 focus stops for TalkBack |
| `HikaIcon(star, filled:)` + color | Custom painter | Icons already exist (02-02), same stroke as the design | — |
| ARB keys per star (5) | One key with `{n}` + a select for the word | Plain strings are easy to read and translate | 5 keys instead of 1 |
| `Row(min, center)` | `Center` inside the widget | Caller decides placement; centers itself when stretched | — |
| Labels list built in `build` | Static map | Needs `context` for l10n | 5-item list per build (cheap) |

## Thinking steps
1. Compare both design pages → take `HO-C` (newer, 40 star, gap 4, new labels).
2. 5 ARB keys + `gen-l10n`.
3. Loop n = 1..5: filled when `n <= value`, checked when `n == value`, `onChanged(n)`.
4. `Row` follows `Directionality`, so star 1 is on the right in RTL with no extra code.
5. Gallery `Rating` (tappable + read-only), 7 tests, 10 mutations (all caught).

## Files
- `lib/core/widgets/star_rating.dart` — the widget.
- `lib/core/l10n/app_ar.arb` — `ratingStar1` … `ratingStar5` (+ generated files).
- `lib/core/dev/design_gallery/selection_sections.dart` — `RatingSection`.
- `lib/core/dev/design_gallery/design_gallery_page.dart` + its test — section added.
- `test/core/widgets/star_rating_test.dart` — 7 widget tests.

## Principles & patterns
- **Radio group semantics** — one choice out of 5, screen reader says «4 من 5، جيد, selected».
- **Touch target ≠ visual size** — 40 star in a 48 box.
- **Controlled component** — rating lives in the caller (later the rating Bloc).

## Tests
- `should fill stars up to value` (+ color and 40 size) / `should fill no star when value is 0`.
- `should call onChanged with n when star n is tapped` — stars 2 and 5.
- `should give each star a 48 touch area`.
- `should put star 1 on the right in RTL`.
- `should label each star «n من 5، …»` — all 5 labels, only star 4 checked.
- `should ignore taps when onChanged is null`.
- Not tested: the `assert` (debug guard).

## Quiz
1. Why is only one star «checked» even though 4 are filled?
2. What makes star 1 appear on the right without any `if (rtl)`?
3. Why 5 ARB keys instead of one key with a number?
4. What would change for TalkBack if `inMutuallyExclusiveGroup` were false?
5. How would you show a past rating read-only with a single spoken label?

## Diff
````diff
diff --git a/lib/core/dev/design_gallery/design_gallery_page.dart b/lib/core/dev/design_gallery/design_gallery_page.dart
index 29ed892..cb5b12a 100644
--- a/lib/core/dev/design_gallery/design_gallery_page.dart
+++ b/lib/core/dev/design_gallery/design_gallery_page.dart
@@ -34,6 +34,7 @@ class DesignGalleryPage extends StatelessWidget {
           ChecksSection(),
           QuantitySection(),
           SegmentedSection(),
+          RatingSection(),
         ],
       ),
     );
diff --git a/lib/core/dev/design_gallery/selection_sections.dart b/lib/core/dev/design_gallery/selection_sections.dart
index ac1a009..6ebe76b 100644
--- a/lib/core/dev/design_gallery/selection_sections.dart
+++ b/lib/core/dev/design_gallery/selection_sections.dart
@@ -9,6 +9,7 @@ import '../../widgets/hika_segmented.dart';
 import '../../widgets/hika_switch.dart';
 import '../../widgets/hika_toggle_chip.dart';
 import '../../widgets/qty_stepper.dart';
+import '../../widgets/star_rating.dart';
 import 'gallery_section.dart';
 
 /// Choice chips: normal, selected, unavailable; with and without a caption.
@@ -270,3 +271,34 @@ class _SegmentedSectionState extends State<SegmentedSection> {
     );
   }
 }
+
+/// Star rating: tappable (local state, starts at 4 like the design) and
+/// read-only.
+class RatingSection extends StatefulWidget {
+  const RatingSection({super.key});
+
+  @override
+  State<RatingSection> createState() => _RatingSectionState();
+}
+
+class _RatingSectionState extends State<RatingSection> {
+  var _rating = 4;
+
+  @override
+  Widget build(BuildContext context) {
+    return GallerySection(
+      title: 'Rating',
+      child: Column(
+        crossAxisAlignment: CrossAxisAlignment.stretch,
+        spacing: HikaSpacing.md,
+        children: [
+          StarRating(
+            value: _rating,
+            onChanged: (value) => setState(() => _rating = value),
+          ),
+          const StarRating(value: 2, onChanged: null),
+        ],
+      ),
+    );
+  }
+}
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index e7dfc36..7b2e0bf 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -109,5 +109,25 @@
         "example": "2"
       }
     }
+  },
+  "ratingStar1": "1 من 5، سيئ جداً",
+  "@ratingStar1": {
+    "description": "Screen-reader label of star 1 in the order rating."
+  },
+  "ratingStar2": "2 من 5، سيئ",
+  "@ratingStar2": {
+    "description": "Screen-reader label of star 2 in the order rating."
+  },
+  "ratingStar3": "3 من 5، مقبول",
+  "@ratingStar3": {
+    "description": "Screen-reader label of star 3 in the order rating."
+  },
+  "ratingStar4": "4 من 5، جيد",
+  "@ratingStar4": {
+    "description": "Screen-reader label of star 4 in the order rating."
+  },
+  "ratingStar5": "5 من 5، ممتاز",
+  "@ratingStar5": {
+    "description": "Screen-reader label of star 5 in the order rating."
   }
 }
diff --git a/lib/core/widgets/star_rating.dart b/lib/core/widgets/star_rating.dart
new file mode 100644
index 0000000..185c849
--- /dev/null
+++ b/lib/core/widgets/star_rating.dart
@@ -0,0 +1,66 @@
+import 'package:flutter/material.dart';
+
+import '../l10n/generated/app_localizations.dart';
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import 'hika_icon.dart';
+import 'hika_pressable.dart';
+
+/// Order rating (design `M1-Selections`, `HO-C-Controls`): 5 stars.
+///
+/// Stars 1..[value] are filled in `star`, the rest are a `borderStrong`
+/// outline. Star 1 sits on the start (fills from the right in RTL).
+/// Each star is a radio «n من 5، …»; only star [value] reads as checked.
+/// The caller owns [value] (0 = not rated yet). A null [onChanged] makes it
+/// read-only.
+class StarRating extends StatelessWidget {
+  const StarRating({required this.value, required this.onChanged, super.key})
+    : assert(value >= 0 && value <= max, 'value is 0 to 5');
+
+  final int value;
+  final ValueChanged<int>? onChanged;
+
+  static const max = 5;
+  static const _starSize = 40.0;
+  static const _gap = HikaSpacing.xs;
+
+  @override
+  Widget build(BuildContext context) {
+    final l10n = AppLocalizations.of(context);
+    final c = context.colors;
+    final onChanged = this.onChanged;
+    final labels = [
+      l10n.ratingStar1,
+      l10n.ratingStar2,
+      l10n.ratingStar3,
+      l10n.ratingStar4,
+      l10n.ratingStar5,
+    ];
+
+    return Row(
+      mainAxisSize: MainAxisSize.min,
+      mainAxisAlignment: MainAxisAlignment.center,
+      spacing: _gap,
+      children: [
+        for (var n = 1; n <= max; n++)
+          HikaPressable(
+            onTap: onChanged == null ? null : () => onChanged(n),
+            semanticLabel: labels[n - 1],
+            checked: n == value,
+            inMutuallyExclusiveGroup: true,
+            builder: (context, _) => SizedBox.square(
+              dimension: HikaSpacing.minTouchTarget,
+              child: Center(
+                child: HikaIcon(
+                  HikaIcons.star,
+                  filled: n <= value,
+                  size: _starSize,
+                  color: n <= value ? c.star : c.borderStrong,
+                ),
+              ),
+            ),
+          ),
+      ],
+    );
+  }
+}
diff --git a/test/core/dev/design_gallery/design_gallery_page_test.dart b/test/core/dev/design_gallery/design_gallery_page_test.dart
index ca2d386..9c198f4 100644
--- a/test/core/dev/design_gallery/design_gallery_page_test.dart
+++ b/test/core/dev/design_gallery/design_gallery_page_test.dart
@@ -21,6 +21,7 @@ void main() {
       'Checks',
       'Quantity',
       'Segmented and switch',
+      'Rating',
     ];
 
     // Smallest and largest supported widths, at the largest supported font scale.
diff --git a/test/core/widgets/star_rating_test.dart b/test/core/widgets/star_rating_test.dart
new file mode 100644
index 0000000..1e6bb43
--- /dev/null
+++ b/test/core/widgets/star_rating_test.dart
@@ -0,0 +1,137 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_icon.dart';
+import 'package:hika_app/core/widgets/hika_pressable.dart';
+import 'package:hika_app/core/widgets/star_rating.dart';
+
+void main() {
+  const colors = HikaColors.light;
+
+  void noop(int _) {}
+
+  Future<void> pump(WidgetTester tester, StarRating rating) =>
+      tester.pumpWidget(
+        MaterialApp(
+          theme: HikaTheme.light(),
+          locale: const Locale('ar'),
+          localizationsDelegates: AppLocalizations.localizationsDelegates,
+          supportedLocales: AppLocalizations.supportedLocales,
+          home: Center(child: rating),
+        ),
+      );
+
+  // Stars in build order: star 1 first.
+  List<HikaIcon> stars(WidgetTester tester) =>
+      tester.widgetList<HikaIcon>(find.byType(HikaIcon)).toList();
+
+  Finder star(int n) => find.byType(HikaPressable).at(n - 1);
+
+  group('StarRating', () {
+    testWidgets('should fill stars up to value', (tester) async {
+      // Arrange + Act
+      await pump(tester, StarRating(value: 3, onChanged: noop));
+
+      // Assert
+      final icons = stars(tester);
+      expect(icons.map((s) => s.filled), [true, true, true, false, false]);
+      expect(icons.first.color, colors.star);
+      expect(icons.last.color, colors.borderStrong);
+      expect(icons.first.size, 40);
+    });
+
+    testWidgets('should fill no star when value is 0', (tester) async {
+      // Arrange + Act
+      await pump(tester, StarRating(value: 0, onChanged: noop));
+
+      // Assert
+      expect(stars(tester).where((s) => s.filled), isEmpty);
+    });
+
+    testWidgets('should call onChanged with n when star n is tapped', (
+      tester,
+    ) async {
+      // Arrange
+      final values = <int>[];
+      await pump(tester, StarRating(value: 0, onChanged: values.add));
+
+      // Act
+      await tester.tap(star(2));
+      await tester.tap(star(5));
+
+      // Assert
+      expect(values, [2, 5]);
+    });
+
+    testWidgets('should give each star a 48 touch area', (tester) async {
+      // Arrange + Act
+      await pump(tester, StarRating(value: 0, onChanged: noop));
+
+      // Assert
+      for (var n = 1; n <= StarRating.max; n++) {
+        expect(tester.getSize(star(n)), const Size.square(48));
+      }
+    });
+
+    testWidgets('should put star 1 on the right in RTL', (tester) async {
+      // Arrange + Act (the app is forced to `ar`, so RTL)
+      await pump(tester, StarRating(value: 1, onChanged: noop));
+
+      // Assert
+      expect(
+        tester.getCenter(star(1)).dx,
+        greaterThan(tester.getCenter(star(5)).dx),
+      );
+    });
+
+    testWidgets('should label each star «n من 5، …»', (tester) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pump(tester, StarRating(value: 4, onChanged: noop));
+
+      // Assert: only the chosen star reads as checked.
+      const labels = [
+        '1 من 5، سيئ جداً',
+        '2 من 5، سيئ',
+        '3 من 5، مقبول',
+        '4 من 5، جيد',
+        '5 من 5، ممتاز',
+      ];
+      for (var n = 1; n <= StarRating.max; n++) {
+        expect(
+          tester.getSemantics(star(n)),
+          isSemantics(
+            label: labels[n - 1],
+            isButton: true,
+            hasCheckedState: true,
+            isChecked: n == 4,
+            isInMutuallyExclusiveGroup: true,
+            hasEnabledState: true,
+            isEnabled: true,
+            hasTapAction: true,
+          ),
+        );
+      }
+      semantics.dispose();
+    });
+
+    testWidgets('should ignore taps when onChanged is null', (tester) async {
+      // Arrange
+      await pump(tester, const StarRating(value: 2, onChanged: null));
+
+      // Act
+      await tester.tap(star(4));
+      await tester.pump();
+
+      // Assert
+      for (var n = 1; n <= StarRating.max; n++) {
+        expect(tester.widget<HikaPressable>(star(n)).onTap, isNull);
+      }
+      expect(stars(tester).where((s) => s.filled).length, 2);
+    });
+  });
+}
````
