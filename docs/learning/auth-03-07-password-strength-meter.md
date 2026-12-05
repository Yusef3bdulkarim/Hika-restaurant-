# auth-03-07 — PasswordStrengthMeter widget

## Problem
- The signup page (08) needs the 3-segment meter under the password field (design `M2-04-Signup`), driven by `SignupState.strength`

## Assumptions
- One extra ARB key `passwordStrength` = «قوة كلمة المرور {level}» (plan listed weak / medium / strong only). Reason: a screen reader hearing only «ضعيف» after the field does not know what is weak
- Medium is not designed → same look as strong (`textPrimary` fill + label), only 2 segments (decision 2)
- Design `green` is `#2B2523` = `textPrimary` token, not `positive` — filled segments use `textPrimary`
- Widget lives in `features/auth/presentation/widgets/` (one user only, not `core/`)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Takes `PasswordStrength` (domain enum) | take the password `String` and compute | the rule lives once in domain; the Bloc already computes it; the widget only paints | the page must pass the Bloc value |
| `StatelessWidget` + `switch` per property | a map of styles / an extension on the enum | 3 small exhaustive switches; adding a level breaks the build | some repetition of the enum cases |
| `Row` + `Expanded` + `DecoratedBox` | `CustomPainter` | plain widgets, easy to test by color, RTL comes free | 3 extra widgets |
| Label slot always there (`minWidth 48`, empty text on none) | hide the label | design keeps the slot → segments do not jump when typing starts | an empty `Text` on none |
| `Semantics(excludeSemantics)` with one label; `ExcludeSemantics` on none | let the `Text` speak | one clear phrase; nothing to read when empty | one more ARB key |

## Thinking steps
1. Read the design markup: 3 × 4 px segments, gap 4, label 13/500 min 48, gap 8, colors red / ink / track
2. Map design hex to tokens: `#C4161C` → `errorFg`, `#2B2523` → `textPrimary`, `#E8E0D6` → `border`; 13/500 → `captionStrong`
3. Per level: filled count (0-3), fill color, label → three switches
4. Accessibility: one label, none = silent
5. Tests read colors from the real `HikaColors.light`, so a wrong token fails

## Files
- `lib/features/auth/presentation/widgets/password_strength_meter.dart` — the meter
- `lib/core/l10n/app_ar.arb` — 3 level labels + semantics label (generated files regenerated)
- `test/features/auth/presentation/widgets/password_strength_meter_test.dart` — 6 widget tests

## Principles & patterns
- **Dumb widget** — no logic, only `strength` → pixels — overkill to split further for one small widget
- **Design tokens** — no hex in the widget — overkill never in this project
- **Exhaustive `switch`** — compile error if a level is added — not needed for a bool
- **Accessibility by merging** — `excludeSemantics` gives one node — overkill when the visible text is already clear alone

## Tests
- `none` → 3 track segments, no label — the empty field case
- `weak` / `medium` / `strong` → exact segment color list + label color — proves count and token per level
- `should expose one semantics label when strength is set` — the full phrase is read, the bare word is not
- `should expose no semantics when strength is none` — empty meter is silent
- Not tested: RTL order (Flutter `Row` handles it) · sizes 4 / 48 (visual, checked on device in 11)

## Quiz
1. Why does the widget take `PasswordStrength` instead of the password text?
2. Why keep the 48 px label slot when there is no label?
3. What does `excludeSemantics: true` change for a screen reader here?
4. Why do the tests compare against `HikaColors.light` instead of hex values?
5. What happens at compile time if a 5th `PasswordStrength` value is added?

