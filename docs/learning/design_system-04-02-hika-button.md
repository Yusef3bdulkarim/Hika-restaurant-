# design_system-04-02 — HikaButton: variants, sizes, disabled reason

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Every screen needs the same 4 button looks (primary, secondary, text, danger) in 2 heights, with pressed and disabled colors from `M1-Buttons`.
- A disabled button must say **why** (under it, and to screen readers).

## Assumptions
- Primary and secondary fill the width they get. Text and danger hug their label (plan assumption 1).
- Text and danger are always 48 (the design only shows them at 48), so their constructors have no `size`.
- Only danger has a leading icon (the only variant with an icon in the design).
- The gap of 6 (label ↔ reason, icon ↔ label) has no spacing token, so it's a named private const. If inputs (05) need 6 too, that's a sign to add a token.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Named constructors `.primary / .secondary / .text / .danger` | one constructor + a `variant:` param | Each variant shows only the params it supports (no `size` on text, `icon` only on danger) | 4 constructors to keep in sync |
| `HikaButtonSize` enum carrying `height` | raw `double height` | Only 52 / 48 are allowed, so a wrong height can't be passed | none |
| Colors in one `switch` with `when !enabled` guards | `if` chains, or a `WidgetStateProperty` | The whole color table reads top to bottom, and the compiler checks every variant is covered | none |
| `minHeight`, not a fixed `height` | `height: 52` | At 130 % font a long label wraps instead of overflowing | The button can grow taller than 52 at extreme sizes |
| Reason as `semanticHint` + `ExcludeSemantics` on the visible text | let both be read | The reason is read once, attached to the button it explains | none |
| Reason hidden while enabled | always show it if given | A reason only makes sense when the button is disabled, so callers can pass it every time | none |

## Thinking steps
1. Turn the design table into data: variant × state → (background, foreground, border).
2. Keep the press logic in `HikaPressable` (04-01). The button only maps `pressed` to colors.
3. Decide the layout per variant: fill vs hug, and the reason centered vs start-aligned.
4. Check accessibility: the reason as a hint, no double reading.
5. Check robustness: 360 px at 130 % font in the gallery overflow test.

## Files
- `lib/core/widgets/hika_button.dart` — the button, its size enum, the private body and the color table.
- `lib/core/dev/design_gallery/control_sections.dart` — the `ButtonsSection` gallery block.
- `lib/core/dev/design_gallery/design_gallery_page.dart` — adds the section.
- `test/core/widgets/hika_button_test.dart` — 17 widget tests.
- `test/core/dev/design_gallery/design_gallery_page_test.dart` — `Buttons` added to the overflow list.

## Principles & patterns
- **Composition** — the button = `HikaPressable` + a body. No subclassing.
- **Exhaustive `switch` on an enum** — adding a 5th variant fails to compile until it gets colors. That would be overkill for 1-2 cases, where an `if` is enough.
- **Private widget class (`_ButtonBody`) over a helper method** — Flutter can rebuild it on its own and it's cheaper to diff.
- **Making illegal states unrepresentable** — no `size` on text / danger, no `icon` on primary.

## Tests
- Height 52 / 48 — the design's two sizes.
- One color test per variant + pressed (primary, text) + disabled (primary, secondary border) — each row of the table.
- Reason under the button / hidden when enabled / read once as a hint.
- Fill vs hug width.
- Danger icon + its color; `onPressed` called on tap.
- Checked by 8 mutations: each one failed a test.
- Not tested: the pressed colors of secondary / danger, which come from the same switch pattern as the 2 that are tested. Long-label wrapping is covered by the gallery overflow test.

## Quiz
1. Why do named constructors fit better here than one constructor with a `variant` param?
2. What does `when !enabled` do in a `switch` case, and why must those cases come before the enabled ones?
3. Why `minHeight` instead of `height`, and what does it cost?
4. A disabled button shows its reason on screen. Why do we hide that text from semantics?
5. When would a `WidgetStateProperty` (Material style) beat our plain `switch`?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Same as the task commit (bcb5e1b). -->

