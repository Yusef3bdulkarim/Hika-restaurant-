# design_system-06-03 — `InlineAlert` + `HikaLinkButton`

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Screens need an in-page message (receipt accepted, payment in review, order late, receipt rejected, min order, closed now) in 5 tones, sometimes with an action under the text.
- The action is a small 14/600 link; the error block (10) and snackbar (04) use the same link → one shared `HikaLinkButton`.

## Assumptions
- Icon ↔ text gap 12 (`md`, `M1-Feedback`) instead of `HO-C`'s 10: 10 is off the 4 scale. Horizontal padding 14 stays (design value, local const, already local in the radio card).
- No 2 px gap between title and message (design has 2): the line heights already separate them.
- Title alone = `label` (14/500), as in the design's one-line alerts; with a message = `labelStrong` (14/600).
- Link padding: 12 on each side by default (snackbar, error block); the alert passes `0` so the link starts where the text starts (the design uses a negative margin for the same thing).
- The link has no pressed color in the design → only the `HikaPressable` scale.
- `actionLabel` and `onAction` must come together (`assert`), so the alert's link is never disabled.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| New `HikaLinkButton` in `core/widgets` | `HikaButton.text` | `HikaButton.text` is 15/600 with 16 padding and a pressed bg; the design link is 14/600 and lines up with the text | Two "text buttons" in the kit; docs say which is which |
| `padding` param (default 12) | Fixed 12 + negative offset in the alert · two widgets | One number covers the 3 uses; `0` keeps the 48 touch area | One more param |
| `onDark` bool | `color` param | Only two colors exist in the design; a free color would allow off-palette links | A 3rd color needs a change |
| Tone → record `(background, foreground, icon, glyph)` | 4 switches · a style class | One table, read in one place, like `HikaBadgeTone` | Record with 4 fields is at the limit; a class would be next |
| `Semantics(container: true, liveRegion: true)` around the alert | `MergeSemantics` | Title + message read as one node, the link stays its own button; screen readers announce the alert when it appears | Live region on alerts that are there from the start too (harmless: announce on change only) |

## Thinking steps
1. Compare `M1-Feedback` and `HO-C-Feedback`: same colors; `HO-C` is smaller (padding 12 × 14, icon 20, 14 px text) → use `HO-C` sizes, `M1` gap.
2. List the tones: 4 from the breakdown + `neutral` from `HO-C`. Warning is the only tone where the icon color differs from the text.
3. Find the link in 3 places (alert, error block, snackbar) → shared widget now, built on `HikaPressable` for press + semantics.
4. Write tests per tone, per title style, action, icon swap, live region; then break 6 things on purpose (warning icon color, title weights, live region, icon swap, `onDark`, min size): each failed its test, files restored from backups.

## Files
- `lib/core/widgets/hika_link_button.dart` — small action link, min 48 × 48, `primaryDeep` / `primaryTint` / disabled
- `lib/core/widgets/inline_alert.dart` — `InlineAlertTone` (5) + `InlineAlert`
- `lib/core/dev/design_gallery/feedback_sections.dart` — `AlertsSection` (design examples)
- `lib/core/dev/design_gallery/design_gallery_page.dart` — adds `AlertsSection`
- `test/core/widgets/hika_link_button_test.dart`, `test/core/widgets/inline_alert_test.dart`, gallery test (`Alerts`)

## Principles & patterns
- **Rule of two → core** — the link is used by 3 widgets of this sub-feature, so it is public in `core/widgets` — overkill if only the alert used it (then it would be private).
- **Live region** — content that appears without a user action is announced — overkill (noise) for text that is always there and never changes.
- **Paired params with an assert** — `actionLabel` + `onAction` — a small record `({String label, VoidCallback onPressed})? action` would make the pair impossible to break at compile time; chosen the flat params to match the rest of the kit.

