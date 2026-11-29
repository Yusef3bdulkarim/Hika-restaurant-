# design_system-05-09 — HikaSwitch + HikaSwitchRow

## Problem
- Settings and checkout («استخدام الرصيد») need an on / off switch in our colors, and a row where the whole line toggles.

## Assumptions
- Off thumb stays 16 (Material 3), design 20: accepted in decision 1, check on device.
- Disabled + on is not in the design → muted track like disabled off.
- Press overlay (the soft circle) left at Material default: design says nothing.
- The row has no press color / scale (design shows none) → plain `GestureDetector`, not `HikaPressable`.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Material `Switch` + `WidgetStateProperty` colors | Custom switch (~70 lines) | Decision 1 (a): drag, toggled semantics, 48 touch, animation for free | Off thumb 16, pressed 28, no reduced-motion |
| `HikaSwitch.positive` named ctor (private flag) | `Color` param / bool param | Green is allowed only for balance; a named ctor makes that a visible choice | Row needs `positive` bool to pick the ctor |
| Row = `MergeSemantics` + `GestureDetector(excludeFromSemantics)` | `HikaPressable` / `SwitchListTile` | `HikaPressable` adds «button» semantics (wrong for a switch); `SwitchListTile` brings ListTile paddings and InkWell | Own small row |
| Styles inside the widget | `SwitchTheme` in `hika_theme.dart` | Same as 04 (styles stay in the widget); plan says don't touch the theme | A raw `Switch` elsewhere won't get our look |
| Test colors via `resolve(states)` | Golden test | Fast, exact, no image files | Proves the config, not the pixels (Material draws it) |

## Thinking steps
1. Read both design pages: 4 switch states, row with balance texts, green only for money.
2. Read the SDK `Switch` (3.47): `trackOutlineWidth`, `thumbColor`, M3 thumb radii 8 / 12 / 14.
3. Map each state to a color in 3 `resolveWith`s.
4. Row: tap anywhere, one semantics node; the switch keeps its own tap (gesture arena → called once).
5. Gallery, tests (Material ancestor needed → `Scaffold`), 11 mutations: 1 survived → added a test.

## Files
- `lib/core/widgets/hika_switch.dart` — `HikaSwitch` (+ `.positive`) and `HikaSwitchRow`.
- `lib/core/dev/design_gallery/selection_sections.dart` — section renamed `Segmented and switch`, 3 switch rows (tappable).
- `test/core/dev/design_gallery/design_gallery_page_test.dart` — title renamed.
- `test/core/widgets/hika_switch_test.dart` — 12 widget tests.

## Principles & patterns
- **Wrap, don't fork** — theme a Material widget instead of rewriting it, when its behavior is the hard part.
- **`WidgetStateProperty`** — one function per property, picks a color by state set.
- **Gesture arena** — inner `Switch` wins taps on itself, outer detector gets the rest → no double toggle.
- **Named constructor as intent** — `.positive` says «money» at the call site.

## Tests
- `HikaSwitch`: primary on, positive on, 1.5 `borderStrong` off, disabled outline + thumb.
- `HikaSwitchRow`: toggles from the title, toggles **once** from the switch itself, not when `onChanged` is null.
- Subtitle: `positiveDeep` when positive + on; `textSecondary` when positive + off and when not positive + on (added after a surviving mutation).
- `should be at least 56 high`, `should expose toggled semantics with title`.
- Not tested: the thumb pixel size (fixed by Material; manual check).

## Quiz
1. Why didn't we use `HikaPressable` for the switch row?
2. Tapping the switch inside the row: why is `onChanged` called once, not twice?
3. What does `WidgetStateProperty.resolveWith` give us over a single `Color`?
4. Why did the tests need a `Scaffold`?
5. What would we change (and what not) if the 16 px thumb fails the manual check?

## Diff
````diff
diff --git a/lib/core/dev/design_gallery/selection_sections.dart b/lib/core/dev/design_gallery/selection_sections.dart
index 161f10d..ac1a009 100644
--- a/lib/core/dev/design_gallery/selection_sections.dart
+++ b/lib/core/dev/design_gallery/selection_sections.dart
@@ -6,6 +6,7 @@ import '../../widgets/hika_choice_chip.dart';
 import '../../widgets/hika_icon.dart';
 import '../../widgets/hika_radio_card.dart';
 import '../../widgets/hika_segmented.dart';
+import '../../widgets/hika_switch.dart';
 import '../../widgets/hika_toggle_chip.dart';
 import '../../widgets/qty_stepper.dart';
 import 'gallery_section.dart';
