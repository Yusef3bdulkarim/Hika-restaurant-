# design_system-06-01 — `bodySmall` + `labelStrong` text tokens

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- The feedback designs (`M1-Feedback`, `HO-C-Feedback`) use 14/400 (alert message, empty-state line, error block) and 14/600 (alert title, retry / snackbar links). Neither is in the `M1-Type` scale (`label` is 14/500 only).

## Assumptions
- `bodySmall` line height 22 (`M1-Feedback`); `HO-C` uses 1.5 (21). 22 keeps the 2 px grid with `body` (24).
- `labelStrong` keeps `label`'s line height (20).
- Gallery samples «ستظهر الأصناف هنا عند إضافتها» and «إعادة المحاولة»: real uses from the design.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| 2 new tokens (plan decision 2) | Stay on the scale (15 px body / bodySemibold) · local `copyWith` per widget | 3+ uses each in 06 → token (same rule as `bodySemibold` in 05). Matches the design size | Scale grows to 15 styles; the design's type page doesn't list them |
| Names `bodySmall` / `labelStrong` | `caption14`, `labelSemibold` | Follow the existing pairs: `body` / `bodyStrong`, `label` / `labelStrong` | `labelStrong` is 600 while `bodyStrong` is 500 — names don't map to one weight |
| Not added to Material `TextTheme` | Map to `bodySmall` / `labelLarge` slots | Plan: don't touch `HikaTheme` slots; our widgets read `context.textStyles` | Material widgets can't pick them up alone |

## Thinking steps
1. List the 14 px texts in the 3 design pages → two missing weights, each used 3+ times.
2. Add each field in all 4 places of the `ThemeExtension`: constructor, `standard`, `copyWith`, `lerp`.
3. Show both in the gallery `Type` section.
4. Test the values and the `lerp` lines; break each on purpose (bodySmall w400 → w500 + 22 → 20, labelStrong w600 → w700, labelStrong `lerp` line removed): the right tests failed, file restored from a backup.

## Files
- `lib/core/theme/hika_text_styles.dart` — `bodySmall` (14/400/22) and `labelStrong` (14/600/20), Readex
- `lib/core/dev/design_gallery/token_sections.dart` — two `Type` sample rows
- `test/core/theme/hika_text_styles_test.dart` — family list, 2 value tests, 1 lerp test

## Principles & patterns
- **Rule of two (DRY)** — styles used in 3+ widgets become tokens — overkill for a style one screen uses once.
- **ThemeExtension field checklist** — constructor, `standard`, `copyWith`, `lerp` — forgetting `lerp` silently keeps the old style during a theme change.

## Tests
- `should be 14 / 400 / 22 when bodySmall` — locks size, weight, line height (mutation fails it).
- `should be 14 / 600 / 20 when labelStrong` — same (mutation fails it).
- `should lerp the new styles when lerp t is 1` — added this time (05 skipped it): it also covers `copyWith`, because `other` is built with it. Removing the `lerp` line fails it.
- `should use Baloo for display and headings …` — now checks both are Readex.
- Not tested: visual use — no widget uses them yet (03 alert is the first).

## Quiz
1. Why is `bodySmall` 22 line height and not 21 like the `HO-C` page?
2. The lerp test builds `other` with `copyWith`. Which two bugs can it catch at once?
3. When would mapping the tokens to Material `TextTheme` slots become worth it?
4. `labelStrong` is 600 but `bodyStrong` is 500. Is the naming a problem? What would you name them?
5. Why a separate test per new style instead of rows in the `M1-Type` table test?

## Diff

