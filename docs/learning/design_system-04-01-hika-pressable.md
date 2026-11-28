# design_system-04-01 — HikaPressable

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Buttons, icon buttons, chips and steppers all need the same press look: scale 97 % + a pressed color, and no scale under reduced motion.
- One widget owns this so it isn't copied 5 times.

## Assumptions
- Disabled = `onTap == null`, the same convention as Flutter's own buttons.
- When a `semanticLabel` is given, it **replaces** the child's semantics. The loading button (03) and icon buttons (04) need this, so a screen reader doesn't read the label twice or read an icon.
- No haptics (the design doesn't ask for them).

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Custom widget, not Material buttons (decision 1 = c) | `FilledButton` + `ButtonStyle` | The design has no ripple, plus a scale and a fixed-width loading state | No free keyboard focus ring (mobile only, accepted) |
| `builder(context, pressed)` | `child` + a pressed color param | Each caller picks its own pressed colors (bg, border, icon) | The caller writes a small closure |
| `GestureDetector` with tap down / up / cancel | `Listener` (raw pointers) | Cancel already fires on drag-away or scroll | none here |
| `AnimatedScale` over `HikaMotion.fast` | an `AnimationController` | Implicit animation, nothing to dispose | Less control over the curve (not needed) |
| Reset `_pressed` in `didUpdateWidget` when disabled | ignore it | If loading starts on tap, the gesture is dropped without an up, so the button would stay "pressed" | none |
| Tap action on `Semantics`, `excludeFromSemantics` on the detector | keep the detector's action | `excludeSemantics: true` would also drop the detector's tap → TalkBack can't press | none |
| `MediaQuery.disableAnimationsOf` (strict) | `maybeDisableAnimationsOf ?? false` | No silent default: a missing `MediaQuery` is a bug | Tests must wrap in `MediaQuery` |

## Thinking steps
1. List what every tap target shares: the pressed flag, the scale, disabled, semantics.
2. Leave out what differs (colors, size, loading) → that's the builder's job.
3. Look for state bugs: pressed stuck after disable → `didUpdateWidget`.
4. Check accessibility: button role, enabled state, tap action even with a custom label.

## Files
- `lib/core/widgets/hika_pressable.dart` — the shared press behavior.
- `test/core/widgets/hika_pressable_test.dart` — 10 widget tests.

## Principles & patterns
- **Builder pattern (render callback)** — the pressed state is passed to the caller's builder. Overkill when only one look exists: then a plain `child` is enough.
- **Composition over inheritance** — `HikaButton` will *contain* a `HikaPressable`, not extend it.
- **Local UI state with `setState`** — the pressed flag is visual only, so no Bloc.

## Tests
- `should call onTap when tapped` — the basic contract.
- `should not report pressed when onTap is null` — a disabled button shows no press feedback.
- `should pass pressed true / false …` — colors follow the pointer down / up.
- `should scale to pressedScale when pressed` / `should not scale when animations are disabled` — the motion rule and reduced motion.
- `should reset pressed when onTap becomes null while pressed` — the stuck-pressed bug.
- `should expose an enabled / disabled button …` — screen readers know the role and the state.
- `should replace child semantics when semanticLabel is given` — the custom label wins, and tap still works.
- Every key test was checked by mutation (5 mutations, each one failed a test).
- Not tested: the 120 ms duration (a constant, not behavior).

## Quiz
1. Why does `onTap == null` disable the widget, instead of a separate `enabled` bool?
2. What goes wrong without `didUpdateWidget` when a button turns into loading on tap?
3. Why did we move the tap action from `GestureDetector` to `Semantics`?
4. When would a plain `child` be better than `builder(context, pressed)`?
5. Why `disableAnimationsOf` and not `maybeDisableAnimationsOf(...) ?? false`?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Same as the task commit (e65dd06). -->

````diff
diff --git a/lib/core/widgets/hika_pressable.dart b/lib/core/widgets/hika_pressable.dart
new file mode 100644
index 0000000..dcf1c96
--- /dev/null
+++ b/lib/core/widgets/hika_pressable.dart
@@ -0,0 +1,78 @@
+import 'package:flutter/widgets.dart';
+
+import '../theme/hika_motion.dart';
+
+/// Shared press behavior for custom tap targets (buttons, icon buttons, chips).
+///
+/// While the pointer is down, [builder] gets `pressed: true` (to switch colors)
+/// and the child scales to [HikaMotion.pressedScale] over [HikaMotion.fast].
+/// With reduced motion on, only the colors change.
+///
+/// A null [onTap] means disabled: no taps, and `enabled: false` for screen readers.
+/// When [semanticLabel] is given, it replaces the child's own semantics.
+class HikaPressable extends StatefulWidget {
+  const HikaPressable({
+    required this.onTap,
+    required this.builder,
+    this.semanticLabel,
+    this.semanticHint,
+    super.key,
+  });
+
+  final VoidCallback? onTap;
+  final Widget Function(BuildContext context, bool pressed) builder;
+  final String? semanticLabel;
+  final String? semanticHint;
+
+  @override
+  State<HikaPressable> createState() => _HikaPressableState();
+}
+
+class _HikaPressableState extends State<HikaPressable> {
+  bool _pressed = false;
+
+  @override
+  void didUpdateWidget(HikaPressable oldWidget) {
+    super.didUpdateWidget(oldWidget);
+    // Disabled mid-press (e.g. loading starts): the gesture is dropped
+    // without an up or cancel, so clear the pressed look here.
+    if (widget.onTap == null) _pressed = false;
+  }
+
+  void _setPressed(bool value) {
+    if (_pressed != value) setState(() => _pressed = value);
+  }
+
+  @override
+  Widget build(BuildContext context) {
+    final enabled = widget.onTap != null;
+    final scale = _pressed && !MediaQuery.disableAnimationsOf(context)
+        ? HikaMotion.pressedScale
+        : 1.0;
+
+    return MergeSemantics(
+      child: Semantics(
+        button: true,
+        enabled: enabled,
+        label: widget.semanticLabel,
+        hint: widget.semanticHint,
+        excludeSemantics: widget.semanticLabel != null,
+        onTap: widget.onTap,
+        child: GestureDetector(
+          // The tap action comes from the Semantics above, so it survives excludeSemantics.
+          excludeFromSemantics: true,
+          behavior: HitTestBehavior.opaque,
+          onTap: widget.onTap,
+          onTapDown: enabled ? (_) => _setPressed(true) : null,
+          onTapUp: enabled ? (_) => _setPressed(false) : null,
+          onTapCancel: enabled ? () => _setPressed(false) : null,
+          child: AnimatedScale(
+            scale: scale,
+            duration: HikaMotion.fast,
+            child: widget.builder(context, _pressed),
+          ),
+        ),
+      ),
+    );
+  }
+}
diff --git a/test/core/widgets/hika_pressable_test.dart b/test/core/widgets/hika_pressable_test.dart
new file mode 100644
index 0000000..d23bf73
--- /dev/null
+++ b/test/core/widgets/hika_pressable_test.dart
@@ -0,0 +1,209 @@
+import 'package:flutter/material.dart';
+import 'package:flutter/semantics.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/theme/hika_motion.dart';
+import 'package:hika_app/core/widgets/hika_pressable.dart';
+
+void main() {
+  const boxKey = Key('box');
+
+  Widget app(HikaPressable pressable, {bool disableAnimations = false}) =>
+      MediaQuery(
+        data: MediaQueryData(disableAnimations: disableAnimations),
+        child: Directionality(
+          textDirection: TextDirection.rtl,
+          child: Center(child: pressable),
+        ),
+      );
+
+  HikaPressable pressable({
+    VoidCallback? onTap,
+    void Function(bool pressed)? onBuild,
+    String? semanticLabel,
+  }) => HikaPressable(
+    onTap: onTap,
+    semanticLabel: semanticLabel,
+    builder: (context, pressed) {
+      onBuild?.call(pressed);
+      return const SizedBox(
+        key: boxKey,
+        width: 100,
+        height: 48,
+        child: Text('تأكيد'),
+      );
+    },
+  );
+
+  double scaleOf(WidgetTester tester) =>
+      tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;
+
+  group('HikaPressable', () {
+    testWidgets('should call onTap when tapped', (tester) async {
+      // Arrange
+      var taps = 0;
+      await tester.pumpWidget(app(pressable(onTap: () => taps++)));
+
+      // Act
+      await tester.tap(find.byKey(boxKey));
+
+      // Assert
+      expect(taps, 1);
+    });
+
+    testWidgets('should not report pressed when onTap is null', (tester) async {
+      // Arrange
+      final pressedValues = <bool>[];
+      await tester.pumpWidget(app(pressable(onBuild: pressedValues.add)));
+
+      // Act
+      await tester.startGesture(tester.getCenter(find.byKey(boxKey)));
+      await tester.pump();
+
+      // Assert
+      expect(pressedValues, everyElement(isFalse));
+    });
+
+    testWidgets('should pass pressed true to builder when pointer is down', (
+      tester,
+    ) async {
+      // Arrange
+      var lastPressed = false;
+      await tester.pumpWidget(
+        app(pressable(onTap: () {}, onBuild: (p) => lastPressed = p)),
+      );
+
+      // Act
+      await tester.startGesture(tester.getCenter(find.byKey(boxKey)));
+      await tester.pump();
+
+      // Assert
+      expect(lastPressed, isTrue);
+    });
+
+    testWidgets('should pass pressed false to builder when pointer is up', (
+      tester,
+    ) async {
+      // Arrange
+      var lastPressed = true;
+      await tester.pumpWidget(
+        app(pressable(onTap: () {}, onBuild: (p) => lastPressed = p)),
+      );
+      final gesture = await tester.startGesture(
+        tester.getCenter(find.byKey(boxKey)),
+      );
+      await tester.pump();
+
+      // Act
+      await gesture.up();
+      await tester.pump();
+
+      // Assert
+      expect(lastPressed, isFalse);
+    });
+
+    testWidgets('should scale to pressedScale when pressed', (tester) async {
+      // Arrange
+      await tester.pumpWidget(app(pressable(onTap: () {})));
+
+      // Act
+      await tester.startGesture(tester.getCenter(find.byKey(boxKey)));
+      await tester.pump();
+
+      // Assert
+      expect(scaleOf(tester), HikaMotion.pressedScale);
+    });
+
+    testWidgets('should not scale when animations are disabled', (
+      tester,
+    ) async {
+      // Arrange
+      await tester.pumpWidget(
+        app(pressable(onTap: () {}), disableAnimations: true),
+      );
+
+      // Act
+      await tester.startGesture(tester.getCenter(find.byKey(boxKey)));
+      await tester.pump();
+
+      // Assert
+      expect(scaleOf(tester), 1.0);
+    });
+
+    testWidgets('should reset pressed when onTap becomes null while pressed', (
+      tester,
+    ) async {
+      // Arrange
+      var lastPressed = false;
+      await tester.pumpWidget(
+        app(pressable(onTap: () {}, onBuild: (p) => lastPressed = p)),
+      );
+      await tester.startGesture(tester.getCenter(find.byKey(boxKey)));
+      await tester.pump();
+
+      // Act
+      await tester.pumpWidget(app(pressable(onBuild: (p) => lastPressed = p)));
+
+      // Assert
+      expect(lastPressed, isFalse);
+    });
+
+    testWidgets(
+      'should expose an enabled button with tap action when onTap is set',
+      (tester) async {
+        // Arrange
+        final semantics = tester.ensureSemantics();
+
+        // Act
+        await tester.pumpWidget(app(pressable(onTap: () {})));
+
+        // Assert
+        expect(
+          tester.getSemantics(find.byType(HikaPressable)),
+          matchesSemantics(
+            label: 'تأكيد',
+            isButton: true,
+            hasEnabledState: true,
+            isEnabled: true,
+            hasTapAction: true,
+          ),
+        );
+        semantics.dispose();
+      },
+    );
+
+    testWidgets('should expose a disabled button when onTap is null', (
+      tester,
+    ) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await tester.pumpWidget(app(pressable()));
+
+      // Assert
+      expect(
+        tester.getSemantics(find.byType(HikaPressable)),
+        matchesSemantics(label: 'تأكيد', isButton: true, hasEnabledState: true),
+      );
+      semantics.dispose();
+    });
+
+    testWidgets('should replace child semantics when semanticLabel is given', (
+      tester,
+    ) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await tester.pumpWidget(
+        app(pressable(onTap: () {}, semanticLabel: 'رجوع')),
+      );
+
+      // Assert
+      final node = tester.getSemantics(find.byType(HikaPressable));
+      expect(node.label, 'رجوع');
+      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
+      semantics.dispose();
+    });
+  });
+}
````