## Diff
````diff
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index f93893f..e64f90d 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -323,5 +323,27 @@
   "splashErrorTitle": "حدثت مشكلة أثناء التشغيل",
   "@splashErrorTitle": {
     "description": "Title on the splash when the first launch fails for a reason other than no internet."
+  },
+  "passwordStrengthWeak": "ضعيف",
+  "@passwordStrengthWeak": {
+    "description": "Strength meter label under the signup password: shorter than 8 characters."
+  },
+  "passwordStrengthMedium": "متوسط",
+  "@passwordStrengthMedium": {
+    "description": "Strength meter label under the signup password: 8 or more characters, no digit."
+  },
+  "passwordStrengthStrong": "قوي",
+  "@passwordStrengthStrong": {
+    "description": "Strength meter label under the signup password: 8 or more characters with a digit."
+  },
+  "passwordStrength": "قوة كلمة المرور {level}",
+  "@passwordStrength": {
+    "description": "Screen-reader label of the strength meter. level is one of the three meter labels.",
+    "placeholders": {
+      "level": {
+        "type": "String",
+        "example": "ضعيف"
+      }
+    }
   }
 }
diff --git a/lib/features/auth/presentation/widgets/password_strength_meter.dart b/lib/features/auth/presentation/widgets/password_strength_meter.dart
new file mode 100644
index 0000000..cad03ee
--- /dev/null
+++ b/lib/features/auth/presentation/widgets/password_strength_meter.dart
@@ -0,0 +1,88 @@
+import 'package:flutter/material.dart';
+
+import '../../../../core/l10n/generated/app_localizations.dart';
+import '../../../../core/theme/hika_colors.dart';
+import '../../../../core/theme/hika_radii.dart';
+import '../../../../core/theme/hika_spacing.dart';
+import '../../../../core/theme/theme_context.dart';
+import '../../domain/signup/signup_rules.dart';
+
+/// Three 4 high segments and a label under the password field
+/// (design `M2-04-Signup`). [PasswordStrength.none] shows empty segments and
+/// no label. Screen readers hear one label, e.g. «قوة كلمة المرور ضعيف».
+class PasswordStrengthMeter extends StatelessWidget {
+  const PasswordStrengthMeter({required this.strength, super.key});
+
+  final PasswordStrength strength;
+
+  static const segmentCount = 3;
+  static const segmentHeight = 4.0;
+  static const labelMinWidth = 48.0;
+
+  @override
+  Widget build(BuildContext context) {
+    final colors = context.colors;
+    final l10n = AppLocalizations.of(context);
+    final level = _level(l10n);
+    final filled = _filledCount;
+    final fill = _fillColor(colors);
+    final meter = Row(
+      children: [
+        Expanded(
+          child: Row(
+            spacing: HikaSpacing.xs,
+            children: [
+              for (var i = 0; i < segmentCount; i++)
+                Expanded(
+                  child: SizedBox(
+                    height: segmentHeight,
+                    child: DecoratedBox(
+                      decoration: BoxDecoration(
+                        color: i < filled ? fill : colors.border,
+                        borderRadius: BorderRadius.circular(HikaRadii.full),
+                      ),
+                    ),
+                  ),
+                ),
+            ],
+          ),
+        ),
+        const SizedBox(width: HikaSpacing.sm),
+        ConstrainedBox(
+          constraints: const BoxConstraints(minWidth: labelMinWidth),
+          child: Text(
+            level ?? '',
+            style: context.textStyles.captionStrong.copyWith(color: fill),
+          ),
+        ),
+      ],
+    );
+    if (level == null) return ExcludeSemantics(child: meter);
+    return Semantics(
+      label: l10n.passwordStrength(level),
+      excludeSemantics: true,
+      child: meter,
+    );
+  }
+
+  String? _level(AppLocalizations l10n) => switch (strength) {
+    PasswordStrength.none => null,
+    PasswordStrength.weak => l10n.passwordStrengthWeak,
+    PasswordStrength.medium => l10n.passwordStrengthMedium,
+    PasswordStrength.strong => l10n.passwordStrengthStrong,
+  };
+
+  int get _filledCount => switch (strength) {
+    PasswordStrength.none => 0,
+    PasswordStrength.weak => 1,
+    PasswordStrength.medium => 2,
+    PasswordStrength.strong => 3,
+  };
+
+  Color _fillColor(HikaColors colors) => switch (strength) {
+    PasswordStrength.weak => colors.errorFg,
+    PasswordStrength.none ||
+    PasswordStrength.medium ||
+    PasswordStrength.strong => colors.textPrimary,
+  };
+}
diff --git a/test/features/auth/presentation/widgets/password_strength_meter_test.dart b/test/features/auth/presentation/widgets/password_strength_meter_test.dart
new file mode 100644
index 0000000..fe9b1a4
--- /dev/null
+++ b/test/features/auth/presentation/widgets/password_strength_meter_test.dart
@@ -0,0 +1,124 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/features/auth/domain/signup/signup_rules.dart';
+import 'package:hika_app/features/auth/presentation/widgets/password_strength_meter.dart';
+
+void main() {
+  const colors = HikaColors.light;
+
+  Future<void> pump(WidgetTester tester, PasswordStrength strength) =>
+      tester.pumpWidget(
+        MaterialApp(
+          theme: HikaTheme.light(),
+          locale: const Locale('ar'),
+          localizationsDelegates: AppLocalizations.localizationsDelegates,
+          supportedLocales: AppLocalizations.supportedLocales,
+          home: Scaffold(body: PasswordStrengthMeter(strength: strength)),
+        ),
+      );
+
+  List<Color?> segmentColors(WidgetTester tester) => tester
+      .widgetList<DecoratedBox>(
+        find.descendant(
+          of: find.byType(PasswordStrengthMeter),
+          matching: find.byType(DecoratedBox),
+        ),
+      )
+      .map((box) => (box.decoration as BoxDecoration).color)
+      .toList();
+
+  Color? labelColor(WidgetTester tester, String label) =>
+      tester.widget<Text>(find.text(label)).style?.color;
+
+  group('PasswordStrengthMeter', () {
+    testWidgets('should show empty segments and no label when strength is '
+        'none', (tester) async {
+      // Act
+      await pump(tester, PasswordStrength.none);
+
+      // Assert
+      expect(segmentColors(tester), [
+        colors.border,
+        colors.border,
+        colors.border,
+      ]);
+      expect(find.text('ضعيف'), findsNothing);
+      expect(find.text('متوسط'), findsNothing);
+      expect(find.text('قوي'), findsNothing);
+    });
+
+    testWidgets('should fill one error segment with the weak label when '
+        'strength is weak', (tester) async {
+      // Act
+      await pump(tester, PasswordStrength.weak);
+
+      // Assert
+      expect(segmentColors(tester), [
+        colors.errorFg,
+        colors.border,
+        colors.border,
+      ]);
+      expect(labelColor(tester, 'ضعيف'), colors.errorFg);
+    });
+
+    testWidgets('should fill two segments with the medium label when '
+        'strength is medium', (tester) async {
+      // Act
+      await pump(tester, PasswordStrength.medium);
+
+      // Assert
+      expect(segmentColors(tester), [
+        colors.textPrimary,
+        colors.textPrimary,
+        colors.border,
+      ]);
+      expect(labelColor(tester, 'متوسط'), colors.textPrimary);
+    });
+
+    testWidgets('should fill all segments with the strong label when '
+        'strength is strong', (tester) async {
+      // Act
+      await pump(tester, PasswordStrength.strong);
+
+      // Assert
+      expect(segmentColors(tester), [
+        colors.textPrimary,
+        colors.textPrimary,
+        colors.textPrimary,
+      ]);
+      expect(labelColor(tester, 'قوي'), colors.textPrimary);
+    });
+
+    testWidgets('should expose one semantics label when strength is set', (
+      tester,
+    ) async {
+      // Arrange
+      final handle = tester.ensureSemantics();
+
+      // Act
+      await pump(tester, PasswordStrength.weak);
+
+      // Assert
+      expect(find.bySemanticsLabel('قوة كلمة المرور ضعيف'), findsOneWidget);
+      expect(find.bySemanticsLabel('ضعيف'), findsNothing);
+      handle.dispose();
+    });
+
+    testWidgets('should expose no semantics when strength is none', (
+      tester,
+    ) async {
+      // Arrange
+      final handle = tester.ensureSemantics();
+
+      // Act
+      await pump(tester, PasswordStrength.none);
+
+      // Assert
+      expect(find.bySemanticsLabel(RegExp('قوة كلمة المرور')), findsNothing);
+      handle.dispose();
+    });
+  });
+}
````
