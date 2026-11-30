# design_system-01-03 — Typography

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- The 12 text styles of `M1-Type` in one place, read through the theme like the colors.

## Assumptions
- Styles have **no color** (plan assumption 2): the widget picks the color (`textPrimary` default comes from `ThemeData` in 01-05).
- Instance named `standard` (not `light`): the type scale doesn't change with dark mode.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `ThemeExtension<HikaTextStyles>` | Static styles; Material `TextTheme` only | Same API as colors; `TextTheme` names (`headlineSmall`…) don't match the design names (`price`, `micro`) | `copyWith` / `lerp` boilerplate |
| No color in styles | Color baked in (`textPrimary`) | One style works on any background (`caption` in secondary gray, `price` in positive) without `copyWith` everywhere | Each widget must set its color (or inherit the default) |
| `height: 40 / 32` | `height: 1.25` | The design gives line height in px; writing the division keeps it readable and exact | — |
| Table-driven test | 12 separate tests | One behavior ("matches M1-Type"), 12 rows; `reason: name` shows which row failed | — |

## Thinking steps
1. `M1-Type` → 12 rows of family / size / weight / line height.
2. Flutter's `height` is a **multiplier** of `fontSize`, not px → `line / size`.
3. Test the contract (values from the design) since a wrong weight is a real bug; check line height as `size × height` to test the px the design promised.

## Files
- `lib/core/theme/hika_text_styles.dart` — extension + `standard` instance.
- `test/core/theme/hika_text_styles_test.dart` — family, values table, `copyWith`.

## Principles & patterns
- **Separate concerns: shape vs color** — style = size/weight/font; color = context — overkill if every text in the app had one color.
- **Table-driven tests** — same check over many rows — overkill for 1-2 cases.

## Tests
- `should use Baloo for display and headings when standard styles are read` — catches a heading set to the wrong family (brief rule: Baloo for headings only).
- `should match M1-Type size weight and line height when standard styles are read` — all 12 rows; fails if any value drifts from the design.
- `should replace only the given style when copyWith is called` — `copyWith` contract.
- Not tested: `lerp` — same pattern as `HikaColors` (already tested there) and uses Flutter's `TextStyle.lerp`.

## Quiz
1. `height: 24 / 15` — what does Flutter compute from it, and why not write `24`?
2. Why don't the styles carry a color? Give one design example where that helps.
3. Why `HikaTextStyles` and not just Material's `TextTheme`?
4. In the table test, what does `reason: name` give you when a test fails?
5. What does `closeTo(line, 0.001)` protect against?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Backfilled from commit(s): 31e7a8f 8ff09b0. -->

### 31e7a8f — feat(design-system): add HikaTextStyles theme extension

