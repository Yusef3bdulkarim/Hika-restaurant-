# design_system-04-04 — HikaIconButton

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Back, close and "add to cart" are icon-only buttons. They look like a 40 circle but must be easy to hit (48 touch area), and must say what they do to a screen reader.

## Assumptions
- Two looks from the design: `neutral` (white + border) and `tint` (primary tint → filled primary when pressed).
- Disabled looks the same for both: `surfaceMuted` background, `textDisabled` icon, no border.
- Loading keeps the normal colors and shows an 18 spinner (track 0.2).
- No `disabledReason`: the design puts the reason inside the label («إضافة إلى السلة، الصنف نفد»), so the caller passes it in `semanticLabel`.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Spinner moved to `core/widgets/hika_spinner.dart` | copy it into the icon button | Project rule: code used in 2+ places goes in `core/`. The feedback widgets (06) will need it too | `hika_button.dart` changed although the plan said "don't touch" (logged as a plan change) |
| 48 `SizedBox` + centered 40 circle, all inside `HikaPressable` | `Padding` around the circle, `MaterialTapTargetSize` | The hit area is the whole 48, so a tap on the edge outside the circle still counts | none |
| `semanticLabel` required | optional | An icon has no text, so without a label a screen reader says nothing useful | One more required argument |
| Named constructors `.neutral` / `.tint` | a `look:` enum | Same API style as `HikaButton` | none |
| Colors via a `switch` on a record `(tint:, enabled:)` | nested `if`s | Disabled is one case for both looks (`tint: _`), and the compiler checks that every case is covered | none |

## Thinking steps
1. Separate the visual size (40) from the touch size (48), the `HO-C-Controls` rule.
2. Reuse 04-01 / 04-03: `HikaPressable` handles the press, `semanticLabel` and `onTap: null` while loading.
3. Spot the duplication (spinner) → move it to `core/`.
4. Turn the design's 4 columns (normal / pressed / loading / disabled) × 2 looks into the switch.

## Files
- `lib/core/widgets/hika_icon_button.dart` — the icon button + its color table.
- `lib/core/widgets/hika_spinner.dart` — the shared loading ring.
- `lib/core/widgets/hika_button.dart` — now uses `HikaSpinner` (no behavior change).
- `lib/core/dev/design_gallery/control_sections.dart` — icon button samples.
- `test/core/widgets/hika_icon_button_test.dart` — 13 widget tests.

## Principles & patterns
- **Touch target ≠ visual size** — a small look is fine if the hit area stays 48. Overkill for widgets that are already ≥ 48 (`HikaButton`).
- **Record patterns in `switch`** — matching on 2 values at once, with a wildcard `_`. Overkill for a single bool.
- **Extract on the 2nd use (rule of two)** — the spinner wasn't extracted in 04-03 (1 use), only now.

## Tests
- 48 area / 40 circle / a tap on the area's edge works — the touch-target rule.
- Colors for neutral, tint, pressed (both), disabled — every cell of the table.
- Loading: 18 spinner, icon gone, no tap, «…، جارٍ التحميل» announced.
- Semantics: label + button + enabled + tap action.
- LTR mirror of `back` (a smoke check that `HikaIcon` does it inside the button).
- Checked by 8 mutations: each one failed a test.
- `HikaSpinner` has no test file of its own. Its size is covered through both buttons, and the stroke and track are pure visuals.

## Quiz
1. Why do we keep a 48 touch area when the circle is only 40?
2. Why move the spinner to `core/` now and not in 04-03?
3. What does `(tint: _, enabled: false)` match in the `switch`?
4. Why is `semanticLabel` required here but optional on `HikaPressable`?
5. The tap-on-edge test taps at x = 2. What bug would it catch?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Same as the task commit. -->