````diff
diff --git a/lib/core/dev/design_gallery/control_sections.dart b/lib/core/dev/design_gallery/control_sections.dart
new file mode 100644
index 0000000..d08968a
--- /dev/null
+++ b/lib/core/dev/design_gallery/control_sections.dart
@@ -0,0 +1,67 @@
+import 'package:flutter/material.dart';
+
+import '../../theme/hika_spacing.dart';
+import '../../widgets/hika_button.dart';
+import '../../widgets/hika_icon.dart';
+import 'gallery_section.dart';
+
+/// Every button variant and size: enabled (tap to see pressed) and disabled with a reason.
+/// Labels are the design's Arabic examples.
+class ButtonsSection extends StatelessWidget {
+  const ButtonsSection({super.key});
+
+  static void _noop() {}
+
+  @override
+  Widget build(BuildContext context) {
+    const gap = SizedBox(height: HikaSpacing.md);
+    return const GallerySection(
+      title: 'Buttons',
+      child: Column(
+        crossAxisAlignment: CrossAxisAlignment.start,
+        children: [
+          HikaButton.primary(
+            label: 'تأكيد الطلب',
+            size: HikaButtonSize.large,
+            onPressed: _noop,
+          ),
+          gap,
+          HikaButton.primary(
+            label: 'تأكيد الطلب',
+            size: HikaButtonSize.large,
+            onPressed: null,
+            disabledReason: 'لم يتم اختيار المنطقة',
+          ),
+          gap,
+          HikaButton.primary(label: 'إنشاء حساب', onPressed: _noop),
+          gap,
+          HikaButton.secondary(
+            label: 'إضافة عنوان آخر',
+            size: HikaButtonSize.large,
+            onPressed: _noop,
+          ),
+          gap,
+          HikaButton.secondary(
+            label: 'إعادة المحاولة',
+            onPressed: null,
+            disabledReason: 'لا يوجد اتصال بالإنترنت بعد',
+          ),
+          gap,
+          HikaButton.text(label: 'تغيير العنوان', onPressed: _noop),
+          HikaButton.text(label: 'تغيير العنوان', onPressed: null),
+          gap,
+          HikaButton.danger(
+            label: 'إلغاء الطلب',
+            icon: HikaIcons.trash,
+            onPressed: _noop,
+          ),
+          HikaButton.danger(
+            label: 'إلغاء الطلب',
+            onPressed: null,
+            disabledReason: 'بدأ تحضير الطلب',
+          ),
+        ],
+      ),
+    );
+  }
+}
diff --git a/lib/core/dev/design_gallery/design_gallery_page.dart b/lib/core/dev/design_gallery/design_gallery_page.dart
index 48d722e..95c4cb1 100644
--- a/lib/core/dev/design_gallery/design_gallery_page.dart
+++ b/lib/core/dev/design_gallery/design_gallery_page.dart
@@ -2,6 +2,7 @@ import 'package:flutter/material.dart';
 
 import '../../theme/hika_spacing.dart';
 import 'asset_sections.dart';
+import 'control_sections.dart';
 import 'token_sections.dart';
 
 /// Dev-only page that shows every token and component with all its states.
@@ -25,6 +26,7 @@ class DesignGalleryPage extends StatelessWidget {
           IconsSection(),
           IllustrationsSection(),
           LogoSection(),
+          ButtonsSection(),
         ],
       ),
     );
