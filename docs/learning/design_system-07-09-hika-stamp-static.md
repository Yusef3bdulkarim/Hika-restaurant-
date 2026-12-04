# design_system-07-09 — `HikaStamp` static

## Problem
- Order confirmed and order delivered get a "stamp on paper" moment (design `M1-Stamp`). This task draws the two faces still; the motion is 07-10

## Assumptions
- Order number shown raw (`1042`, no thousands comma): it is an id, not a quantity
- Delivered amount = `+` + `l10n.money(amount)` («+17 ج.م» like the design). The `+` is a number sign, not punctuation
- Spoken label = small label + value: «رقم الطلب 1042», «أضيف إلى رصيدك 17 ج.م» (built from the 2 ARB keys, no extra key)
- Text scales with the font setting (no fixed `TextScaler`): content is ~90 high in a 168 stamp, so 130 % still fits
- Order face: rings and content both `primary`; delivered: rings `positive`, content `positiveDeep` (contrast, per design)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| 2 named constructors + private `enum _StampKind` + `switch` | `sealed` subclasses · nullable `number` / `amount` | one widget, one build, exhaustive `switch`; no impossible "both null" state | `_value` is a `num` for both faces |
| Rings and word from `HikaLogo` variants (`rings`, `word`) | new SVGs / `CustomPaint` | 02-04 already vectorized them for this use | none |
| Number styles built in `build` from `t.priceLarge.copyWith(...)` | 2 new theme tokens · static styles from `HikaTextStyles.standard` | stamp only (plan decision 2); from the theme so a theme change still reaches them | sizes live in the widget |
| `Transform.rotate` + `Opacity` around a fixed 168 box | `RotatedBox` | any angle; layout size stays 168 (rotation is paint only) | the corners paint a bit outside the box |
| `Semantics(container, label, excludeSemantics)` | let each `Text` be read | one clear sentence instead of 3 bits | the label is built by concatenation (Arabic only app) |
| `static const size / angle / opacity` | literals | 07-10 needs the resting angle and size for the motion | public constants |

## Thinking steps
1. Read `M1-Stamp`: 168, rotate −8°, opacity 0.94, rings `inset 0`, content column gap 2: word 64 × 30 · 32/700 LTR · micro label; delivered: check 36 · 24/700 · micro
2. `HikaLogo` already has `rings` and `word` → the stamp is a `Stack` of rings + a centered `Column`
3. Colors per face with a record `(ring, ink)` from a `switch`
4. Gallery `Stamp` section + overflow list
5. Render once to a PNG (deleted) to check rings / word alignment and turn direction
6. Tests + 7 mutations (angle sign, opacity, ring color, ink color, LTR, exclude semantics, check size): each caught

## Files
- `lib/core/widgets/hika_stamp.dart` — the widget
- `lib/core/l10n/app_ar.arb` — `stampOrderNumber`, `stampAddedToBalance`
- `lib/core/dev/design_gallery/media_sections.dart` — `StampSection`
- `lib/core/dev/design_gallery/design_gallery_page.dart` — section added
- `test/core/dev/design_gallery/design_gallery_page_test.dart` — `Stamp` in the section list
- `test/core/widgets/hika_stamp_test.dart` — 6 tests

## Principles & patterns
- **Records + `switch` expressions** — `(ring, ink)` and `(label, content)` per face; overkill with one face
- **Paint-only transform** — rotation does not change layout, so callers place a 168 box
- **One semantic node for a graphic** — `excludeSemantics`; would be wrong if a child were interactive

## Tests
- `should be 168, turned −8 degrees and at 0.94 opacity` — size, rotation matrix, opacity (renamed from plan to name all 3)
- `should draw primary rings with the word, number and label when order` — colors of every part
- `should show the number left to right` — digits never flip in RTL
- `should draw positive rings with check and money in positiveDeep when delivered` — the green face
- `should read one label with the number` / `should read one label with the amount` — one sentence, parts not read alone
- Not tested: pixel look (no goldens in the project; checked by eye once)