````diff
diff --git a/lib/core/dev/design_gallery/control_sections.dart b/lib/core/dev/design_gallery/control_sections.dart
index cd60e3f..2bae2f9 100644
--- a/lib/core/dev/design_gallery/control_sections.dart
+++ b/lib/core/dev/design_gallery/control_sections.dart
@@ -3,6 +3,7 @@ import 'package:flutter/material.dart';
 import '../../theme/hika_spacing.dart';
 import '../../widgets/hika_button.dart';
 import '../../widgets/hika_icon.dart';
+import '../../widgets/hika_icon_button.dart';
 import 'gallery_section.dart';
 
 /// Every button variant and size: enabled (tap to see pressed) and disabled with a reason.
@@ -85,6 +86,32 @@ class ButtonsSection extends StatelessWidget {
             onPressed: null,
             disabledReason: 'بدأ تحضير الطلب',
           ),
+          gap,
+          Wrap(
+            children: [
+              HikaIconButton.neutral(
+                icon: HikaIcons.back,
+                semanticLabel: 'رجوع',
+                onPressed: _noop,
+              ),
+              HikaIconButton.tint(
+                icon: HikaIcons.plus,
+                semanticLabel: 'إضافة إلى السلة',
+                onPressed: _noop,
+              ),
+              HikaIconButton.tint(
+                icon: HikaIcons.plus,
+                semanticLabel: 'إضافة إلى السلة',
+                onPressed: _noop,
+                isLoading: true,
+              ),
+              HikaIconButton.tint(
+                icon: HikaIcons.plus,
+                semanticLabel: 'إضافة إلى السلة، الصنف نفد',
+                onPressed: null,
+              ),
+            ],
+          ),
         ],
       ),
     );
diff --git a/lib/core/widgets/hika_button.dart b/lib/core/widgets/hika_button.dart
index 9a18ce5..8d381a9 100644
--- a/lib/core/widgets/hika_button.dart
+++ b/lib/core/widgets/hika_button.dart
@@ -7,6 +7,7 @@ import '../theme/hika_spacing.dart';
 import '../theme/theme_context.dart';
 import 'hika_icon.dart';
 import 'hika_pressable.dart';
+import 'hika_spinner.dart';
 
 enum HikaButtonVariant { primary, secondary, text, danger }
 