diff --git a/lib/core/widgets/hika_button.dart b/lib/core/widgets/hika_button.dart
new file mode 100644
index 0000000..d3c2b29
--- /dev/null
+++ b/lib/core/widgets/hika_button.dart
@@ -0,0 +1,238 @@
+import 'package:flutter/material.dart';
+
+import '../theme/hika_colors.dart';
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import 'hika_icon.dart';
+import 'hika_pressable.dart';
+
+enum HikaButtonVariant { primary, secondary, text, danger }
+
+/// Height: [large] 52 for fixed bottom buttons, [medium] 48 everywhere else.
+enum HikaButtonSize {
+  large(52),
+  medium(48);
+
+  const HikaButtonSize(this.height);
+
+  final double height;
+}
+
+/// The app's text button (design `M1-Buttons`).
+///
+/// - [HikaButton.primary] and [HikaButton.secondary] fill the width they get.
+/// - [HikaButton.text] and [HikaButton.danger] hug their label and are always 48.
+///
+/// A null `onPressed` disables it. A [disabledReason] is then shown under it
+/// and read by screen readers as the button's hint.
+class HikaButton extends StatelessWidget {
+  const HikaButton.primary({
+    required this.label,
+    required this.onPressed,
+    this.size = HikaButtonSize.medium,
+    this.disabledReason,
+    super.key,
+  }) : variant = HikaButtonVariant.primary,
+       icon = null;
+
+  const HikaButton.secondary({
+    required this.label,
+    required this.onPressed,
+    this.size = HikaButtonSize.medium,
+    this.disabledReason,
+    super.key,
+  }) : variant = HikaButtonVariant.secondary,
+       icon = null;
+
+  const HikaButton.text({
+    required this.label,
+    required this.onPressed,
+    this.disabledReason,
+    super.key,
+  }) : variant = HikaButtonVariant.text,
+       size = HikaButtonSize.medium,
+       icon = null;
+
+  const HikaButton.danger({
+    required this.label,
+    required this.onPressed,
+    this.icon,
+    this.disabledReason,
+    super.key,
+  }) : variant = HikaButtonVariant.danger,
+       size = HikaButtonSize.medium;
+
+  final String label;
+  final VoidCallback? onPressed;
+  final HikaButtonVariant variant;
+  final HikaButtonSize size;
+  final HikaIcons? icon;
+  final String? disabledReason;
+
+  // Design values with no spacing token: label ↔ reason, icon ↔ label.
+  static const _gap = 6.0;
+  static const _iconSize = 20.0;
+
+  bool get _fillsWidth =>
+      variant == HikaButtonVariant.primary ||
+      variant == HikaButtonVariant.secondary;
+
+  @override
+  Widget build(BuildContext context) {
+    final enabled = onPressed != null;
+    final reason = enabled ? null : disabledReason;
+
+    final button = HikaPressable(
+      onTap: onPressed,
+      semanticHint: reason,
+      builder: (context, pressed) => _ButtonBody(
+        label: label,
+        icon: icon,
+        height: size.height,
+        style: _ButtonStyle.of(context.colors, variant, enabled, pressed),
+      ),
+    );
+
+    if (reason == null) return _fillsWidth ? _fullWidth(button) : button;
+
+    final reasonText = ExcludeSemantics(
+      // Already read as the button's hint.
+      child: Padding(
+        padding: _fillsWidth
+            ? EdgeInsets.zero
+            : const EdgeInsets.symmetric(horizontal: HikaSpacing.lg),
+        child: Text(
+          reason,
+          textAlign: _fillsWidth ? TextAlign.center : TextAlign.start,
+          style: context.textStyles.caption.copyWith(
+            color: context.colors.textSecondary,
+          ),
+        ),
+      ),
+    );
+
+    return Column(
+      mainAxisSize: MainAxisSize.min,
+      crossAxisAlignment: _fillsWidth
+          ? CrossAxisAlignment.stretch
+          : CrossAxisAlignment.start,
+      children: [
+        button,
+        const SizedBox(height: _gap),
+        reasonText,
+      ],
+    );
+  }
+
+  Widget _fullWidth(Widget child) =>
+      SizedBox(width: double.infinity, child: child);
+}
+
+class _ButtonBody extends StatelessWidget {
+  const _ButtonBody({
+    required this.label,
+    required this.icon,
+    required this.height,
+    required this.style,
+  });
+
+  final String label;
+  final HikaIcons? icon;
+  final double height;
+  final _ButtonStyle style;
+
+  @override
+  Widget build(BuildContext context) {
+    final icon = this.icon;
+    return Container(
+      // minHeight, not height: a long label at a large font scale wraps instead of overflowing.
+      constraints: BoxConstraints(minHeight: height),
+      padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.lg),
+      decoration: ShapeDecoration(
+        color: style.background,
+        shape: StadiumBorder(
+          side: style.border == null
+              ? BorderSide.none
+              : BorderSide(color: style.border!),
+        ),
+      ),
+      child: Row(
+        mainAxisSize: MainAxisSize.min,
+        mainAxisAlignment: MainAxisAlignment.center,
+        children: [
+          if (icon != null) ...[
+            HikaIcon(icon, size: HikaButton._iconSize, color: style.foreground),
+            const SizedBox(width: HikaButton._gap),
+          ],
+          Flexible(
+            child: Text(
+              label,
+              textAlign: TextAlign.center,
+              style: context.textStyles.bodyStrong.copyWith(
+                fontWeight: FontWeight.w600,
+                color: style.foreground,
+              ),
+            ),
+          ),
+        ],
+      ),
+    );
+  }
+}
+
+/// Colors for one variant in one state (table in `04-buttons_inputs.md`).
+class _ButtonStyle {
+  const _ButtonStyle({
+    required this.background,
+    required this.foreground,
+    this.border,
+  });
+
+  factory _ButtonStyle.of(
+    HikaColors c,
+    HikaButtonVariant variant,
+    bool enabled,
+    bool pressed,
+  ) {
+    return switch (variant) {
+      HikaButtonVariant.primary when !enabled => _ButtonStyle(
+        background: c.surfaceMuted,
+        foreground: c.textDisabled,
+      ),
+      HikaButtonVariant.primary => _ButtonStyle(
+        background: pressed ? c.primaryPressed : c.primary,
+        foreground: c.onPrimary,
+      ),
+      HikaButtonVariant.secondary when !enabled => _ButtonStyle(
+        background: c.surface,
+        foreground: c.textDisabled,
+        border: c.border,
+      ),
+      HikaButtonVariant.secondary => _ButtonStyle(
+        background: pressed ? c.surfaceMuted : c.surface,
+        foreground: c.textPrimary,
+        border: c.borderStrong,
+      ),
+      HikaButtonVariant.text when !enabled => _ButtonStyle(
+        background: Colors.transparent,
+        foreground: c.textDisabled,
+      ),
+      HikaButtonVariant.text => _ButtonStyle(
+        background: pressed ? c.primaryTint : Colors.transparent,
+        foreground: c.primaryDeep,
+      ),
+      HikaButtonVariant.danger when !enabled => _ButtonStyle(
+        background: Colors.transparent,
+        foreground: c.textDisabled,
+      ),
+      HikaButtonVariant.danger => _ButtonStyle(
+        background: pressed ? c.errorBg : Colors.transparent,
+        foreground: c.errorFg,
+      ),
+    };
+  }
+
+  final Color background;
+  final Color foreground;
+  final Color? border;
+}
diff --git a/test/core/dev/design_gallery/design_gallery_page_test.dart b/test/core/dev/design_gallery/design_gallery_page_test.dart
index 1094fb7..a579eb4 100644
--- a/test/core/dev/design_gallery/design_gallery_page_test.dart
+++ b/test/core/dev/design_gallery/design_gallery_page_test.dart
@@ -14,6 +14,7 @@ void main() {
       'Icons',
       'Illustrations',
       'Logo',
+      'Buttons',
     ];
 
     // Smallest and largest supported widths, at the largest supported font scale.