@@ -196,7 +197,8 @@ class QuantitySection extends StatelessWidget {
 }
 
 /// Segmented: delivery / pickup with icons, and 3 text options.
-/// Tappable (local state) so the thumb slide can be checked by hand.
+/// Switch rows: balance (positive, subtitle changes), primary, disabled.
+/// Tappable (local state) so the thumb slides can be checked by hand.
 class SegmentedSection extends StatefulWidget {
   const SegmentedSection({super.key});
 
@@ -207,11 +209,13 @@ class SegmentedSection extends StatefulWidget {
 class _SegmentedSectionState extends State<SegmentedSection> {
   var _method = 'delivery';
   var _period = 1;
+  var _useBalance = true;
+  var _offers = true;
 
   @override
   Widget build(BuildContext context) {
     return GallerySection(
-      title: 'Segmented',
+      title: 'Segmented and switch',
       child: Column(
         crossAxisAlignment: CrossAxisAlignment.stretch,
         spacing: HikaSpacing.md,
@@ -241,6 +245,26 @@ class _SegmentedSectionState extends State<SegmentedSection> {
             selected: _period,
             onChanged: (value) => setState(() => _period = value),
           ),
+          HikaSwitchRow(
+            title: 'استخدام الرصيد',
+            subtitle: _useBalance
+                ? 'سيُخصم 17 ج.م من الإجمالي'
+                : 'رصيدك 17 ج.م',
+            value: _useBalance,
+            positive: true,
+            onChanged: (value) => setState(() => _useBalance = value),
+          ),
+          HikaSwitchRow(
+            title: 'إشعارات العروض',
+            value: _offers,
+            onChanged: (value) => setState(() => _offers = value),
+          ),
+          const HikaSwitchRow(
+            title: 'استخدام الرصيد',
+            subtitle: 'يُستخدم الرصيد بدءاً من 15 ج.م، ورصيدك 12 ج.م',
+            value: false,
+            onChanged: null,
+          ),
         ],
       ),
     );
diff --git a/lib/core/widgets/hika_switch.dart b/lib/core/widgets/hika_switch.dart
new file mode 100644
index 0000000..4af8691
--- /dev/null
+++ b/lib/core/widgets/hika_switch.dart
@@ -0,0 +1,139 @@
+import 'package:flutter/material.dart';
+
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+
+/// On / off switch (design `M1-Selections`, `HO-C-Controls`), a themed
+/// Material [Switch] (decision 1 in `05-selections.md`).
+///
+/// On = `primary` track, or `positive` with [HikaSwitch.positive] (balance
+/// only: money). Off = `surfaceMuted` track with a 1.5 `borderStrong` outline.
+/// A null [onChanged] disables it. Material 3 keeps the off thumb at 16
+/// (design 20); accepted in decision 1.
+class HikaSwitch extends StatelessWidget {
+  const HikaSwitch({required this.value, required this.onChanged, super.key})
+    : _positive = false;
+
+  /// Green when on: only for using the wallet balance.
+  const HikaSwitch.positive({
+    required this.value,
+    required this.onChanged,
+    super.key,
+  }) : _positive = true;
+
+  final bool value;
+  final ValueChanged<bool>? onChanged;
+  final bool _positive;
+
+  static const _outlineWidth = 1.5;
+
+  @override
+  Widget build(BuildContext context) {
+    final c = context.colors;
+    final onColor = _positive ? c.positive : c.primary;
+
+    return Switch(
+      value: value,
+      onChanged: onChanged,
+      thumbColor: WidgetStateProperty.resolveWith((states) {
+        if (states.contains(WidgetState.selected)) return c.onPrimary;
+        if (states.contains(WidgetState.disabled)) return c.borderStrong;
+        return c.textSecondary;
+      }),
+      trackColor: WidgetStateProperty.resolveWith((states) {
+        // Disabled + on is not in the design: muted like disabled off.
+        if (states.contains(WidgetState.disabled)) return c.surfaceMuted;
+        if (states.contains(WidgetState.selected)) return onColor;
+        return c.surfaceMuted;
+      }),
+      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
+        if (states.contains(WidgetState.disabled)) return c.border;
+        if (states.contains(WidgetState.selected)) return Colors.transparent;
+        return c.borderStrong;
+      }),
+      trackOutlineWidth: const WidgetStatePropertyAll(_outlineWidth),
+    );
+  }
+}
+
+/// A settings-style row: title, optional subtitle, switch on the end.
+///
+/// The whole row toggles. Title, subtitle and the switch are read as one
+/// toggle node. With [positive] on, the subtitle turns `positiveDeep`
+/// («سيُخصم 17 ج.م من الإجمالي»). A null [onChanged] disables the row.
+class HikaSwitchRow extends StatelessWidget {
+  const HikaSwitchRow({
+    required this.title,
+    required this.value,
+    required this.onChanged,
+    this.subtitle,
+    this.positive = false,
+    super.key,
+  });
+
+  final String title;
+
+  /// Already formatted by the caller (balance texts come from E7).
+  final String? subtitle;
+  final bool value;
+  final ValueChanged<bool>? onChanged;
+
+  /// Uses [HikaSwitch.positive]: only for the wallet balance.
+  final bool positive;
+
+  static const _minHeight = 56.0;
+
+  @override
+  Widget build(BuildContext context) {
+    final c = context.colors;
+    final t = context.textStyles;
+    final onChanged = this.onChanged;
+    final subtitle = this.subtitle;
+
+    return MergeSemantics(
+      child: GestureDetector(
+        // The switch below brings the tap action and toggled state.
+        excludeFromSemantics: true,
+        behavior: HitTestBehavior.opaque,
+        onTap: onChanged == null ? null : () => onChanged(!value),
+        child: ConstrainedBox(
+          constraints: const BoxConstraints(minHeight: _minHeight),
+          child: Row(
+            spacing: HikaSpacing.md,
+            children: [
+              Expanded(
+                child: Column(
+                  mainAxisSize: MainAxisSize.min,
+                  crossAxisAlignment: CrossAxisAlignment.start,
+                  children: [
+                    Text(
+                      title,
+                      style: t.bodyStrong.copyWith(
+                        color: onChanged == null
+                            ? c.textDisabled
+                            : c.textPrimary,
+                      ),
+                    ),
+                    if (subtitle != null)
+                      Text(
+                        subtitle,
+                        style: t.caption.copyWith(
+                          color: positive && value
+                              ? c.positiveDeep
+                              : c.textSecondary,
+                        ),
+                      ),
+                  ],
+                ),
+              ),
+              if (positive)
+                HikaSwitch.positive(value: value, onChanged: onChanged)
+              else
+                HikaSwitch(value: value, onChanged: onChanged),
+            ],
+          ),
+        ),
+      ),
+    );
+  }
+}
diff --git a/test/core/dev/design_gallery/design_gallery_page_test.dart b/test/core/dev/design_gallery/design_gallery_page_test.dart
index 803973f..ca2d386 100644
--- a/test/core/dev/design_gallery/design_gallery_page_test.dart
+++ b/test/core/dev/design_gallery/design_gallery_page_test.dart
@@ -20,7 +20,7 @@ void main() {
       'Chips',
       'Checks',
       'Quantity',
-      'Segmented',
+      'Segmented and switch',
     ];
 
     // Smallest and largest supported widths, at the largest supported font scale.
diff --git a/test/core/widgets/hika_switch_test.dart b/test/core/widgets/hika_switch_test.dart
new file mode 100644
index 0000000..d764fc5
--- /dev/null
+++ b/test/core/widgets/hika_switch_test.dart
@@ -0,0 +1,244 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_switch.dart';
+
+void main() {
+  const colors = HikaColors.light;
+  const title = 'استخدام الرصيد';
+  const subtitle = 'سيُخصم 17 ج.م من الإجمالي';
+
+  const on = {WidgetState.selected};
+  const off = <WidgetState>{};
+  const disabledOff = {WidgetState.disabled};
+
+  void noop(bool _) {}
+
+  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
+    MaterialApp(
+      theme: HikaTheme.light(),
+      // Material Switch needs a Material ancestor (screens have a Scaffold).
+      home: Scaffold(
+        body: Directionality(
+          textDirection: TextDirection.rtl,
+          child: Center(child: SizedBox(width: 320, child: child)),
+        ),
+      ),
+    ),
+  );
+
+  Switch material(WidgetTester tester) =>
+      tester.widget<Switch>(find.byType(Switch));
+
+  group('HikaSwitch', () {
+    testWidgets('should use primary track when on', (tester) async {
+      // Arrange + Act
+      await pump(tester, HikaSwitch(value: true, onChanged: noop));
+
+      // Assert
+      final s = material(tester);
+      expect(s.trackColor!.resolve(on), colors.primary);
+      expect(s.thumbColor!.resolve(on), colors.onPrimary);
+    });
+
+    testWidgets('should use positive track when positive and on', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, HikaSwitch.positive(value: true, onChanged: noop));
+
+      // Assert
+      expect(material(tester).trackColor!.resolve(on), colors.positive);
+    });
+
+    testWidgets('should use 1.5 borderStrong outline when off', (tester) async {
+      // Arrange + Act
+      await pump(tester, HikaSwitch(value: false, onChanged: noop));
+
+      // Assert
+      final s = material(tester);
+      expect(s.trackColor!.resolve(off), colors.surfaceMuted);
+      expect(s.trackOutlineColor!.resolve(off), colors.borderStrong);
+      expect(s.trackOutlineWidth!.resolve(off), 1.5);
+      expect(s.thumbColor!.resolve(off), colors.textSecondary);
+    });
+
+    testWidgets(
+      'should use border outline and borderStrong thumb when disabled',
+      (tester) async {
+        // Arrange + Act
+        await pump(tester, const HikaSwitch(value: false, onChanged: null));
+
+        // Assert
+        final s = material(tester);
+        expect(s.trackOutlineColor!.resolve(disabledOff), colors.border);
+        expect(s.thumbColor!.resolve(disabledOff), colors.borderStrong);
+      },
+    );
+  });
+
+  group('HikaSwitchRow', () {
+    testWidgets('should toggle when the row is tapped anywhere', (
+      tester,
+    ) async {
+      // Arrange
+      final values = <bool>[];
+      await pump(
+        tester,
+        HikaSwitchRow(title: title, value: false, onChanged: values.add),
+      );
+
+      // Act: the title, away from the switch.
+      await tester.tap(find.text(title));
+
+      // Assert
+      expect(values, [true]);
+    });
+
+    testWidgets('should toggle once when the switch itself is tapped', (
+      tester,
+    ) async {
+      // Arrange
+      final values = <bool>[];
+      await pump(
+        tester,
+        HikaSwitchRow(title: title, value: true, onChanged: values.add),
+      );
+
+      // Act
+      await tester.tap(find.byType(Switch));
+
+      // Assert
+      expect(values, [false]);
+    });
+
+    testWidgets('should not toggle when onChanged is null', (tester) async {
+      // Arrange
+      await pump(
+        tester,
+        const HikaSwitchRow(title: title, value: false, onChanged: null),
+      );
+
+      // Act
+      await tester.tap(find.text(title));
+
+      // Assert
+      expect(material(tester).onChanged, isNull);
+      expect(
+        tester.widget<Text>(find.text(title)).style!.color,
+        colors.textDisabled,
+      );
+    });
+
+    testWidgets('should color subtitle positiveDeep when positive and on', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaSwitchRow(
+          title: title,
+          subtitle: subtitle,
+          value: true,
+          positive: true,
+          onChanged: noop,
+        ),
+      );
+
+      // Assert
+      expect(
+        tester.widget<Text>(find.text(subtitle)).style!.color,
+        colors.positiveDeep,
+      );
+      expect(material(tester).trackColor!.resolve(on), colors.positive);
+    });
+
+    testWidgets('should color subtitle textSecondary when positive and off', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaSwitchRow(
+          title: title,
+          subtitle: subtitle,
+          value: false,
+          positive: true,
+          onChanged: noop,
+        ),
+      );
+
+      // Assert
+      expect(
+        tester.widget<Text>(find.text(subtitle)).style!.color,
+        colors.textSecondary,
+      );
+    });
+
+    testWidgets(
+      'should color subtitle textSecondary when not positive and on',
+      (tester) async {
+        // Arrange + Act
+        await pump(
+          tester,
+          HikaSwitchRow(
+            title: title,
+            subtitle: subtitle,
+            value: true,
+            onChanged: noop,
+          ),
+        );
+
+        // Assert
+        expect(
+          tester.widget<Text>(find.text(subtitle)).style!.color,
+          colors.textSecondary,
+        );
+      },
+    );
+
+    testWidgets('should be at least 56 high', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaSwitchRow(title: title, value: false, onChanged: noop),
+      );
+
+      // Assert
+      expect(tester.getSize(find.byType(HikaSwitchRow)).height, 56);
+    });
+
+    testWidgets('should expose toggled semantics with title', (tester) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pump(
+        tester,
+        HikaSwitchRow(
+          title: title,
+          subtitle: subtitle,
+          value: true,
+          onChanged: noop,
+        ),
+      );
+
+      // Assert: one node for the whole row.
+      expect(
+        tester.getSemantics(find.text(title)),
+        isSemantics(
+          label: '$title\n$subtitle',
+          hasToggledState: true,
+          isToggled: true,
+          hasEnabledState: true,
+          isEnabled: true,
+          hasTapAction: true,
+          isFocusable: true,
+          hasFocusAction: true,
+        ),
+      );
+      semantics.dispose();
+    });
+  });
+}
````
