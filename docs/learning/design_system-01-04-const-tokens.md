# design_system-01-04 — Spacing, radii, shadows, motion

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- The tokens that never change with a theme, as `const` values usable inside `const` widgets.

## Assumptions
- Shadow alpha: 12 % → `0x1F` (31/255), 16 % → `0x29` (41/255) — rounded to the nearest byte.
- Shadows are `const` with the textPrimary hex written in. If dark mode needs other shadows, they move to the theme then.
- Only the values in the plan. Component timings (snackbar 4 s, shimmer 1.2 s, pulse 1.6 s) come with their components.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `abstract final class` + `static const` | Top-level constants; `ThemeExtension` | Can't be instantiated or extended; grouped names (`HikaSpacing.lg`); works in `const` widgets | Not swappable per theme (not needed for these) |
| Named aliases (`screenMargin = lg`) | Use `lg` everywhere | The name says **why** 16; if the design changes the margin, one line changes | One more name |
| Shadows as `List<BoxShadow>` | Single `BoxShadow` | `BoxDecoration.boxShadow` takes a list → plug in directly | — |
| `Cubic(0.34, 1.56, 0.64, 1)` | `Curves.elasticOut`, `easeOutBack` | Same curve as the design's CSS (`cubic-bezier`) → same feel | — |

## Thinking steps
1. Split tokens: what could change in dark mode (colors, text) → theme; what can't → `const`.
2. Read values from `M1-Type` (spacing, radii, shadows, motion sections).
3. Convert CSS to Flutter: `0 4px 16px rgba(…, .12)` → `BoxShadow(offset, blurRadius, color alpha)`; `cubic-bezier` → `Cubic`.

## Files
- `lib/core/theme/hika_spacing.dart` — spacing scale + layout sizes.
- `lib/core/theme/hika_radii.dart` — 4 radii.
- `lib/core/theme/hika_shadows.dart` — 2 shadows.
- `lib/core/theme/hika_motion.dart` — durations, press scale, spring curve.

## Principles & patterns
- **`abstract final class` as a namespace** — Dart 3 way to group constants with no instances — overkill for one or two constants.
- **Design tokens as single source** — no magic numbers in widgets (project rule) — overkill in a one-screen prototype.

## Tests
- None: constants only, no logic. A test would just copy the values. Visual check in 01-06 (gallery).

## Quiz
1. Why are spacing and radii `const` but colors in a `ThemeExtension`?
2. What does `abstract final class` prevent, compared with a normal class?
3. Convert `box-shadow: 0 -4px 24px rgba(43,37,35,.16)` to Flutter — what's the alpha byte?
4. What does the `1.56` in the spring curve cause visually?
5. Why have `screenMargin` when it's equal to `lg`?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Backfilled from commit(s): 69818a4 8ff09b0. -->

### 69818a4 — feat(design-system): add spacing, radii, shadows and motion tokens