diff --git a/test/core/widgets/hika_button_test.dart b/test/core/widgets/hika_button_test.dart
new file mode 100644
index 0000000..a6cc796
--- /dev/null
+++ b/test/core/widgets/hika_button_test.dart
@@ -0,0 +1,299 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_button.dart';
+import 'package:hika_app/core/widgets/hika_icon.dart';
+
+void main() {
+  const colors = HikaColors.light;
+  const label = 'تأكيد الطلب';
+  const reason = 'لم يتم اختيار المنطقة';
+  const width = 300.0;
+
+  void noop() {}
+
+  Future<void> pump(WidgetTester tester, HikaButton button) =>
+      tester.pumpWidget(
+        MaterialApp(
+          theme: HikaTheme.light(),
+          home: Directionality(
+            textDirection: TextDirection.rtl,
+            child: Center(
+              child: SizedBox(
+                width: width,
+                child: Column(
+                  mainAxisSize: MainAxisSize.min,
+                  crossAxisAlignment: CrossAxisAlignment.start,
+                  children: [button],
+                ),
+              ),
+            ),
+          ),
+        ),
+      );
+
+  Finder body() => find.descendant(
+    of: find.byType(HikaButton),
+    matching: find.byType(Container),
+  );
+
+  ShapeDecoration decoration(WidgetTester tester) =>
+      tester.widget<Container>(body()).decoration! as ShapeDecoration;
+
+  Color? labelColor(WidgetTester tester) =>
+      tester.widget<Text>(find.text(label)).style!.color;
+
+  BorderSide side(WidgetTester tester) =>
+      (decoration(tester).shape as StadiumBorder).side;
+
+  group('HikaButton', () {
+    testWidgets('should be 52 high when size is large', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaButton.primary(
+          label: label,
+          size: HikaButtonSize.large,
+          onPressed: noop,
+        ),
+      );
+
+      // Assert
+      expect(tester.getSize(body()).height, 52);
+    });
+
+    testWidgets('should be 48 high when size is medium', (tester) async {
+      // Arrange + Act
+      await pump(tester, HikaButton.primary(label: label, onPressed: noop));
+
+      // Assert
+      expect(tester.getSize(body()).height, 48);
+    });
+
+    testWidgets('should use primary colors when variant is primary', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, HikaButton.primary(label: label, onPressed: noop));
+
+      // Assert
+      expect(
+        (decoration(tester).color, labelColor(tester)),
+        (colors.primary, colors.onPrimary),
+      );
+    });
+
+    testWidgets(
+      'should use surface and strong border when variant is secondary',
+      (tester) async {
+        // Arrange + Act
+        await pump(tester, HikaButton.secondary(label: label, onPressed: noop));
+
+        // Assert
+        expect(
+          (decoration(tester).color, side(tester).color, labelColor(tester)),
+          (colors.surface, colors.borderStrong, colors.textPrimary),
+        );
+      },
+    );
+
+    testWidgets(
+      'should use primaryDeep text on no background when variant is text',
+      (tester) async {
+        // Arrange + Act
+        await pump(tester, HikaButton.text(label: label, onPressed: noop));
+
+        // Assert
+        expect(
+          (decoration(tester).color, labelColor(tester)),
+          (Colors.transparent, colors.primaryDeep),
+        );
+      },
+    );
+
+    testWidgets(
+      'should use error text on no background when variant is danger',
+      (tester) async {
+        // Arrange + Act
+        await pump(tester, HikaButton.danger(label: label, onPressed: noop));
+
+        // Assert
+        expect(
+          (decoration(tester).color, labelColor(tester)),
+          (Colors.transparent, colors.errorFg),
+        );
+      },
+    );
+
+    testWidgets('should use pressed background when pointer is down', (
+      tester,
+    ) async {
+      // Arrange
+      await pump(tester, HikaButton.primary(label: label, onPressed: noop));
+
+      // Act
+      await tester.startGesture(tester.getCenter(body()));
+      await tester.pump();
+
+      // Assert
+      expect(decoration(tester).color, colors.primaryPressed);
+    });
+
+    testWidgets('should use tint background when text variant is pressed', (
+      tester,
+    ) async {
+      // Arrange
+      await pump(tester, HikaButton.text(label: label, onPressed: noop));
+
+      // Act
+      await tester.startGesture(tester.getCenter(body()));
+      await tester.pump();
+
+      // Assert
+      expect(decoration(tester).color, colors.primaryTint);
+    });
+
+    testWidgets('should use disabled colors when onPressed is null', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const HikaButton.primary(label: label, onPressed: null),
+      );
+
+      // Assert
+      expect(
+        (decoration(tester).color, labelColor(tester)),
+        (colors.surfaceMuted, colors.textDisabled),
+      );
+    });
+
+    testWidgets('should use the light border when secondary is disabled', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const HikaButton.secondary(label: label, onPressed: null),
+      );
+
+      // Assert
+      expect(side(tester).color, colors.border);
+    });
+
+    testWidgets(
+      'should show reason under the button when disabled with a reason',
+      (tester) async {
+        // Arrange + Act
+        await pump(
+          tester,
+          const HikaButton.primary(
+            label: label,
+            onPressed: null,
+            disabledReason: reason,
+          ),
+        );
+
+        // Assert
+        expect(
+          tester.getTopLeft(find.text(reason)).dy,
+          greaterThanOrEqualTo(tester.getBottomLeft(body()).dy),
+        );
+      },
+    );
+
+    testWidgets('should hide reason when button is enabled', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaButton.primary(
+          label: label,
+          onPressed: noop,
+          disabledReason: reason,
+        ),
+      );
+
+      // Assert
+      expect(find.text(reason), findsNothing);
+    });
+
+    testWidgets('should read reason once as the button hint when disabled', (
+      tester,
+    ) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pump(
+        tester,
+        const HikaButton.primary(
+          label: label,
+          onPressed: null,
+          disabledReason: reason,
+        ),
+      );
+
+      // Assert
+      expect(find.bySemanticsLabel(reason), findsNothing);
+      expect(
+        tester.getSemantics(find.text(label)),
+        matchesSemantics(
+          label: label,
+          hint: reason,
+          isButton: true,
+          hasEnabledState: true,
+        ),
+      );
+      semantics.dispose();
+    });
+
+    testWidgets('should fill the width when variant is primary', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, HikaButton.primary(label: label, onPressed: noop));
+
+      // Assert
+      expect(tester.getSize(body()).width, width);
+    });
+
+    testWidgets('should hug content when variant is text', (tester) async {
+      // Arrange + Act
+      await pump(tester, HikaButton.text(label: label, onPressed: noop));
+
+      // Assert
+      expect(tester.getSize(body()).width, lessThan(width));
+    });
+
+    testWidgets('should show leading icon when danger has an icon', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaButton.danger(label: label, icon: HikaIcons.trash, onPressed: noop),
+      );
+
+      // Assert
+      final icon = tester.widget<HikaIcon>(find.byType(HikaIcon));
+      expect((icon.icon, icon.color), (HikaIcons.trash, colors.errorFg));
+    });
+
+    testWidgets('should call onPressed when tapped', (tester) async {
+      // Arrange
+      var taps = 0;
+      await pump(
+        tester,
+        HikaButton.primary(label: label, onPressed: () => taps++),
+      );
+
+      // Act
+      await tester.tap(find.byType(HikaButton));
+
+      // Assert
+      expect(taps, 1);
+    });
+  });
+}
````