@@ -220,16 +221,10 @@ class _ButtonBody extends StatelessWidget {
         children: [
           Opacity(opacity: isLoading ? 0 : 1, child: content),
           if (isLoading)
-            SizedBox.square(
-              dimension: size.spinner,
-              child: CircularProgressIndicator(
-                strokeWidth: 2.5,
-                strokeCap: StrokeCap.round,
-                color: style.foreground,
-                backgroundColor: style.foreground.withValues(
-                  alpha: spinnerTrackOpacity,
-                ),
-              ),
+            HikaSpinner(
+              size: size.spinner,
+              color: style.foreground,
+              trackOpacity: spinnerTrackOpacity,
             ),
         ],
       ),
diff --git a/lib/core/widgets/hika_icon_button.dart b/lib/core/widgets/hika_icon_button.dart
new file mode 100644
index 0000000..c3a3820
--- /dev/null
+++ b/lib/core/widgets/hika_icon_button.dart
@@ -0,0 +1,120 @@
+import 'package:flutter/material.dart';
+
+import '../l10n/generated/app_localizations.dart';
+import '../theme/hika_colors.dart';
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import 'hika_icon.dart';
+import 'hika_pressable.dart';
+import 'hika_spinner.dart';
+
+/// A round icon button (design `M1-Buttons`): a 40 circle in a 48 touch area.
+///
+/// - [HikaIconButton.neutral]: white with a border (back, close).
+/// - [HikaIconButton.tint]: primary tint, filled primary when pressed (add to cart).
+///
+/// [semanticLabel] is required: the icon alone says nothing to a screen reader.
+/// A null `onPressed` disables it. [isLoading] shows a spinner and ignores taps.
+class HikaIconButton extends StatelessWidget {
+  const HikaIconButton.neutral({
+    required this.icon,
+    required this.semanticLabel,
+    required this.onPressed,
+    this.isLoading = false,
+    super.key,
+  }) : _tint = false;
+
+  const HikaIconButton.tint({
+    required this.icon,
+    required this.semanticLabel,
+    required this.onPressed,
+    this.isLoading = false,
+    super.key,
+  }) : _tint = true;
+
+  final HikaIcons icon;
+  final String semanticLabel;
+  final VoidCallback? onPressed;
+  final bool isLoading;
+  final bool _tint;
+
+  static const _circle = 40.0;
+  static const _iconSize = 20.0;
+  static const _spinnerSize = 18.0;
+
+  @override
+  Widget build(BuildContext context) {
+    final enabled = onPressed != null;
+    return HikaPressable(
+      onTap: isLoading ? null : onPressed,
+      semanticLabel: isLoading
+          ? AppLocalizations.of(context).buttonLoading(semanticLabel)
+          : semanticLabel,
+      builder: (context, pressed) {
+        final style = _IconButtonStyle.of(
+          context.colors,
+          tint: _tint,
+          enabled: enabled,
+          pressed: pressed,
+        );
+        return SizedBox.square(
+          dimension: HikaSpacing.minTouchTarget,
+          child: Center(
+            child: Container(
+              width: _circle,
+              height: _circle,
+              alignment: Alignment.center,
+              decoration: ShapeDecoration(
+                color: style.background,
+                shape: CircleBorder(
+                  side: style.border == null
+                      ? BorderSide.none
+                      : BorderSide(color: style.border!),
+                ),
+              ),
+              child: isLoading
+                  ? HikaSpinner(size: _spinnerSize, color: style.foreground)
+                  : HikaIcon(icon, size: _iconSize, color: style.foreground),
+            ),
+          ),
+        );
+      },
+    );
+  }
+}
+
+/// Colors for one look in one state (table in `04-buttons_inputs.md`).
+class _IconButtonStyle {
+  const _IconButtonStyle({
+    required this.background,
+    required this.foreground,
+    this.border,
+  });
+
+  factory _IconButtonStyle.of(
+    HikaColors c, {
+    required bool tint,
+    required bool enabled,
+    required bool pressed,
+  }) {
+    return switch ((tint: tint, enabled: enabled)) {
+      (tint: _, enabled: false) => _IconButtonStyle(
+        background: c.surfaceMuted,
+        foreground: c.textDisabled,
+      ),
+      (tint: false, enabled: true) => _IconButtonStyle(
+        background: pressed ? c.surfaceMuted : c.surface,
+        foreground: c.textPrimary,
+        border: c.border,
+      ),
+      (tint: true, enabled: true) => _IconButtonStyle(
+        background: pressed ? c.primary : c.primaryTint,
+        foreground: pressed ? c.onPrimary : c.primaryDeep,
+      ),
+    };
+  }
+
+  final Color background;
+  final Color foreground;
+  final Color? border;
+}
diff --git a/lib/core/widgets/hika_spinner.dart b/lib/core/widgets/hika_spinner.dart
new file mode 100644
index 0000000..f235b07
--- /dev/null
+++ b/lib/core/widgets/hika_spinner.dart
@@ -0,0 +1,31 @@
+import 'package:flutter/material.dart';
+
+/// The design's loading ring (`M1-Buttons`): a 2.5 stroke arc with round caps
+/// over a faint track of the same [color].
+class HikaSpinner extends StatelessWidget {
+  const HikaSpinner({
+    required this.size,
+    required this.color,
+    this.trackOpacity = 0.2,
+    super.key,
+  });
+
+  final double size;
+  final Color color;
+
+  /// 0.3 on a filled primary background, 0.2 elsewhere.
+  final double trackOpacity;
+
+  @override
+  Widget build(BuildContext context) {
+    return SizedBox.square(
+      dimension: size,
+      child: CircularProgressIndicator(
+        strokeWidth: 2.5,
+        strokeCap: StrokeCap.round,
+        color: color,
+        backgroundColor: color.withValues(alpha: trackOpacity),
+      ),
+    );
+  }
+}
diff --git a/test/core/widgets/hika_icon_button_test.dart b/test/core/widgets/hika_icon_button_test.dart
new file mode 100644
index 0000000..ae10f4e
--- /dev/null
+++ b/test/core/widgets/hika_icon_button_test.dart
@@ -0,0 +1,316 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_icon.dart';
+import 'package:hika_app/core/widgets/hika_icon_button.dart';
+import 'package:hika_app/core/widgets/hika_spinner.dart';
+
+void main() {
+  const colors = HikaColors.light;
+  const label = 'إضافة إلى السلة';
+
+  void noop() {}
+
+  Future<void> pump(
+    WidgetTester tester,
+    HikaIconButton button, {
+    Locale locale = const Locale('ar'),
+  }) => tester.pumpWidget(
+    MaterialApp(
+      theme: HikaTheme.light(),
+      locale: locale,
+      localizationsDelegates: AppLocalizations.localizationsDelegates,
+      supportedLocales: const [Locale('ar'), Locale('en')],
+      home: Center(child: button),
+    ),
+  );
+
+  Finder circle() => find.descendant(
+    of: find.byType(HikaIconButton),
+    matching: find.byType(Container),
+  );
+
+  ShapeDecoration decoration(WidgetTester tester) =>
+      tester.widget<Container>(circle()).decoration! as ShapeDecoration;
+
+  Color? iconColor(WidgetTester tester) =>
+      tester.widget<HikaIcon>(find.byType(HikaIcon)).color;
+
+  group('HikaIconButton', () {
+    testWidgets('should have a 48 touch area', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaIconButton.tint(
+          icon: HikaIcons.plus,
+          semanticLabel: label,
+          onPressed: noop,
+        ),
+      );
+
+      // Assert
+      expect(
+        tester.getSize(find.byType(HikaIconButton)),
+        const Size.square(48),
+      );
+    });
+
+    testWidgets('should draw a 40 circle', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaIconButton.tint(
+          icon: HikaIcons.plus,
+          semanticLabel: label,
+          onPressed: noop,
+        ),
+      );
+
+      // Assert
+      expect(tester.getSize(circle()), const Size.square(40));
+    });
+
+    testWidgets('should call onPressed when the touch area edge is tapped', (
+      tester,
+    ) async {
+      // Arrange: 2 px inside the 48 area, outside the 40 circle.
+      var taps = 0;
+      await pump(
+        tester,
+        HikaIconButton.tint(
+          icon: HikaIcons.plus,
+          semanticLabel: label,
+          onPressed: () => taps++,
+        ),
+      );
+
+      // Act
+      await tester.tapAt(
+        tester.getTopLeft(find.byType(HikaIconButton)) + const Offset(2, 24),
+      );
+
+      // Assert
+      expect(taps, 1);
+    });
+
+    testWidgets('should use surface, border and text color when neutral', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaIconButton.neutral(
+          icon: HikaIcons.back,
+          semanticLabel: 'رجوع',
+          onPressed: noop,
+        ),
+      );
+
+      // Assert
+      expect(
+        (
+          decoration(tester).color,
+          (decoration(tester).shape as CircleBorder).side.color,
+          iconColor(tester),
+        ),
+        (colors.surface, colors.border, colors.textPrimary),
+      );
+    });
+
+    testWidgets('should use tint colors when tint is idle', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaIconButton.tint(
+          icon: HikaIcons.plus,
+          semanticLabel: label,
+          onPressed: noop,
+        ),
+      );
+
+      // Assert
+      expect(
+        (decoration(tester).color, iconColor(tester)),
+        (colors.primaryTint, colors.primaryDeep),
+      );
+    });
+
+    testWidgets('should fill primary when tint is pressed', (tester) async {
+      // Arrange
+      await pump(
+        tester,
+        HikaIconButton.tint(
+          icon: HikaIcons.plus,
+          semanticLabel: label,
+          onPressed: noop,
+        ),
+      );
+
+      // Act
+      await tester.startGesture(tester.getCenter(circle()));
+      await tester.pump();
+
+      // Assert
+      expect(
+        (decoration(tester).color, iconColor(tester)),
+        (colors.primary, colors.onPrimary),
+      );
+    });
+
+    testWidgets('should use muted surface when neutral is pressed', (
+      tester,
+    ) async {
+      // Arrange
+      await pump(
+        tester,
+        HikaIconButton.neutral(
+          icon: HikaIcons.back,
+          semanticLabel: 'رجوع',
+          onPressed: noop,
+        ),
+      );
+
+      // Act
+      await tester.startGesture(tester.getCenter(circle()));
+      await tester.pump();
+
+      // Assert
+      expect(decoration(tester).color, colors.surfaceMuted);
+    });
+
+    testWidgets('should use disabled colors when onPressed is null', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const HikaIconButton.tint(
+          icon: HikaIcons.plus,
+          semanticLabel: label,
+          onPressed: null,
+        ),
+      );
+
+      // Assert
+      expect(
+        (decoration(tester).color, iconColor(tester)),
+        (colors.surfaceMuted, colors.textDisabled),
+      );
+    });
+
+    testWidgets('should show an 18 spinner instead of the icon when loading', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaIconButton.tint(
+          icon: HikaIcons.plus,
+          semanticLabel: label,
+          onPressed: noop,
+          isLoading: true,
+        ),
+      );
+
+      // Assert
+      expect(find.byType(HikaIcon), findsNothing);
+      expect(tester.getSize(find.byType(HikaSpinner)), const Size.square(18));
+    });
+
+    testWidgets('should not call onPressed when loading', (tester) async {
+      // Arrange
+      var taps = 0;
+      await pump(
+        tester,
+        HikaIconButton.tint(
+          icon: HikaIcons.plus,
+          semanticLabel: label,
+          onPressed: () => taps++,
+          isLoading: true,
+        ),
+      );
+
+      // Act
+      await tester.tap(find.byType(HikaIconButton));
+
+      // Assert
+      expect(taps, 0);
+    });
+
+    testWidgets('should expose semanticLabel as a button', (tester) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pump(
+        tester,
+        HikaIconButton.tint(
+          icon: HikaIcons.plus,
+          semanticLabel: label,
+          onPressed: noop,
+        ),
+      );
+
+      // Assert
+      expect(
+        tester.getSemantics(find.byType(HikaIconButton)),
+        matchesSemantics(
+          label: label,
+          isButton: true,
+          hasEnabledState: true,
+          isEnabled: true,
+          hasTapAction: true,
+        ),
+      );
+      semantics.dispose();
+    });
+
+    testWidgets('should announce label and loading when loading', (
+      tester,
+    ) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pump(
+        tester,
+        HikaIconButton.tint(
+          icon: HikaIcons.plus,
+          semanticLabel: label,
+          onPressed: noop,
+          isLoading: true,
+        ),
+      );
+
+      // Assert
+      expect(find.bySemanticsLabel('$label، جارٍ التحميل'), findsOneWidget);
+      semantics.dispose();
+    });
+
+    testWidgets('should mirror directional icon when direction is LTR', (
+      tester,
+    ) async {
+      // Arrange + Act: the en locale gives LTR.
+      await pump(
+        tester,
+        HikaIconButton.neutral(
+          icon: HikaIcons.back,
+          semanticLabel: 'back',
+          onPressed: noop,
+        ),
+        locale: const Locale('en'),
+      );
+
+      // Assert
+      expect(
+        find.descendant(
+          of: find.byType(HikaIcon),
+          matching: find.byType(Transform),
+        ),
+        findsOneWidget,
+      );
+    });
+  });
+}
````