````diff
diff --git a/lib/core/theme/hika_motion.dart b/lib/core/theme/hika_motion.dart
new file mode 100644
index 0000000..d40884c
--- /dev/null
+++ b/lib/core/theme/hika_motion.dart
@@ -0,0 +1,26 @@
+import 'package:flutter/animation.dart';
+
+/// Durations and curves (source: design `M1-Type`).
+/// With reduced motion on, components fade only.
+abstract final class HikaMotion {
+  /// Press.
+  static const fast = Duration(milliseconds: 120);
+
+  /// Chip, toggle, price change, cart counter.
+  static const base = Duration(milliseconds: 200);
+
+  /// Sheets and snackbar in.
+  static const slowIn = Duration(milliseconds: 300);
+
+  /// Sheets and snackbar out.
+  static const slowOut = Duration(milliseconds: 200);
+
+  /// Stamp, item flying to the cart.
+  static const moment = Duration(milliseconds: 450);
+
+  /// Scale of a pressed element.
+  static const pressedScale = 0.97;
+
+  /// Light spring with a small overshoot, used with [moment].
+  static const spring = Cubic(0.34, 1.56, 0.64, 1);
+}
diff --git a/lib/core/theme/hika_radii.dart b/lib/core/theme/hika_radii.dart
new file mode 100644
index 0000000..48a050b
--- /dev/null
+++ b/lib/core/theme/hika_radii.dart
@@ -0,0 +1,14 @@
+/// Corner radii: each size belongs to a kind of element (source: design `M1-Type`).
+abstract final class HikaRadii {
+  /// Badges.
+  static const sm = 8.0;
+
+  /// Inputs, chips, cards, snackbar.
+  static const md = 12.0;
+
+  /// Banners, loyalty card, bottom sheets, dialogs.
+  static const lg = 20.0;
+
+  /// Buttons, category images, stamp, tab indicator, search.
+  static const full = 999.0;
+}
diff --git a/lib/core/theme/hika_shadows.dart b/lib/core/theme/hika_shadows.dart
new file mode 100644
index 0000000..73bdcfc
--- /dev/null
+++ b/lib/core/theme/hika_shadows.dart
@@ -0,0 +1,15 @@
+import 'package:flutter/painting.dart';
+
+/// The only two shadows; everything else is flat with a border
+/// (source: design `M1-Type`). Shadow color is textPrimary, not black.
+abstract final class HikaShadows {
+  /// Snackbar, sticky search. textPrimary at 12 %.
+  static const elevation1 = [
+    BoxShadow(color: Color(0x1F2B2523), offset: Offset(0, 4), blurRadius: 16),
+  ];
+
+  /// Bottom sheets, dialogs. textPrimary at 16 %.
+  static const elevation2 = [
+    BoxShadow(color: Color(0x292B2523), offset: Offset(0, -4), blurRadius: 24),
+  ];
+}
diff --git a/lib/core/theme/hika_spacing.dart b/lib/core/theme/hika_spacing.dart
new file mode 100644
index 0000000..fa16ee4
--- /dev/null
+++ b/lib/core/theme/hika_spacing.dart
@@ -0,0 +1,22 @@
+/// Spacing scale, multiples of 4 (source: design `M1-Type`).
+abstract final class HikaSpacing {
+  static const xs = 4.0;
+  static const sm = 8.0;
+  static const md = 12.0;
+  static const lg = 16.0;
+  static const xl = 24.0;
+  static const xxl = 32.0;
+  static const xxxl = 48.0;
+
+  /// Side margin of every screen.
+  static const screenMargin = lg;
+
+  /// Every button, link and chip, even when it looks smaller.
+  static const minTouchTarget = 48.0;
+
+  /// Bottom nav height, without the safe area.
+  static const bottomNavHeight = 64.0;
+
+  /// Fixed bottom button bar height, without the safe area.
+  static const fixedBottomBarHeight = 72.0;
+}
````

### 8ff09b0 — fix(design-system): address tokens review nits (only this task's files)

````diff
diff --git a/test/core/theme/hika_shadows_test.dart b/test/core/theme/hika_shadows_test.dart
new file mode 100644
index 0000000..dad0b20
--- /dev/null
+++ b/test/core/theme/hika_shadows_test.dart
@@ -0,0 +1,24 @@
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_shadows.dart';
+
+void main() {
+  group('HikaShadows', () {
+    // Shadows are const, so their color is a copy of textPrimary: keep them tied.
+    final textPrimary = HikaColors.light.textPrimary;
+
+    test('should use textPrimary at 12% when elevation1 is read', () {
+      final color = HikaShadows.elevation1.single.color;
+
+      expect(color.withValues(alpha: 1), textPrimary);
+      expect(color.a, closeTo(0.12, 0.005));
+    });
+
+    test('should use textPrimary at 16% when elevation2 is read', () {
+      final color = HikaShadows.elevation2.single.color;
+
+      expect(color.withValues(alpha: 1), textPrimary);
+      expect(color.a, closeTo(0.16, 0.005));
+    });
+  });
+}
````
