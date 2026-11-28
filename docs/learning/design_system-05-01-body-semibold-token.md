# design_system-05-01 — `bodySemibold` text token

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- 15/600 is needed by the button label and by 5 selection widgets (chip, radio title, segmented, tabs). The button built it locally with `bodyStrong.copyWith(fontWeight: w600)`.

## Assumptions
- 15/600 keeps the `body` line height (24). The design pages use 24 for every 15 px text.
- Gallery sample «أضف للسلة»: a button label, the main use of the style.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| New token `bodySemibold` | Keep `copyWith(w600)` in every widget | 2nd use → token (rule from 04 assumption 2). One place to change the weight | One more field to keep in `copyWith` / `lerp` |
| Not added to Material `TextTheme` | Map it to a `TextTheme` slot | Our widgets read `context.textStyles`; plan says don't touch `HikaTheme` slots | Material widgets can't pick it up by themselves (Tabs in 11 pass it explicitly) |
| Separate test, not a row in the M1-Type table | Add a row to the table | The table proves "matches M1-Type"; this style is not in that page | Two places that check sizes |

## Thinking steps
1. Count the uses: button now + 5 planned widgets → a token, not a local `copyWith`.
2. Add the field in all 4 places of a `ThemeExtension`: constructor, `standard`, `copyWith`, `lerp`.
3. Swap the button to the token: same 15/600, so no visual change.
4. Show it in the gallery `Type` section so the manual check sees it.
5. Test the value, then break it on purpose (w600 → w500): the test failed, file restored from a backup.

## Files
- `lib/core/theme/hika_text_styles.dart` — new `bodySemibold` field (15/600/24, Readex)
- `lib/core/widgets/hika_button.dart` — label uses the token instead of a local `copyWith`
- `lib/core/dev/design_gallery/token_sections.dart` — `Type` sample row
- `test/core/theme/hika_text_styles_test.dart` — family list + value test