````diff
diff --git a/lib/core/dev/design_gallery/token_sections.dart b/lib/core/dev/design_gallery/token_sections.dart
index c47178d..a771dc0 100644
--- a/lib/core/dev/design_gallery/token_sections.dart
+++ b/lib/core/dev/design_gallery/token_sections.dart
@@ -150,7 +150,9 @@ class TypeSection extends StatelessWidget {
     ('body', s.body, 'عجينة رفيعة، صلصة طماطم، موتزاريلا'),
     ('bodyStrong', s.bodyStrong, 'جارٍ تحضير طلبك'),
     ('bodySemibold', s.bodySemibold, 'أضف للسلة'),
+    ('bodySmall', s.bodySmall, 'ستظهر الأصناف هنا عند إضافتها'),
     ('label', s.label, 'وصف المكان وأقرب علامة مميزة'),
+    ('labelStrong', s.labelStrong, 'إعادة المحاولة'),
     ('caption', s.caption, 'تبقّى 5,000$_nbspج.م للوصول إلى المستوى الفضي'),
     ('micro', s.micro, 'الأكثر طلباً'),
     ('price', s.price, '220$_nbspج.م'),
diff --git a/lib/core/theme/hika_text_styles.dart b/lib/core/theme/hika_text_styles.dart
index c5813ed..4c66bda 100644
--- a/lib/core/theme/hika_text_styles.dart
+++ b/lib/core/theme/hika_text_styles.dart
@@ -15,7 +15,9 @@ class HikaTextStyles extends ThemeExtension<HikaTextStyles> {
     required this.body,
     required this.bodyStrong,
     required this.bodySemibold,
+    required this.bodySmall,
     required this.label,
+    required this.labelStrong,
     required this.caption,
     required this.micro,
     required this.price,
@@ -71,12 +73,24 @@ class HikaTextStyles extends ThemeExtension<HikaTextStyles> {
       fontWeight: FontWeight.w600,
       height: 24 / 15,
     ),
+    bodySmall: TextStyle(
+      fontFamily: HikaFonts.readex,
+      fontSize: 14,
+      fontWeight: FontWeight.w400,
+      height: 22 / 14,
+    ),
     label: TextStyle(
       fontFamily: HikaFonts.readex,
       fontSize: 14,
       fontWeight: FontWeight.w500,
       height: 20 / 14,
     ),
+    labelStrong: TextStyle(
+      fontFamily: HikaFonts.readex,
+      fontSize: 14,
+      fontWeight: FontWeight.w600,
+      height: 20 / 14,
+    ),
     caption: TextStyle(
       fontFamily: HikaFonts.readex,
       fontSize: 13,
@@ -123,9 +137,15 @@ class HikaTextStyles extends ThemeExtension<HikaTextStyles> {
   /// Button labels and selected controls: chips, radio titles, segmented, tabs.
   final TextStyle bodySemibold;
 
+  /// Alert messages, empty-state line, inline error text.
+  final TextStyle bodySmall;
+
   /// Input labels.
   final TextStyle label;
 
+  /// Alert titles and small links (retry, snackbar action).
+  final TextStyle labelStrong;
+
   /// Secondary details.
   final TextStyle caption;
 
@@ -146,7 +166,9 @@ class HikaTextStyles extends ThemeExtension<HikaTextStyles> {
     TextStyle? body,
     TextStyle? bodyStrong,
     TextStyle? bodySemibold,
+    TextStyle? bodySmall,
     TextStyle? label,
+    TextStyle? labelStrong,
     TextStyle? caption,
     TextStyle? micro,
     TextStyle? price,
@@ -160,7 +182,9 @@ class HikaTextStyles extends ThemeExtension<HikaTextStyles> {
     body: body ?? this.body,
     bodyStrong: bodyStrong ?? this.bodyStrong,
     bodySemibold: bodySemibold ?? this.bodySemibold,
+    bodySmall: bodySmall ?? this.bodySmall,
     label: label ?? this.label,
+    labelStrong: labelStrong ?? this.labelStrong,
     caption: caption ?? this.caption,
     micro: micro ?? this.micro,
     price: price ?? this.price,
@@ -180,7 +204,9 @@ class HikaTextStyles extends ThemeExtension<HikaTextStyles> {
       body: mix(body, other.body),
       bodyStrong: mix(bodyStrong, other.bodyStrong),
       bodySemibold: mix(bodySemibold, other.bodySemibold),
+      bodySmall: mix(bodySmall, other.bodySmall),
       label: mix(label, other.label),
+      labelStrong: mix(labelStrong, other.labelStrong),
       caption: mix(caption, other.caption),
       micro: mix(micro, other.micro),
       price: mix(price, other.price),
diff --git a/test/core/theme/hika_text_styles_test.dart b/test/core/theme/hika_text_styles_test.dart
index 1f6b184..c103fc1 100644
--- a/test/core/theme/hika_text_styles_test.dart
+++ b/test/core/theme/hika_text_styles_test.dart
@@ -13,7 +13,8 @@ void main() {
         final baloo = [s.display, s.h1, s.h2];
         final readex = [
           s.h3, s.title, s.body, s.bodyStrong, s.bodySemibold, //
-          s.label, s.caption, s.micro, s.price, s.priceLarge,
+          s.bodySmall, s.label, s.labelStrong, s.caption, s.micro, //
+          s.price, s.priceLarge,
         ];
 
         // Assert
@@ -60,6 +61,28 @@ void main() {
         expect(style.fontWeight, FontWeight.w600);
         expect(style.fontSize! * style.height!, closeTo(24, 0.001));
       });
+
+      // Not in M1-Type: alert messages, empty-state line (M1-Feedback, HO-C-Feedback).
+      test('should be 14 / 400 / 22 when bodySmall', () {
+        // Arrange
+        final style = s.bodySmall;
+
+        // Assert
+        expect(style.fontSize, 14);
+        expect(style.fontWeight, FontWeight.w400);
+        expect(style.fontSize! * style.height!, closeTo(22, 0.001));
+      });
+
+      // Not in M1-Type: alert titles and small links (HO-C-Feedback).
+      test('should be 14 / 600 / 20 when labelStrong', () {
+        // Arrange
+        final style = s.labelStrong;
+
+        // Assert
+        expect(style.fontSize, 14);
+        expect(style.fontWeight, FontWeight.w600);
+        expect(style.fontSize! * style.height!, closeTo(20, 0.001));
+      });
     });
 
     group('lerp', () {
@@ -82,6 +105,21 @@ void main() {
         expect(result.body.fontSize, 99);
         expect(result.h1.fontSize, s.h1.fontSize);
       });
+
+      test('should lerp the new styles when lerp t is 1', () {
+        // Arrange
+        final other = s.copyWith(
+          bodySmall: s.bodySmall.copyWith(fontSize: 98),
+          labelStrong: s.labelStrong.copyWith(fontSize: 97),
+        );
+
+        // Act
+        final result = s.lerp(other, 1);
+
+        // Assert
+        expect(result.bodySmall.fontSize, 98);
+        expect(result.labelStrong.fontSize, 97);
+      });
     });
 
     group('copyWith', () {
````