## Tests
- `should use tone bg, text and icon when {tone}` (×5) — bg, radius 12, title + message color, icon glyph, icon color, size 20.
- `should use labelStrong title and bodySmall message when message is given` / `should use label title when the title is alone`.
- `should show action and call onAction when tapped` · `should show no action when actionLabel is null`.
- `should show the given icon instead of the tone icon` — moon keeps the tone color.
- `should be a live region with title and message` — one node «title\nmessage» (uses `isSemantics`; `containsSemantics` is deprecated since 3.40).
- `should assert when actionLabel comes without onAction`.
- Link: min 48 × 48 with a 1-letter label and no padding · labelStrong `primaryDeep` · `primaryTint` on dark · tap · disabled color + semantics.
- Not tested: icon / text vertical alignment (visual, gallery check).

## Quiz
1. Why is the link a new widget instead of `HikaButton.text`? What would you lose by reusing it?
2. What does `Semantics(container: true)` change compared with `MergeSemantics` here?
3. Why does the warning tone need a separate icon color while the others don't?
4. How would a record `action` param remove the need for the `assert`?
5. The link with `padding: 0` is still 48 wide when the label is short. Where does the extra width go, and does it break the alignment?

## Diff

````diff
diff --git a/lib/core/dev/design_gallery/design_gallery_page.dart b/lib/core/dev/design_gallery/design_gallery_page.dart
index ab47638..58a052c 100644
--- a/lib/core/dev/design_gallery/design_gallery_page.dart
+++ b/lib/core/dev/design_gallery/design_gallery_page.dart
@@ -38,6 +38,7 @@ class DesignGalleryPage extends StatelessWidget {
           RatingSection(),
           TabsSection(),
           BadgesSection(),
+          AlertsSection(),
         ],
       ),
     );
diff --git a/lib/core/dev/design_gallery/feedback_sections.dart b/lib/core/dev/design_gallery/feedback_sections.dart
index c6adbf7..6b67132 100644
--- a/lib/core/dev/design_gallery/feedback_sections.dart
+++ b/lib/core/dev/design_gallery/feedback_sections.dart
@@ -2,6 +2,8 @@ import 'package:flutter/material.dart';
 
 import '../../theme/hika_spacing.dart';
 import '../../widgets/hika_badge.dart';
+import '../../widgets/hika_icon.dart';
+import '../../widgets/inline_alert.dart';
 import 'gallery_section.dart';
 
 /// Badges: the 4 tones with the design's examples, and count badges.
@@ -30,3 +32,59 @@ class BadgesSection extends StatelessWidget {
     );
   }
 }