## Principles & patterns
- **Rule of two (DRY)** — a style used twice becomes a token — overkill for a one-off style on one screen.
- **ThemeExtension** — custom tokens next to `ThemeData`, with `lerp` for theme animation — overkill for one constant that never changes with the theme (that's why spacing is plain `const`).

## Tests
- `should be 15 / 600 when bodySemibold` — locks size, weight and 24 line height. Mutation w600 → w500 fails it.
- `should use Baloo for display and headings …` — now also checks `bodySemibold` is Readex.
- Not tested: the button label weight. No button test checks font weight before or after this task; the refactor keeps the same value (15/600). The next widgets (chip, tabs) will test their label style.
- Not tested: `copyWith` / `lerp` for the new field — same one-line pattern as the 12 others; the existing tests cover the pattern on `body`.

## Quiz
1. Why does adding a field to a `ThemeExtension` need 4 edits, and what breaks if you forget the `lerp` line?
2. When is a local `copyWith(fontWeight: …)` better than a new token?
3. Why is the new style not added as a row in the M1-Type table test?
4. The button test suite still passes after the swap. Does that prove the label looks the same? What test would?
5. Why are text styles a `ThemeExtension` while `HikaSpacing` is a plain `const` class?

## Diff

````diff
diff --git a/lib/core/dev/design_gallery/token_sections.dart b/lib/core/dev/design_gallery/token_sections.dart
index f8d4526..c47178d 100644
--- a/lib/core/dev/design_gallery/token_sections.dart
+++ b/lib/core/dev/design_gallery/token_sections.dart
@@ -149,6 +149,7 @@ class TypeSection extends StatelessWidget {
     ('title', s.title, 'مساء الخير، أحمد'),
     ('body', s.body, 'عجينة رفيعة، صلصة طماطم، موتزاريلا'),
     ('bodyStrong', s.bodyStrong, 'جارٍ تحضير طلبك'),
+    ('bodySemibold', s.bodySemibold, 'أضف للسلة'),
     ('label', s.label, 'وصف المكان وأقرب علامة مميزة'),
     ('caption', s.caption, 'تبقّى 5,000$_nbspج.م للوصول إلى المستوى الفضي'),
     ('micro', s.micro, 'الأكثر طلباً'),
diff --git a/lib/core/theme/hika_text_styles.dart b/lib/core/theme/hika_text_styles.dart
index 82f39a4..c5813ed 100644
--- a/lib/core/theme/hika_text_styles.dart
+++ b/lib/core/theme/hika_text_styles.dart
@@ -14,6 +14,7 @@ class HikaTextStyles extends ThemeExtension<HikaTextStyles> {
     required this.title,
     required this.body,
     required this.bodyStrong,
+    required this.bodySemibold,
     required this.label,
     required this.caption,
     required this.micro,
@@ -64,6 +65,12 @@ class HikaTextStyles extends ThemeExtension<HikaTextStyles> {
       fontWeight: FontWeight.w500,
       height: 24 / 15,
     ),
+    bodySemibold: TextStyle(
+      fontFamily: HikaFonts.readex,
+      fontSize: 15,
+      fontWeight: FontWeight.w600,
+      height: 24 / 15,
+    ),
     label: TextStyle(
       fontFamily: HikaFonts.readex,
       fontSize: 14,
@@ -113,6 +120,9 @@ class HikaTextStyles extends ThemeExtension<HikaTextStyles> {
   final TextStyle body;
   final TextStyle bodyStrong;
 
+  /// Button labels and selected controls: chips, radio titles, segmented, tabs.
+  final TextStyle bodySemibold;
+
   /// Input labels.
   final TextStyle label;
 
@@ -135,6 +145,7 @@ class HikaTextStyles extends ThemeExtension<HikaTextStyles> {
     TextStyle? title,
     TextStyle? body,
     TextStyle? bodyStrong,
+    TextStyle? bodySemibold,
     TextStyle? label,
     TextStyle? caption,
     TextStyle? micro,
@@ -148,6 +159,7 @@ class HikaTextStyles extends ThemeExtension<HikaTextStyles> {
     title: title ?? this.title,
     body: body ?? this.body,
     bodyStrong: bodyStrong ?? this.bodyStrong,
+    bodySemibold: bodySemibold ?? this.bodySemibold,
     label: label ?? this.label,
     caption: caption ?? this.caption,
     micro: micro ?? this.micro,
@@ -167,6 +179,7 @@ class HikaTextStyles extends ThemeExtension<HikaTextStyles> {
       title: mix(title, other.title),
       body: mix(body, other.body),
       bodyStrong: mix(bodyStrong, other.bodyStrong),
+      bodySemibold: mix(bodySemibold, other.bodySemibold),
       label: mix(label, other.label),
       caption: mix(caption, other.caption),
       micro: mix(micro, other.micro),
diff --git a/lib/core/widgets/hika_button.dart b/lib/core/widgets/hika_button.dart
index 7640571..e440106 100644
--- a/lib/core/widgets/hika_button.dart
+++ b/lib/core/widgets/hika_button.dart
@@ -191,8 +191,7 @@ class _ButtonBody extends StatelessWidget {
               // A new key per text, so a price change fades instead of snapping.
               key: ValueKey(text),
               textAlign: TextAlign.center,
-              style: context.textStyles.bodyStrong.copyWith(
-                fontWeight: FontWeight.w600,
+              style: context.textStyles.bodySemibold.copyWith(
                 color: style.foreground,
               ),
             ),
diff --git a/test/core/theme/hika_text_styles_test.dart b/test/core/theme/hika_text_styles_test.dart
index c4742c0..1f6b184 100644
--- a/test/core/theme/hika_text_styles_test.dart
+++ b/test/core/theme/hika_text_styles_test.dart
@@ -12,8 +12,8 @@ void main() {
         // Arrange
         final baloo = [s.display, s.h1, s.h2];
         final readex = [
-          s.h3, s.title, s.body, s.bodyStrong, s.label, //
-          s.caption, s.micro, s.price, s.priceLarge,
+          s.h3, s.title, s.body, s.bodyStrong, s.bodySemibold, //
+          s.label, s.caption, s.micro, s.price, s.priceLarge,
         ];
 
         // Assert
@@ -49,6 +49,17 @@ void main() {
           );
         }
       });
+
+      // Not in M1-Type: the 15 / 600 used by buttons, selected chips and tabs.
+      test('should be 15 / 600 when bodySemibold', () {
+        // Arrange
+        final style = s.bodySemibold;
+
+        // Assert
+        expect(style.fontSize, 15);
+        expect(style.fontWeight, FontWeight.w600);
+        expect(style.fontSize! * style.height!, closeTo(24, 0.001));
+      });
     });
 
     group('lerp', () {
````