## Quiz
1. Why does `Transform.rotate` not change the space the stamp takes in a layout?
2. Why `enum _StampKind` + 2 constructors instead of 2 nullable fields?
3. Why is the order number not passed through `formatNumber`?
4. What would a screen reader say without `excludeSemantics: true`?
5. Why are the 32 / 24 px styles built from `context.textStyles` and not from `HikaTextStyles.standard`?

## Diff
````diff
diff --git a/lib/core/dev/design_gallery/design_gallery_page.dart b/lib/core/dev/design_gallery/design_gallery_page.dart
index 832b5f2..3430b3d 100644
--- a/lib/core/dev/design_gallery/design_gallery_page.dart
+++ b/lib/core/dev/design_gallery/design_gallery_page.dart
@@ -48,6 +48,7 @@ class DesignGalleryPage extends StatelessWidget {
           StatusViewSection(),
           NavigationSection(),
           ImagesSection(),
+          StampSection(),
         ],
       ),
     );
diff --git a/lib/core/dev/design_gallery/media_sections.dart b/lib/core/dev/design_gallery/media_sections.dart
index 7bd79e8..68461c4 100644
--- a/lib/core/dev/design_gallery/media_sections.dart
+++ b/lib/core/dev/design_gallery/media_sections.dart
@@ -4,6 +4,7 @@ import '../../theme/hika_radii.dart';
 import '../../theme/hika_spacing.dart';
 import '../../widgets/category_circle.dart';
 import '../../widgets/hika_network_image.dart';
+import '../../widgets/hika_stamp.dart';
 import 'gallery_section.dart';
 
 /// Network images in the 3 shapes the app uses (`M1-Images`): card 1:1,
@@ -131,3 +132,23 @@ class _StateRow extends StatelessWidget {
     );
   }
 }
+
+/// The two stamp faces (`M1-Stamp`), still.
+class StampSection extends StatelessWidget {
+  const StampSection({super.key});
+
+  @override
+  Widget build(BuildContext context) {
+    return const GallerySection(
+      title: 'Stamp',
+      child: Wrap(
+        spacing: HikaSpacing.lg,
+        runSpacing: HikaSpacing.lg,
+        children: [
+          HikaStamp.order(number: 1042),
+          HikaStamp.delivered(amount: 17),
+        ],
+      ),
+    );
+  }
+}
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index 119c473..0e70a1d 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -198,6 +198,14 @@
       }
     }
   },
