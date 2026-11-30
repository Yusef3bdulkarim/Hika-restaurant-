# design_system-07-01 — Text tokens `captionStrong` + `captionSemibold`

## Problem
- Nav labels, category names (13/500), the active nav label and the image retry link (13/600) have no style: `caption` is 13/400 only.

## Assumptions
- Line height 20, same as `caption` (the design sets 20 on nav labels and category names).

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| 2 tokens (decision 2, user) | `caption.copyWith(fontWeight: …)` in each widget | one name per style, the 13 px weights are reused in 4 places | 2 more fields in every `copyWith` / `lerp` |
| Names `captionStrong` / `captionSemibold` | `captionMedium` / `captionBold` | same pattern as `body` → `bodyStrong` (500) → `bodySemibold` (600) | `Strong` = 500 is not obvious without the pattern |
| Stamp numbers (32/700, 24/700) not tokens | 2 more tokens | used only inside the stamp → private styles in 07-09 | if a 2nd place needs them, move them here |

## Thinking steps
1. List every 13 px text in `M1-Navigation` and `M1-Images` → 3 weights (400 exists, 500 and 600 missing).
2. Follow the 06-01 shape: field + doc, `standard`, `copyWith`, `lerp`, gallery row.
3. Test the values and the `lerp` wiring, then break each on purpose (mutation) to see the tests fail.

## Files
- `lib/core/theme/hika_text_styles.dart` — the 2 styles in the type scale
- `lib/core/dev/design_gallery/token_sections.dart` — 2 rows in gallery `Type`
- `test/core/theme/hika_text_styles_test.dart` — values, font family, `lerp`

## Principles & patterns
- **Design tokens** — one named style per look, read with `context.textStyles` — overkill for a style used once (stamp)
- **ThemeExtension `copyWith` / `lerp`** — every new field must be wired in both, or theme changes drop it silently — the `lerp` test guards this

## Tests
- `should be 13 / 500 / 20 when captionStrong` — the value matches the design (failed when the weight was set to 400)
- `should be 13 / 600 / 20 when captionSemibold` — same for 600
- `should lerp the new styles when lerp t is 1` — extended: failed when `captionSemibold` skipped `mix`
- `should use Baloo for display and headings…` — extended: both are Readex
- Not tested: `copyWith` per field (one shared test covers the pattern; `lerp` test passes values through `copyWith` too)

## Quiz
1. Why does a missing field in `lerp` not break the app at once, and when would you see it?
2. Why `captionStrong` and not `captionMedium`?
3. When would the stamp's 32/700 deserve its own token?
4. Why check `fontSize * height` and not `height` alone?