+
+/// Inline alerts: the 5 tones with the design's examples, a title-only alert,
+/// actions, and the "closed" alert with the moon icon.
+class AlertsSection extends StatelessWidget {
+  const AlertsSection({super.key});
+
+  static final _nbsp = String.fromCharCode(0xA0);
+
+  static void _noop() {}
+
+  @override
+  Widget build(BuildContext context) {
+    return GallerySection(
+      title: 'Alerts',
+      child: Column(
+        crossAxisAlignment: CrossAxisAlignment.stretch,
+        spacing: HikaSpacing.md,
+        children: [
+          const InlineAlert(
+            tone: InlineAlertTone.success,
+            title: 'تم قبول الإيصال',
+            message: 'جارٍ تحضير طلبك',
+          ),
+          const InlineAlert(
+            tone: InlineAlertTone.info,
+            title: 'الدفع قيد المراجعة',
+            message: 'نراجع الدفع خلال 10 دقائق عادةً',
+          ),
+          InlineAlert(
+            tone: InlineAlertTone.warning,
+            title: 'تنتهي صلاحية 5$_nbspج.م يوم 25 أكتوبر',
+            actionLabel: 'تصفح القائمة',
+            onAction: _noop,
+          ),
+          const InlineAlert(
+            tone: InlineAlertTone.error,
+            title: 'تعذّر تحديث الأسعار',
+            message: 'يمكن المحاولة مرة أخرى بعد لحظات',
+            actionLabel: 'إعادة المحاولة',
+            onAction: _noop,
+          ),
+          InlineAlert(
+            tone: InlineAlertTone.neutral,
+            title: 'الحد الأدنى للتوصيل إلى [منطقة ج] 100$_nbspج.م',
+          ),
+          const InlineAlert(
+            tone: InlineAlertTone.info,
+            icon: HikaIcons.moon,
+            title: 'مغلق الآن · نفتح 11:00 ص',
+            message: 'يمكن الطلب لوقت لاحق',
+          ),
+        ],
+      ),
+    );
+  }
+}
diff --git a/lib/core/widgets/hika_link_button.dart b/lib/core/widgets/hika_link_button.dart
new file mode 100644
index 0000000..2a089b9
--- /dev/null
+++ b/lib/core/widgets/hika_link_button.dart
@@ -0,0 +1,57 @@
+import 'package:flutter/material.dart';
+
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import 'hika_pressable.dart';
+
+/// A small text action inside a message: «إعادة المحاولة», «عرض السلة»
+/// (designs `M1-Feedback`, `HO-C-Feedback`). `labelStrong`, at least 48 × 48.
+///
+/// `primaryDeep` on light backgrounds; [onDark] = `primaryTint` (snackbar).
+/// [padding] is the space on each side; pass `0` to line the label up with
+/// the text above it (inline alert). A null [onPressed] disables it.
+class HikaLinkButton extends StatelessWidget {
+  const HikaLinkButton({
+    required this.label,
+    required this.onPressed,
+    this.onDark = false,
+    this.padding = HikaSpacing.md,
+    super.key,
+  });
+
+  final String label;
+  final VoidCallback? onPressed;
+  final bool onDark;
+  final double padding;
+
+  @override
+  Widget build(BuildContext context) {
+    final c = context.colors;
+    final color = onPressed == null
+        ? c.textDisabled
+        : onDark
+        ? c.primaryTint
+        : c.primaryDeep;
+
+    return HikaPressable(
+      onTap: onPressed,
+      builder: (context, _) => ConstrainedBox(
+        constraints: const BoxConstraints(
+          minWidth: HikaSpacing.minTouchTarget,
+          minHeight: HikaSpacing.minTouchTarget,
+        ),
+        child: Padding(
+          padding: EdgeInsets.symmetric(horizontal: padding),
+          child: Align(
+            widthFactor: 1,
+            heightFactor: 1,
+            child: Text(
+              label,
+              style: context.textStyles.labelStrong.copyWith(color: color),
+            ),
+          ),
+        ),
+      ),
+    );
+  }
+}
diff --git a/lib/core/widgets/inline_alert.dart b/lib/core/widgets/inline_alert.dart
new file mode 100644
index 0000000..94efc4c
--- /dev/null
+++ b/lib/core/widgets/inline_alert.dart
@@ -0,0 +1,138 @@
+import 'package:flutter/material.dart';
+
+import '../theme/hika_colors.dart';
+import '../theme/hika_radii.dart';
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import 'hika_icon.dart';
+import 'hika_link_button.dart';
+
+/// Alert kinds (design `HO-C-Feedback`): [info] is for waiting and
+/// information only, [error] always comes with the way out (an action).
+enum InlineAlertTone {
+  success,
+  info,
+  warning,
+  error,
+  neutral;
+
+  ({Color background, Color foreground, Color icon, HikaIcons glyph}) _style(
+    HikaColors c,
+  ) => switch (this) {
+    success => (
+      background: c.successBg,
+      foreground: c.successFg,
+      icon: c.successFg,
+      glyph: HikaIcons.success,
+    ),
+    info => (
+      background: c.infoBg,
+      foreground: c.infoFg,
+      icon: c.infoFg,
+      glyph: HikaIcons.info,
+    ),
+    warning => (
+      background: c.warningBg,
+      foreground: c.warningFg,
+      icon: c.warningIcon,
+      glyph: HikaIcons.warning,
+    ),
+    error => (
+      background: c.errorBg,
+      foreground: c.errorFg,
+      icon: c.errorFg,
+      glyph: HikaIcons.error,
+    ),
+    neutral => (
+      background: c.surfaceMuted,
+      foreground: c.textPrimary,
+      icon: c.textSecondary,
+      glyph: HikaIcons.info,
+    ),
+  };
+}
+
+/// A message inside the page: tone icon, [title], optional [message] and an
+/// optional action link under the text. [icon] replaces the tone icon
+/// (e.g. `moon` for "closed now"). Read by screen readers when it appears.
+class InlineAlert extends StatelessWidget {
+  const InlineAlert({
+    required this.tone,
+    required this.title,
+    this.message,
+    this.actionLabel,
+    this.onAction,
+    this.icon,
+    super.key,
+  }) : assert(
+         (actionLabel == null) == (onAction == null),
+         'actionLabel and onAction go together',
+       );
+
+  final InlineAlertTone tone;
+  final String title;
+  final String? message;
+  final String? actionLabel;
+  final VoidCallback? onAction;
+  final HikaIcons? icon;
+
+  static const _iconSize = 20.0;
+
+  // Design value, off the 4 scale (also local in the radio card).
+  static const _horizontalPadding = 14.0;
+
+  @override
+  Widget build(BuildContext context) {
+    final style = tone._style(context.colors);
+    final t = context.textStyles;
+    final message = this.message;
+    final actionLabel = this.actionLabel;
+
+    return Semantics(
+      container: true,
+      liveRegion: true,
+      child: Container(
+        padding: const EdgeInsets.symmetric(
+          horizontal: _horizontalPadding,
+          vertical: HikaSpacing.md,
+        ),
+        decoration: BoxDecoration(
+          color: style.background,
+          borderRadius: BorderRadius.circular(HikaRadii.md),
+        ),
+        child: Row(
+          crossAxisAlignment: CrossAxisAlignment.start,
+          spacing: HikaSpacing.md,
+          children: [
+            HikaIcon(icon ?? style.glyph, size: _iconSize, color: style.icon),
+            Expanded(
+              child: Column(
+                crossAxisAlignment: CrossAxisAlignment.start,
+                children: [
+                  Text(
+                    title,
+                    // A title alone is lighter (design: one-line alerts are 500).
+                    style: (message == null ? t.label : t.labelStrong).copyWith(
+                      color: style.foreground,
+                    ),
+                  ),
+                  if (message != null)
+                    Text(
+                      message,
+                      style: t.bodySmall.copyWith(color: style.foreground),
+                    ),
+                  if (actionLabel != null)
+                    HikaLinkButton(
+                      label: actionLabel,
+                      onPressed: onAction,
+                      padding: 0,
+                    ),
+                ],
+              ),
+            ),
+          ],
+        ),
+      ),
+    );
+  }
+}
diff --git a/test/core/dev/design_gallery/design_gallery_page_test.dart b/test/core/dev/design_gallery/design_gallery_page_test.dart
index 95a69d0..5b08a99 100644
--- a/test/core/dev/design_gallery/design_gallery_page_test.dart
+++ b/test/core/dev/design_gallery/design_gallery_page_test.dart
@@ -24,6 +24,7 @@ void main() {
       'Rating',
       'Tabs',
       'Badges',
+      'Alerts',
     ];
 
     // Smallest and largest supported widths, at the largest supported font scale.