+  "stampOrderNumber": "رقم الطلب",
+  "@stampOrderNumber": {
+    "description": "Small label under the order number inside the Hika stamp (order confirmed screen)."
+  },
+  "stampAddedToBalance": "أضيف إلى رصيدك",
+  "@stampAddedToBalance": {
+    "description": "Small label under the cashback amount inside the green Hika stamp (order delivered)."
+  },
   "retry": "إعادة المحاولة",
   "@retry": {
     "description": "Button that tries a failed load again."
diff --git a/lib/core/widgets/hika_stamp.dart b/lib/core/widgets/hika_stamp.dart
new file mode 100644
index 0000000..71abb52
--- /dev/null
+++ b/lib/core/widgets/hika_stamp.dart
@@ -0,0 +1,109 @@
+import 'dart:math' as math;
+
+import 'package:flutter/material.dart';
+
+import '../l10n/generated/app_localizations.dart';
+import '../theme/theme_context.dart';
+import '../utils/formatters.dart';
+import 'hika_icon.dart';
+import 'hika_logo.dart';
+
+enum _StampKind { order, delivered }
+
+/// The Hika stamp (design `M1-Stamp`): the logo rings in one ink color with
+/// the order number or the added balance inside, 168, turned −8°, at 0.94
+/// opacity. Only on order confirmed and order delivered; anywhere else the
+/// app uses the plain [HikaLogo]. Screen readers hear one label.
+class HikaStamp extends StatelessWidget {
+  /// Order confirmed: `primary` rings, the word logo and [number].
+  const HikaStamp.order({required int number, super.key})
+    : _kind = _StampKind.order,
+      _value = number;
+
+  /// Order delivered: `positive` rings, a check and the [amount] added to
+  /// the balance in `positiveDeep`.
+  const HikaStamp.delivered({required num amount, super.key})
+    : _kind = _StampKind.delivered,
+      _value = amount;
+
+  static const size = 168.0;
+
+  /// −8°, the resting turn.
+  static const angle = -8 * math.pi / 180;
+  static const opacity = 0.94;
+
+  final _StampKind _kind;
+  final num _value;
+
+  @override
+  Widget build(BuildContext context) {
+    final c = context.colors;
+    final t = context.textStyles;
+    final l10n = AppLocalizations.of(context);
+    final (ring, ink) = switch (_kind) {
+      _StampKind.order => (c.primary, c.primary),
+      _StampKind.delivered => (c.positive, c.positiveDeep),
+    };
+    final small = t.micro.copyWith(color: ink);
+    // Stamp-only sizes, from `priceLarge` (20/700 Readex).
+    final number = t.priceLarge.copyWith(
+      fontSize: 32,
+      height: 40 / 32,
+      color: ink,
+    );
+    final amount = t.priceLarge.copyWith(
+      fontSize: 24,
+      height: 32 / 24,
+      color: ink,
+    );
+
+    final (label, content) = switch (_kind) {
+      _StampKind.order => (
+        '${l10n.stampOrderNumber} $_value',
+        [
+          HikaLogo(width: 64, variant: HikaLogoVariant.word, color: ink),
+          Text('$_value', textDirection: TextDirection.ltr, style: number),
+          Text(l10n.stampOrderNumber, style: small),
+        ],
+      ),
+      _StampKind.delivered => (
+        '${l10n.stampAddedToBalance} ${l10n.money(_value)}',
+        [
+          HikaIcon(HikaIcons.check, size: 36, color: ink),
+          Text('+${l10n.money(_value)}', style: amount),
+          Text(l10n.stampAddedToBalance, style: small),
+        ],
+      ),
+    };
+
+    return Semantics(
+      container: true,
+      label: label,
+      excludeSemantics: true,
+      child: Transform.rotate(
+        angle: angle,
+        child: Opacity(
+          opacity: opacity,
+          child: SizedBox.square(
+            dimension: size,
+            child: Stack(
+              alignment: Alignment.center,
+              children: [
+                HikaLogo(
+                  width: size,
+                  variant: HikaLogoVariant.rings,
+                  color: ring,
+                ),
+                Column(
+                  mainAxisSize: MainAxisSize.min,
+                  spacing: 2,
+                  children: content,
+                ),
+              ],
+            ),
+          ),
+        ),
+      ),
+    );
+  }
+}
diff --git a/test/core/dev/design_gallery/design_gallery_page_test.dart b/test/core/dev/design_gallery/design_gallery_page_test.dart
index 5066062..655d5a9 100644
--- a/test/core/dev/design_gallery/design_gallery_page_test.dart
+++ b/test/core/dev/design_gallery/design_gallery_page_test.dart
@@ -32,6 +32,7 @@ void main() {
       'Status view',
       'Navigation',
       'Images',
+      'Stamp',
     ];
 
     // Smallest and largest supported widths, at the largest supported font scale.
diff --git a/test/core/widgets/hika_stamp_test.dart b/test/core/widgets/hika_stamp_test.dart
new file mode 100644
index 0000000..e3a2800
--- /dev/null
+++ b/test/core/widgets/hika_stamp_test.dart
@@ -0,0 +1,123 @@
+import 'dart:math' as math;
+
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_icon.dart';
+import 'package:hika_app/core/widgets/hika_logo.dart';
+import 'package:hika_app/core/widgets/hika_stamp.dart';
+
+void main() {
+  const colors = HikaColors.light;
+  const amountText = '+17 ج.م';
+
+  Future<void> pump(WidgetTester tester, HikaStamp stamp) => tester.pumpWidget(
+    MaterialApp(
+      theme: HikaTheme.light(),
+      locale: const Locale('ar'),
+      localizationsDelegates: AppLocalizations.localizationsDelegates,
+      supportedLocales: AppLocalizations.supportedLocales,
+      home: Center(child: stamp),
+    ),
+  );
+
+  HikaLogo logo(WidgetTester tester, HikaLogoVariant variant) =>
+      tester.widget<HikaLogo>(
+        find.byWidgetPredicate((w) => w is HikaLogo && w.variant == variant),
+      );
+
+  Color? textColor(WidgetTester tester, String text) =>
+      tester.widget<Text>(find.text(text)).style?.color;
+
+  group('HikaStamp', () {
+    testWidgets('should be 168, turned −8 degrees and at 0.94 opacity', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, const HikaStamp.order(number: 1042));
+
+      // Assert
+      expect(tester.getSize(find.byType(HikaStamp)), const Size(168, 168));
+      final turn = tester.widget<Transform>(
+        find.descendant(
+          of: find.byType(HikaStamp),
+          matching: find.byType(Transform),
+        ),
+      );
+      expect(turn.transform, Matrix4.rotationZ(-8 * math.pi / 180));
+      expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 0.94);
+    });
+
+    testWidgets(
+      'should draw primary rings with the word, number and label when order',
+      (tester) async {
+        // Arrange + Act
+        await pump(tester, const HikaStamp.order(number: 1042));
+
+        // Assert
+        expect(logo(tester, HikaLogoVariant.rings).color, colors.primary);
+        expect(logo(tester, HikaLogoVariant.word).color, colors.primary);
+        expect(textColor(tester, '1042'), colors.primary);
+        expect(textColor(tester, 'رقم الطلب'), colors.primary);
+      },
+    );
+
+    testWidgets('should show the number left to right', (tester) async {
+      // Arrange + Act
+      await pump(tester, const HikaStamp.order(number: 1042));
+
+      // Assert
+      expect(
+        tester.widget<Text>(find.text('1042')).textDirection,
+        TextDirection.ltr,
+      );
+    });
+
+    testWidgets(
+      'should draw positive rings with check and money in positiveDeep '
+      'when delivered',
+      (tester) async {
+        // Arrange + Act
+        await pump(tester, const HikaStamp.delivered(amount: 17));
+
+        // Assert
+        expect(logo(tester, HikaLogoVariant.rings).color, colors.positive);
+        final check = tester.widget<HikaIcon>(find.byType(HikaIcon));
+        expect(
+          (check.icon, check.size, check.color),
+          (HikaIcons.check, 36, colors.positiveDeep),
+        );
+        expect(textColor(tester, amountText), colors.positiveDeep);
+        expect(textColor(tester, 'أضيف إلى رصيدك'), colors.positiveDeep);
+      },
+    );
+
+    testWidgets('should read one label with the number', (tester) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pump(tester, const HikaStamp.order(number: 1042));
+
+      // Assert
+      expect(find.bySemanticsLabel('رقم الطلب 1042'), findsOneWidget);
+      expect(find.bySemanticsLabel('1042'), findsNothing);
+      semantics.dispose();
+    });
+
+    testWidgets('should read one label with the amount', (tester) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pump(tester, const HikaStamp.delivered(amount: 17));
+
+      // Assert
+      expect(find.bySemanticsLabel('أضيف إلى رصيدك 17 ج.م'), findsOneWidget);
+      expect(find.bySemanticsLabel(amountText), findsNothing);
+      semantics.dispose();
+    });
+  });
+}
````