## Diff
````diff
diff --git a/lib/core/dev/design_gallery/token_sections.dart b/lib/core/dev/design_gallery/token_sections.dart
index f628761..c44bd95 100644
--- a/lib/core/dev/design_gallery/token_sections.dart
+++ b/lib/core/dev/design_gallery/token_sections.dart
@@ -154,6 +154,8 @@ class TypeSection extends StatelessWidget {
     ('label', s.label, 'وصف المكان وأقرب علامة مميزة'),
     ('labelStrong', s.labelStrong, 'إعادة المحاولة'),
     ('caption', s.caption, 'تبقى 5,000$_nbspج.م للوصول إلى المستوى الفضي'),
+    ('captionStrong', s.captionStrong, 'فطير حلو'),
+    ('captionSemibold', s.captionSemibold, 'إعادة التحميل'),
     ('micro', s.micro, 'الأكثر طلبا'),
     ('price', s.price, '220$_nbspج.م'),
     ('priceLarge', s.priceLarge, '265$_nbspج.م'),
diff --git a/lib/core/theme/hika_text_styles.dart b/lib/core/theme/hika_text_styles.dart
index 4c66bda..2e0c39e 100644
--- a/lib/core/theme/hika_text_styles.dart
+++ b/lib/core/theme/hika_text_styles.dart
@@ -19,6 +19,8 @@ class HikaTextStyles extends ThemeExtension<HikaTextStyles> {
     required this.label,
     required this.labelStrong,
     required this.caption,
+    required this.captionStrong,
+    required this.captionSemibold,
     required this.micro,
     required this.price,
     required this.priceLarge,
@@ -97,6 +99,18 @@ class HikaTextStyles extends ThemeExtension<HikaTextStyles> {
       fontWeight: FontWeight.w400,
       height: 20 / 13,
     ),
+    captionStrong: TextStyle(
+      fontFamily: HikaFonts.readex,
+      fontSize: 13,
+      fontWeight: FontWeight.w500,
+      height: 20 / 13,
+    ),
+    captionSemibold: TextStyle(
+      fontFamily: HikaFonts.readex,
+      fontSize: 13,
+      fontWeight: FontWeight.w600,
+      height: 20 / 13,
+    ),
     micro: TextStyle(
       fontFamily: HikaFonts.readex,
       fontSize: 12,
@@ -149,6 +163,12 @@ class HikaTextStyles extends ThemeExtension<HikaTextStyles> {
   /// Secondary details.
   final TextStyle caption;
 
+  /// Bottom nav labels, category names.
+  final TextStyle captionStrong;
+
+  /// Active bottom nav label, image retry link.
+  final TextStyle captionSemibold;
+
   /// Badges only.
   final TextStyle micro;
   final TextStyle price;
@@ -170,6 +190,8 @@ class HikaTextStyles extends ThemeExtension<HikaTextStyles> {
     TextStyle? label,
     TextStyle? labelStrong,
     TextStyle? caption,
+    TextStyle? captionStrong,
+    TextStyle? captionSemibold,
     TextStyle? micro,
     TextStyle? price,
     TextStyle? priceLarge,
@@ -186,6 +208,8 @@ class HikaTextStyles extends ThemeExtension<HikaTextStyles> {
     label: label ?? this.label,
     labelStrong: labelStrong ?? this.labelStrong,
     caption: caption ?? this.caption,
+    captionStrong: captionStrong ?? this.captionStrong,
+    captionSemibold: captionSemibold ?? this.captionSemibold,
     micro: micro ?? this.micro,
     price: price ?? this.price,
     priceLarge: priceLarge ?? this.priceLarge,
@@ -208,6 +232,8 @@ class HikaTextStyles extends ThemeExtension<HikaTextStyles> {
       label: mix(label, other.label),
       labelStrong: mix(labelStrong, other.labelStrong),
       caption: mix(caption, other.caption),
+      captionStrong: mix(captionStrong, other.captionStrong),
+      captionSemibold: mix(captionSemibold, other.captionSemibold),
       micro: mix(micro, other.micro),
       price: mix(price, other.price),
       priceLarge: mix(priceLarge, other.priceLarge),
diff --git a/test/core/theme/hika_text_styles_test.dart b/test/core/theme/hika_text_styles_test.dart
index c103fc1..44d2738 100644
--- a/test/core/theme/hika_text_styles_test.dart
+++ b/test/core/theme/hika_text_styles_test.dart
@@ -13,7 +13,8 @@ void main() {
         final baloo = [s.display, s.h1, s.h2];
         final readex = [
           s.h3, s.title, s.body, s.bodyStrong, s.bodySemibold, //
-          s.bodySmall, s.label, s.labelStrong, s.caption, s.micro, //
+          s.bodySmall, s.label, s.labelStrong, s.caption, s.captionStrong, //
+          s.captionSemibold, s.micro, //
           s.price, s.priceLarge,
         ];
 
@@ -83,6 +84,28 @@ void main() {
         expect(style.fontWeight, FontWeight.w600);
         expect(style.fontSize! * style.height!, closeTo(20, 0.001));
       });
+
+      // Not in M1-Type: bottom nav labels, category names (M1-Navigation).
+      test('should be 13 / 500 / 20 when captionStrong', () {
+        // Arrange
+        final style = s.captionStrong;
+
+        // Assert
+        expect(style.fontSize, 13);
+        expect(style.fontWeight, FontWeight.w500);
+        expect(style.fontSize! * style.height!, closeTo(20, 0.001));
+      });
+
+      // Not in M1-Type: active nav label, image retry link (M1-Navigation, M1-Images).
+      test('should be 13 / 600 / 20 when captionSemibold', () {
+        // Arrange
+        final style = s.captionSemibold;
+
+        // Assert
+        expect(style.fontSize, 13);
+        expect(style.fontWeight, FontWeight.w600);
+        expect(style.fontSize! * style.height!, closeTo(20, 0.001));
+      });
     });
 
     group('lerp', () {
@@ -111,6 +134,8 @@ void main() {
         final other = s.copyWith(
           bodySmall: s.bodySmall.copyWith(fontSize: 98),
           labelStrong: s.labelStrong.copyWith(fontSize: 97),
+          captionStrong: s.captionStrong.copyWith(fontSize: 96),
+          captionSemibold: s.captionSemibold.copyWith(fontSize: 95),
         );
 
         // Act
@@ -119,6 +144,8 @@ void main() {
         // Assert
         expect(result.bodySmall.fontSize, 98);
         expect(result.labelStrong.fontSize, 97);
+        expect(result.captionStrong.fontSize, 96);
+        expect(result.captionSemibold.fontSize, 95);
       });
     });
 
````