diff --git a/test/core/widgets/hika_link_button_test.dart b/test/core/widgets/hika_link_button_test.dart
new file mode 100644
index 0000000..1b4e07a
--- /dev/null
+++ b/test/core/widgets/hika_link_button_test.dart
@@ -0,0 +1,90 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_link_button.dart';
+
+void main() {
+  const colors = HikaColors.light;
+  const label = 'إعادة المحاولة';
+
+  Future<void> pump(WidgetTester tester, HikaLinkButton button) =>
+      tester.pumpWidget(
+        MaterialApp(
+          theme: HikaTheme.light(),
+          home: Directionality(
+            textDirection: TextDirection.rtl,
+            child: Center(child: button),
+          ),
+        ),
+      );
+
+  TextStyle styleOf(WidgetTester tester) =>
+      tester.widget<Text>(find.text(label)).style!;
+
+  group('HikaLinkButton', () {
+    testWidgets('should be at least 48 × 48 when the label is short', (
+      tester,
+    ) async {
+      // Arrange + Act: no padding, one letter.
+      await pump(
+        tester,
+        HikaLinkButton(label: 'أ', onPressed: () {}, padding: 0),
+      );
+
+      // Assert
+      final size = tester.getSize(find.byType(HikaLinkButton));
+      expect(size.width, greaterThanOrEqualTo(48));
+      expect(size.height, 48);
+    });
+
+    testWidgets('should use labelStrong in primaryDeep when on light', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, HikaLinkButton(label: label, onPressed: () {}));
+
+      // Assert
+      expect(styleOf(tester).color, colors.primaryDeep);
+      expect(styleOf(tester).fontSize, 14);
+      expect(styleOf(tester).fontWeight, FontWeight.w600);
+    });
+
+    testWidgets('should use primaryTint when onDark', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaLinkButton(label: label, onPressed: () {}, onDark: true),
+      );
+
+      // Assert
+      expect(styleOf(tester).color, colors.primaryTint);
+    });
+
+    testWidgets('should call onPressed when tapped', (tester) async {
+      // Arrange
+      var taps = 0;
+      await pump(tester, HikaLinkButton(label: label, onPressed: () => taps++));
+
+      // Act
+      await tester.tap(find.text(label));
+
+      // Assert
+      expect(taps, 1);
+    });
+
+    testWidgets('should be disabled with textDisabled when onPressed is null', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, const HikaLinkButton(label: label, onPressed: null));
+
+      // Assert
+      expect(styleOf(tester).color, colors.textDisabled);
+      expect(
+        tester.getSemantics(find.text(label)),
+        matchesSemantics(label: label, isButton: true, hasEnabledState: true),
+      );
+    });
+  });
+}
diff --git a/test/core/widgets/inline_alert_test.dart b/test/core/widgets/inline_alert_test.dart
new file mode 100644
index 0000000..3821932
--- /dev/null
+++ b/test/core/widgets/inline_alert_test.dart
@@ -0,0 +1,215 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_icon.dart';
+import 'package:hika_app/core/widgets/hika_link_button.dart';
+import 'package:hika_app/core/widgets/inline_alert.dart';
+
+void main() {
+  const colors = HikaColors.light;
+  const title = 'تعذّر تحديث الأسعار';
+  const message = 'يمكن المحاولة مرة أخرى بعد لحظات';
+
+  Future<void> pump(WidgetTester tester, InlineAlert alert) =>
+      tester.pumpWidget(
+        MaterialApp(
+          theme: HikaTheme.light(),
+          home: Directionality(
+            textDirection: TextDirection.rtl,
+            child: Center(child: SizedBox(width: 343, child: alert)),
+          ),
+        ),
+      );
+
+  TextStyle styleOf(WidgetTester tester, String text) =>
+      tester.widget<Text>(find.text(text)).style!;
+
+  group('InlineAlert', () {
+    // (tone, bg, text, icon color, icon) from HO-C-Feedback.
+    final tones = <(InlineAlertTone, Color, Color, Color, HikaIcons)>[
+      (
+        InlineAlertTone.success,
+        colors.successBg,
+        colors.successFg,
+        colors.successFg,
+        HikaIcons.success,
+      ),
+      (
+        InlineAlertTone.info,
+        colors.infoBg,
+        colors.infoFg,
+        colors.infoFg,
+        HikaIcons.info,
+      ),
+      (
+        InlineAlertTone.warning,
+        colors.warningBg,
+        colors.warningFg,
+        colors.warningIcon,
+        HikaIcons.warning,
+      ),
+      (
+        InlineAlertTone.error,
+        colors.errorBg,
+        colors.errorFg,
+        colors.errorFg,
+        HikaIcons.error,
+      ),
+      (
+        InlineAlertTone.neutral,
+        colors.surfaceMuted,
+        colors.textPrimary,
+        colors.textSecondary,
+        HikaIcons.info,
+      ),
+    ];
+    for (final (tone, background, text, iconColor, glyph) in tones) {
+      testWidgets('should use tone bg, text and icon when ${tone.name}', (
+        tester,
+      ) async {
+        // Arrange + Act
+        await pump(
+          tester,
+          InlineAlert(tone: tone, title: title, message: message),
+        );
+
+        // Assert
+        final box = tester.widget<Container>(
+          find.descendant(
+            of: find.byType(InlineAlert),
+            matching: find.byType(Container),
+          ),
+        );
+        final decoration = box.decoration! as BoxDecoration;
+        expect(decoration.color, background);
+        expect(decoration.borderRadius, BorderRadius.circular(12));
+        expect(styleOf(tester, title).color, text);
+        expect(styleOf(tester, message).color, text);
+        final icon = tester.widget<HikaIcon>(find.byType(HikaIcon));
+        expect(icon.icon, glyph);
+        expect(icon.color, iconColor);
+        expect(icon.size, 20);
+      });
+    }
+
+    testWidgets('should use labelStrong title and bodySmall message when '
+        'message is given', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const InlineAlert(
+          tone: InlineAlertTone.info,
+          title: title,
+          message: message,
+        ),
+      );
+
+      // Assert
+      expect(styleOf(tester, title).fontWeight, FontWeight.w600);
+      expect(styleOf(tester, message).fontSize, 14);
+      expect(styleOf(tester, message).fontWeight, FontWeight.w400);
+    });
+
+    testWidgets('should use label title when the title is alone', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const InlineAlert(tone: InlineAlertTone.neutral, title: title),
+      );
+
+      // Assert
+      expect(styleOf(tester, title).fontSize, 14);
+      expect(styleOf(tester, title).fontWeight, FontWeight.w500);
+    });
+
+    testWidgets('should show action and call onAction when tapped', (
+      tester,
+    ) async {
+      // Arrange
+      var taps = 0;
+      await pump(
+        tester,
+        InlineAlert(
+          tone: InlineAlertTone.error,
+          title: title,
+          actionLabel: 'إعادة المحاولة',
+          onAction: () => taps++,
+        ),
+      );
+
+      // Act
+      await tester.tap(find.text('إعادة المحاولة'));
+
+      // Assert
+      expect(find.byType(HikaLinkButton), findsOneWidget);
+      expect(taps, 1);
+    });
+
+    testWidgets('should show no action when actionLabel is null', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const InlineAlert(tone: InlineAlertTone.info, title: title),
+      );
+
+      // Assert
+      expect(find.byType(HikaLinkButton), findsNothing);
+    });
+
+    testWidgets('should show the given icon instead of the tone icon', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const InlineAlert(
+          tone: InlineAlertTone.info,
+          title: title,
+          icon: HikaIcons.moon,
+        ),
+      );
+
+      // Assert
+      final icon = tester.widget<HikaIcon>(find.byType(HikaIcon));
+      expect(icon.icon, HikaIcons.moon);
+      expect(icon.color, colors.infoFg);
+    });
+
+    testWidgets('should be a live region with title and message', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const InlineAlert(
+          tone: InlineAlertTone.success,
+          title: title,
+          message: message,
+        ),
+      );
+
+      // Assert
+      expect(
+        tester.getSemantics(find.text(title)),
+        isSemantics(label: '$title\n$message', isLiveRegion: true),
+      );
+    });
+
+    test('should assert when actionLabel comes without onAction', () {
+      // Act + Assert
+      expect(
+        () => InlineAlert(
+          tone: InlineAlertTone.error,
+          title: title,
+          actionLabel: 'إعادة المحاولة',
+        ),
+        throwsAssertionError,
+      );
+    });
+  });
+}
````