````diff
diff --git a/lib/core/theme/hika_text_styles.dart b/lib/core/theme/hika_text_styles.dart
new file mode 100644
index 0000000..82f39a4
--- /dev/null
+++ b/lib/core/theme/hika_text_styles.dart
@@ -0,0 +1,177 @@
+import 'package:flutter/material.dart';
+
+import 'hika_fonts.dart';
+
+/// The type scale (source: design `M1-Type`). Read with `context.textStyles`.
+/// Styles carry no color: the color comes from where the text is used.
+@immutable
+class HikaTextStyles extends ThemeExtension<HikaTextStyles> {
+  const HikaTextStyles({
+    required this.display,
+    required this.h1,
+    required this.h2,
+    required this.h3,
+    required this.title,
+    required this.body,
+    required this.bodyStrong,
+    required this.label,
+    required this.caption,
+    required this.micro,
+    required this.price,
+    required this.priceLarge,
+  });
+
+  static const standard = HikaTextStyles(
+    display: TextStyle(
+      fontFamily: HikaFonts.baloo,
+      fontSize: 32,
+      fontWeight: FontWeight.w700,
+      height: 40 / 32,
+    ),
+    h1: TextStyle(
+      fontFamily: HikaFonts.baloo,
+      fontSize: 24,
+      fontWeight: FontWeight.w700,
+      height: 32 / 24,
+    ),
+    h2: TextStyle(
+      fontFamily: HikaFonts.baloo,
+      fontSize: 20,
+      fontWeight: FontWeight.w700,
+      height: 28 / 20,
+    ),
+    h3: TextStyle(
+      fontFamily: HikaFonts.readex,
+      fontSize: 17,
+      fontWeight: FontWeight.w600,
+      height: 26 / 17,
+    ),
+    title: TextStyle(
+      fontFamily: HikaFonts.readex,
+      fontSize: 16,
+      fontWeight: FontWeight.w600,
+      height: 24 / 16,
+    ),
+    body: TextStyle(
+      fontFamily: HikaFonts.readex,
+      fontSize: 15,
+      fontWeight: FontWeight.w400,
+      height: 24 / 15,
+    ),
+    bodyStrong: TextStyle(
+      fontFamily: HikaFonts.readex,
+      fontSize: 15,
+      fontWeight: FontWeight.w500,
+      height: 24 / 15,
+    ),
+    label: TextStyle(
+      fontFamily: HikaFonts.readex,
+      fontSize: 14,
+      fontWeight: FontWeight.w500,
+      height: 20 / 14,
+    ),
+    caption: TextStyle(
+      fontFamily: HikaFonts.readex,
+      fontSize: 13,
+      fontWeight: FontWeight.w400,
+      height: 20 / 13,
+    ),
+    micro: TextStyle(
+      fontFamily: HikaFonts.readex,
+      fontSize: 12,
+      fontWeight: FontWeight.w500,
+      height: 16 / 12,
+    ),
+    price: TextStyle(
+      fontFamily: HikaFonts.readex,
+      fontSize: 16,
+      fontWeight: FontWeight.w700,
+      height: 24 / 16,
+    ),
+    priceLarge: TextStyle(
+      fontFamily: HikaFonts.readex,
+      fontSize: 20,
+      fontWeight: FontWeight.w700,
+      height: 28 / 20,
+    ),
+  );
+
+  /// Big numbers: amount, expected time.
+  final TextStyle display;
+
+  /// Screen titles. Baloo headings: two lines max.
+  final TextStyle h1;
+
+  /// Block titles.
+  final TextStyle h2;
+
+  /// Item name.
+  final TextStyle h3;
+
+  /// Row titles.
+  final TextStyle title;
+  final TextStyle body;
+  final TextStyle bodyStrong;
+
+  /// Input labels.
+  final TextStyle label;
+
+  /// Secondary details.
+  final TextStyle caption;
+
+  /// Badges only.
+  final TextStyle micro;
+  final TextStyle price;
+
+  /// Totals.
+  final TextStyle priceLarge;
+
+  @override
+  HikaTextStyles copyWith({
+    TextStyle? display,
+    TextStyle? h1,
+    TextStyle? h2,
+    TextStyle? h3,
+    TextStyle? title,
+    TextStyle? body,
+    TextStyle? bodyStrong,
+    TextStyle? label,
+    TextStyle? caption,
+    TextStyle? micro,
+    TextStyle? price,
+    TextStyle? priceLarge,
+  }) => HikaTextStyles(
+    display: display ?? this.display,
+    h1: h1 ?? this.h1,
+    h2: h2 ?? this.h2,
+    h3: h3 ?? this.h3,
+    title: title ?? this.title,
+    body: body ?? this.body,
+    bodyStrong: bodyStrong ?? this.bodyStrong,
+    label: label ?? this.label,
+    caption: caption ?? this.caption,
+    micro: micro ?? this.micro,
+    price: price ?? this.price,
+    priceLarge: priceLarge ?? this.priceLarge,
+  );
+
+  @override
+  HikaTextStyles lerp(HikaTextStyles? other, double t) {
+    if (other is! HikaTextStyles) return this;
+    TextStyle mix(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
+    return HikaTextStyles(
+      display: mix(display, other.display),
+      h1: mix(h1, other.h1),
+      h2: mix(h2, other.h2),
+      h3: mix(h3, other.h3),
+      title: mix(title, other.title),
+      body: mix(body, other.body),
+      bodyStrong: mix(bodyStrong, other.bodyStrong),
+      label: mix(label, other.label),
+      caption: mix(caption, other.caption),
+      micro: mix(micro, other.micro),
+      price: mix(price, other.price),
+      priceLarge: mix(priceLarge, other.priceLarge),
+    );
+  }
+}
diff --git a/test/core/theme/hika_text_styles_test.dart b/test/core/theme/hika_text_styles_test.dart
new file mode 100644
index 0000000..9d9bba0
--- /dev/null
+++ b/test/core/theme/hika_text_styles_test.dart
@@ -0,0 +1,68 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/theme/hika_fonts.dart';
+import 'package:hika_app/core/theme/hika_text_styles.dart';
+
+void main() {
+  group('HikaTextStyles', () {
+    const s = HikaTextStyles.standard;
+
+    group('standard', () {
+      test('should use Baloo for display and headings when standard styles are read', () {
+        // Arrange
+        final baloo = [s.display, s.h1, s.h2];
+        final readex = [
+          s.h3, s.title, s.body, s.bodyStrong, s.label, //
+          s.caption, s.micro, s.price, s.priceLarge,
+        ];
+
+        // Assert
+        expect(baloo.map((e) => e.fontFamily), everyElement(HikaFonts.baloo));
+        expect(readex.map((e) => e.fontFamily), everyElement(HikaFonts.readex));
+      });
+
+      test('should match M1-Type size weight and line height when standard styles are read', () {
+        // Arrange: (style, size, weight, line height) from M1-Type
+        final table = <(String, TextStyle, double, FontWeight, double)>[
+          ('display', s.display, 32, FontWeight.w700, 40),
+          ('h1', s.h1, 24, FontWeight.w700, 32),
+          ('h2', s.h2, 20, FontWeight.w700, 28),
+          ('h3', s.h3, 17, FontWeight.w600, 26),
+          ('title', s.title, 16, FontWeight.w600, 24),
+          ('body', s.body, 15, FontWeight.w400, 24),
+          ('bodyStrong', s.bodyStrong, 15, FontWeight.w500, 24),
+          ('label', s.label, 14, FontWeight.w500, 20),
+          ('caption', s.caption, 13, FontWeight.w400, 20),
+          ('micro', s.micro, 12, FontWeight.w500, 16),
+          ('price', s.price, 16, FontWeight.w700, 24),
+          ('priceLarge', s.priceLarge, 20, FontWeight.w700, 28),
+        ];
+
+        // Assert
+        for (final (name, style, size, weight, line) in table) {
+          expect(style.fontSize, size, reason: name);
+          expect(style.fontWeight, weight, reason: name);
+          expect(
+            style.fontSize! * style.height!,
+            closeTo(line, 0.001),
+            reason: name,
+          );
+        }
+      });
+    });
+
+    group('copyWith', () {
+      test('should replace only the given style when copyWith is called', () {
+        // Arrange
+        const custom = TextStyle(fontSize: 99);
+
+        // Act
+        final result = s.copyWith(body: custom);
+
+        // Assert
+        expect(result.body, custom);
+        expect(result.priceLarge, s.priceLarge);
+      });
+    });
+  });
+}
````

### 8ff09b0 — fix(design-system): address tokens review nits (only this task's files)

````diff
diff --git a/test/core/theme/hika_text_styles_test.dart b/test/core/theme/hika_text_styles_test.dart
index 9d9bba0..c4742c0 100644
--- a/test/core/theme/hika_text_styles_test.dart
+++ b/test/core/theme/hika_text_styles_test.dart
@@ -51,6 +51,28 @@ void main() {
       });
     });
 
+    group('lerp', () {
+      test('should return this when lerp other is not HikaTextStyles', () {
+        // Act
+        final result = s.lerp(null, 0.5);
+
+        // Assert
+        expect(result, same(s));
+      });
+
+      test('should return other styles when lerp t is 1', () {
+        // Arrange
+        final other = s.copyWith(body: s.body.copyWith(fontSize: 99));
+
+        // Act
+        final result = s.lerp(other, 1);
+
+        // Assert
+        expect(result.body.fontSize, 99);
+        expect(result.h1.fontSize, s.h1.fontSize);
+      });
+    });
+
     group('copyWith', () {
       test('should replace only the given style when copyWith is called', () {
         // Arrange
````
