# design_system-07-10 — `HikaStamp` motion + haptic

## Problem
- Order confirmed / delivered need the "stamp on paper" moment (`HO-00-Decisions`, decision 3): 130 % −14° → 110 % → 96 % with a haptic → 100 % −8°, 450 ms; reduced motion = fade 200 ms

## Assumptions
- 3 even steps of 150 ms, linear inside each (plan: "weights from an even split"); exact feel tuned on a device
- Rotation reaches −8° at the hit (end of step 2) and holds, like `M1-Stamp` (turn ends at the hit). **Not covered by a test** (mutation survived): it is a feel detail, not a plan test
- Opacity 0 → 1 over step 1 (the stamp is "hidden" at start, plan test 1)
- Reduced motion: the 400 ms wait stays (it is for the page transition), then a fade; the haptic fires at 2/3 of the fade (same hit rule)
- `animate: false` = at rest at once and **no** haptic (no moment, nothing to feel)
- The reduced-motion setting is read once: changing it mid-moment does not replay or switch the stamp
- The spoken label is there from the first frame (`Semantics` sits above the fade)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| One controller over delay + motion, `Interval(400/850, 1)` | `Timer` / `Future.delayed` then `forward()` | nothing to cancel: dispose stops everything; no "forward on a disposed controller" | the controller runs 850 ms for a 450 ms motion |
| `TweenSequence` per property (scale, turn, fade) | one `Curve` + keyframe math by hand | reads like the keyframe list in `HO` | 3 static sequences |
| Haptic from a listener at `motion ≥ 2/3`, once (`_hit`) | a `Timer` at 700 ms | tied to the animation clock, so it follows any timing change | a listener on every tick (cheap) |
| `FadeTransition` for the fade + one `Transform` (rotate × scale) in `AnimatedBuilder` | `Opacity` animated in the builder | `FadeTransition` repaints without rebuilding; one `Transform` keeps 09's static test (one matrix) | the matrix is built by hand |
| Setup in `didChangeDependencies` (guarded) | `initState` | `MediaQuery` is not readable in `initState` | a guard so it runs once |
| `animate = true` default (plan) | default false | the stamp exists for the moment | 09 tests now settle before checking the rest state |
| Gallery replay = new keys | a public `replay()` | no API only the gallery needs | — |

## Thinking steps
1. Read `HO-00-Decisions` (keyframes, haptic, reduced motion) and `M1-Stamp` (400 ms delay, turn ends at the hit)
2. Pick the clock: one controller with the delay inside → no timers
3. Map keyframes to `TweenSequence`s; find the hit = 2/3 of the motion
4. Reduced motion: same controller, `base` run, fade only
5. Keep 09's faces untouched: the face code moves into the `State.build` as is
6. Tests drive time with `tester.pump(duration)`; haptics recorded from `SystemChannels.platform`
7. 11 mutations: 10 caught, 1 survived (see assumptions)

## Files
- `lib/core/widgets/hika_stamp.dart` — stateful, controller, keyframes, haptic, `animate`, `delay`
- `lib/core/dev/design_gallery/media_sections.dart` — `StampSection` stateful with a replay button
- `test/core/widgets/hika_stamp_test.dart` — 7 motion tests; 09 tests now pump to rest

## Principles & patterns
- **Animation clock owns the timing** — delay, motion and haptic all from one controller; overkill for a single fade
- **Explicit animation widgets** (`FadeTransition`, `AnimatedBuilder` with `child`) — the face is built once, only the transform changes per frame
- **Platform channel mock** — check a side effect (haptic) without a device

## Tests
- `should start at 130 percent and −14 degrees and be hidden` — first frame of the moment
- `should end at 100 percent and −8 degrees after 400 + 450 ms` — rest state on time
- `should fire one haptic at the hit` — none at 699 ms, one at 701 ms, still one after the end
- `should only fade over base when animations are disabled` — no turn / scale, half faded at 500 ms, full at 600 ms
- `should still fire the haptic when animations are disabled` — haptic is not motion
- `should show the end state at once when animate is false` — rest, no ticker, no haptic
- `should dispose the controller` — leaving mid moment throws nothing (an undisposed ticker would)
- Not tested: rotation settling at the hit (survived mutation); the feel on a device

## Quiz
1. Why put the 400 ms wait inside the controller instead of a `Timer`?
2. Why can the setup not live in `initState`?
3. At exactly 850 ms the value is 1, yet the animation still counts as running. Why?
4. Why is the haptic triggered from the animation value and not at a fixed time?
5. Why does `Semantics` sit above `FadeTransition`?

## Diff
````diff
diff --git a/lib/core/dev/design_gallery/media_sections.dart b/lib/core/dev/design_gallery/media_sections.dart
index 68461c4..5c74e6c 100644
--- a/lib/core/dev/design_gallery/media_sections.dart
+++ b/lib/core/dev/design_gallery/media_sections.dart
@@ -3,6 +3,7 @@ import 'package:flutter/material.dart';
 import '../../theme/hika_radii.dart';
 import '../../theme/hika_spacing.dart';
 import '../../widgets/category_circle.dart';
+import '../../widgets/hika_button.dart';
 import '../../widgets/hika_network_image.dart';
 import '../../widgets/hika_stamp.dart';
 import 'gallery_section.dart';
@@ -133,20 +134,41 @@ class _StateRow extends StatelessWidget {
   }
 }
 
-/// The two stamp faces (`M1-Stamp`), still.
-class StampSection extends StatelessWidget {
+/// The two stamp faces (`M1-Stamp`), stamped once on open; replay plays the
+/// moment again (new keys = new stamps).
+class StampSection extends StatefulWidget {
   const StampSection({super.key});
 
+  @override
+  State<StampSection> createState() => _StampSectionState();
+}
+
+class _StampSectionState extends State<StampSection> {
+  int _play = 0;
+
   @override
   Widget build(BuildContext context) {
-    return const GallerySection(
+    return GallerySection(
       title: 'Stamp',
-      child: Wrap(
+      child: Column(
+        crossAxisAlignment: CrossAxisAlignment.start,
         spacing: HikaSpacing.lg,
-        runSpacing: HikaSpacing.lg,
         children: [
-          HikaStamp.order(number: 1042),
-          HikaStamp.delivered(amount: 17),
+          Wrap(
+            spacing: HikaSpacing.lg,
+            runSpacing: HikaSpacing.lg,
+            children: [
+              HikaStamp.order(number: 1042, key: ValueKey(('order', _play))),
+              HikaStamp.delivered(
+                amount: 17,
+                key: ValueKey(('delivered', _play)),
+              ),
+            ],
+          ),
+          HikaButton.secondary(
+            label: 'إعادة الختم',
+            onPressed: () => setState(() => _play++),
+          ),
         ],
       ),
     );
diff --git a/lib/core/widgets/hika_stamp.dart b/lib/core/widgets/hika_stamp.dart
index 71abb52..c83fe8e 100644
--- a/lib/core/widgets/hika_stamp.dart
+++ b/lib/core/widgets/hika_stamp.dart
@@ -1,8 +1,10 @@
 import 'dart:math' as math;
 
 import 'package:flutter/material.dart';
+import 'package:flutter/services.dart';
 
 import '../l10n/generated/app_localizations.dart';
+import '../theme/hika_motion.dart';
 import '../theme/theme_context.dart';
 import '../utils/formatters.dart';
 import 'hika_icon.dart';
@@ -14,17 +16,25 @@ enum _StampKind { order, delivered }
 /// the order number or the added balance inside, 168, turned −8°, at 0.94
 /// opacity. Only on order confirmed and order delivered; anywhere else the
 /// app uses the plain [HikaLogo]. Screen readers hear one label.
-class HikaStamp extends StatelessWidget {
+///
+/// With [animate] it is stamped once on paper (`HO-00-Decisions`): after
+/// [delay], 130 % turned −14° → 110 % → 96 % (the hit, one haptic) → 100 %
+/// turned −8°, over `moment`. With reduced motion it only fades in over
+/// `base`; the haptic still fires.
+class HikaStamp extends StatefulWidget {
   /// Order confirmed: `primary` rings, the word logo and [number].
-  const HikaStamp.order({required int number, super.key})
+  const HikaStamp.order({required int number, this.animate = true, super.key})
     : _kind = _StampKind.order,
       _value = number;
 
   /// Order delivered: `positive` rings, a check and the [amount] added to
   /// the balance in `positiveDeep`.
-  const HikaStamp.delivered({required num amount, super.key})
-    : _kind = _StampKind.delivered,
-      _value = amount;
+  const HikaStamp.delivered({
+    required num amount,
+    this.animate = true,
+    super.key,
+  }) : _kind = _StampKind.delivered,
+       _value = amount;
 
   static const size = 168.0;
 
@@ -32,15 +42,96 @@ class HikaStamp extends StatelessWidget {
   static const angle = -8 * math.pi / 180;
   static const opacity = 0.94;
 
+  /// Wait before stamping, so the page transition ends first (`M1-Stamp`).
+  static const delay = Duration(milliseconds: 400);
+
+  /// False = shown at rest at once, no haptic.
+  final bool animate;
+
   final _StampKind _kind;
   final num _value;
 
+  @override
+  State<HikaStamp> createState() => _HikaStampState();
+}
+
+class _HikaStampState extends State<HikaStamp>
+    with SingleTickerProviderStateMixin {
+  static const _startAngle = -14 * math.pi / 180;
+
+  /// The hit: end of the 2nd of 3 even steps, inside the motion part.
+  static const _hitAt = 2 / 3;
+
+  // Keyframes over the motion part (linear inside each step).
+  static final _scale = TweenSequence<double>([
+    TweenSequenceItem(tween: Tween(begin: 1.3, end: 1.1), weight: 1),
+    TweenSequenceItem(tween: Tween(begin: 1.1, end: 0.96), weight: 1),
+    TweenSequenceItem(tween: Tween(begin: 0.96, end: 1), weight: 1),
+  ]);
+  static final _turn = TweenSequence<double>([
+    TweenSequenceItem(
+      tween: Tween(begin: _startAngle, end: HikaStamp.angle),
+      weight: 2,
+    ),
+    TweenSequenceItem(tween: ConstantTween(HikaStamp.angle), weight: 1),
+  ]);
+  static final _fadeIn = TweenSequence<double>([
+    TweenSequenceItem(tween: Tween(begin: 0, end: 1), weight: 1),
+    TweenSequenceItem(tween: ConstantTween(1), weight: 2),
+  ]);
+
+  late final AnimationController _controller = AnimationController(vsync: this);
+
+  /// The motion part of [_controller], after the delay.
+  late final CurvedAnimation _motion;
+
+  /// Reduced motion: a plain fade, the stamp already at rest.
+  late final Animation<double> _fade;
+  bool _reducedMotion = false;
+  bool _hit = false;
+
+  @override
+  void didChangeDependencies() {
+    super.didChangeDependencies();
+    // Set up once: a later change of the setting must not replay the stamp.
+    if (_controller.duration != null) return;
+    _reducedMotion = MediaQuery.disableAnimationsOf(context);
+    final run = _reducedMotion ? HikaMotion.base : HikaMotion.moment;
+    final total = HikaStamp.delay + run;
+    _controller.duration = total;
+    _motion = CurvedAnimation(
+      parent: _controller,
+      curve: Interval(HikaStamp.delay.inMicroseconds / total.inMicroseconds, 1),
+    );
+    _fade = _reducedMotion ? _motion : _fadeIn.animate(_motion);
+    if (widget.animate) {
+      _motion.addListener(_onTick);
+      _controller.forward();
+    } else {
+      _controller.value = 1;
+    }
+  }
+
+  void _onTick() {
+    if (_hit || _motion.value < _hitAt) return;
+    _hit = true;
+    HapticFeedback.mediumImpact();
+  }
+
+  @override
+  void dispose() {
+    _motion.dispose();
+    _controller.dispose();
+    super.dispose();
+  }
+
   @override
   Widget build(BuildContext context) {
     final c = context.colors;
     final t = context.textStyles;
     final l10n = AppLocalizations.of(context);
-    final (ring, ink) = switch (_kind) {
+    final value = widget._value;
+    final (ring, ink) = switch (widget._kind) {
       _StampKind.order => (c.primary, c.primary),
       _StampKind.delivered => (c.positive, c.positiveDeep),
     };
@@ -57,20 +148,20 @@ class HikaStamp extends StatelessWidget {
       color: ink,
     );
 
-    final (label, content) = switch (_kind) {
+    final (label, content) = switch (widget._kind) {
       _StampKind.order => (
-        '${l10n.stampOrderNumber} $_value',
+        '${l10n.stampOrderNumber} $value',
         [
           HikaLogo(width: 64, variant: HikaLogoVariant.word, color: ink),
-          Text('$_value', textDirection: TextDirection.ltr, style: number),
+          Text('$value', textDirection: TextDirection.ltr, style: number),
           Text(l10n.stampOrderNumber, style: small),
         ],
       ),
       _StampKind.delivered => (
-        '${l10n.stampAddedToBalance} ${l10n.money(_value)}',
+        '${l10n.stampAddedToBalance} ${l10n.money(value)}',
         [
           HikaIcon(HikaIcons.check, size: 36, color: ink),
-          Text('+${l10n.money(_value)}', style: amount),
+          Text('+${l10n.money(value)}', style: amount),
           Text(l10n.stampAddedToBalance, style: small),
         ],
       ),
@@ -80,26 +171,40 @@ class HikaStamp extends StatelessWidget {
       container: true,
       label: label,
       excludeSemantics: true,
-      child: Transform.rotate(
-        angle: angle,
-        child: Opacity(
-          opacity: opacity,
-          child: SizedBox.square(
-            dimension: size,
-            child: Stack(
+      child: FadeTransition(
+        opacity: _fade,
+        child: AnimatedBuilder(
+          animation: _motion,
+          builder: (context, child) {
+            final (scale, turn) = _reducedMotion
+                ? (1.0, HikaStamp.angle)
+                : (_scale.evaluate(_motion), _turn.evaluate(_motion));
+            return Transform(
               alignment: Alignment.center,
-              children: [
-                HikaLogo(
-                  width: size,
-                  variant: HikaLogoVariant.rings,
-                  color: ring,
-                ),
-                Column(
-                  mainAxisSize: MainAxisSize.min,
-                  spacing: 2,
-                  children: content,
-                ),
-              ],
+              transform: Matrix4.rotationZ(turn)
+                ..multiply(Matrix4.diagonal3Values(scale, scale, 1)),
+              child: child,
+            );
+          },
+          child: Opacity(
+            opacity: HikaStamp.opacity,
+            child: SizedBox.square(
+              dimension: HikaStamp.size,
+              child: Stack(
+                alignment: Alignment.center,
+                children: [
+                  HikaLogo(
+                    width: HikaStamp.size,
+                    variant: HikaLogoVariant.rings,
+                    color: ring,
+                  ),
+                  Column(
+                    mainAxisSize: MainAxisSize.min,
+                    spacing: 2,
+                    children: content,
+                  ),
+                ],
+              ),
             ),
           ),
         ),
diff --git a/test/core/widgets/hika_stamp_test.dart b/test/core/widgets/hika_stamp_test.dart
index e3a2800..5d6a0f5 100644
--- a/test/core/widgets/hika_stamp_test.dart
+++ b/test/core/widgets/hika_stamp_test.dart
@@ -1,9 +1,11 @@
 import 'dart:math' as math;
 
 import 'package:flutter/material.dart';
+import 'package:flutter/services.dart';
 import 'package:flutter_test/flutter_test.dart';
 import 'package:hika_app/core/l10n/generated/app_localizations.dart';
 import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_motion.dart';
 import 'package:hika_app/core/theme/hika_theme.dart';
 import 'package:hika_app/core/widgets/hika_icon.dart';
 import 'package:hika_app/core/widgets/hika_logo.dart';
@@ -13,15 +15,84 @@ void main() {
   const colors = HikaColors.light;
   const amountText = '+17 ج.م';
 
-  Future<void> pump(WidgetTester tester, HikaStamp stamp) => tester.pumpWidget(
-    MaterialApp(
-      theme: HikaTheme.light(),
-      locale: const Locale('ar'),
-      localizationsDelegates: AppLocalizations.localizationsDelegates,
-      supportedLocales: AppLocalizations.supportedLocales,
-      home: Center(child: stamp),
-    ),
-  );
+  /// Pumps [stamp] and one more frame, so the moment starts at 0 ms.
+  Future<void> pumpMoment(
+    WidgetTester tester,
+    HikaStamp stamp, {
+    bool disableAnimations = false,
+  }) async {
+    await tester.pumpWidget(
+      MaterialApp(
+        theme: HikaTheme.light(),
+        locale: const Locale('ar'),
+        localizationsDelegates: AppLocalizations.localizationsDelegates,
+        supportedLocales: AppLocalizations.supportedLocales,
+        home: MediaQuery(
+          data: MediaQueryData(disableAnimations: disableAnimations),
+          child: Center(child: stamp),
+        ),
+      ),
+    );
+    await tester.pump();
+  }
+
+  /// Pumps [stamp] at rest, after its moment.
+  Future<void> pump(WidgetTester tester, HikaStamp stamp) async {
+    await pumpMoment(tester, stamp);
+    await tester.pumpAndSettle();
+  }
+
+  /// Records every haptic the stamp asks for.
+  List<String> recordHaptics(WidgetTester tester) {
+    final haptics = <String>[];
+    final messenger = tester.binding.defaultBinaryMessenger;
+    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
+      if (call.method == 'HapticFeedback.vibrate') {
+        haptics.add(call.arguments as String);
+      }
+      return null;
+    });
+    addTearDown(
+      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
+    );
+    return haptics;
+  }
+
+  Matrix4 transform(WidgetTester tester) => tester
+      .widget<Transform>(
+        find.descendant(
+          of: find.byType(HikaStamp),
+          matching: find.byType(Transform),
+        ),
+      )
+      .transform;
+
+  double fade(WidgetTester tester) => tester
+      .widget<FadeTransition>(
+        find.descendant(
+          of: find.byType(HikaStamp),
+          matching: find.byType(FadeTransition),
+        ),
+      )
+      .opacity
+      .value;
+
+  /// [scale] and [degrees] as the stamp's matrix, to float precision.
+  Matcher stampedAt(double scale, double degrees) {
+    final expected = Matrix4.rotationZ(degrees * math.pi / 180)
+      ..multiply(Matrix4.diagonal3Values(scale, scale, 1));
+    return isA<Matrix4>().having(
+      (m) => m.storage,
+      'storage',
+      pairwiseCompare<double, double>(
+        expected.storage,
+        (a, b) => (a - b).abs() < 1e-9,
+        'close to',
+      ),
+    );
+  }
+
+  const medium = 'HapticFeedbackType.mediumImpact';
 
   HikaLogo logo(WidgetTester tester, HikaLogoVariant variant) =>
       tester.widget<HikaLogo>(
@@ -119,5 +190,119 @@ void main() {
       expect(find.bySemanticsLabel(amountText), findsNothing);
       semantics.dispose();
     });
+
+    group('moment', () {
+      testWidgets('should start at 130 percent and −14 degrees and be hidden', (
+        tester,
+      ) async {
+        // Arrange + Act
+        await pumpMoment(tester, const HikaStamp.order(number: 1042));
+
+        // Assert
+        expect(transform(tester), stampedAt(1.3, -14));
+        expect(fade(tester), 0);
+      });
+
+      testWidgets(
+        'should end at 100 percent and −8 degrees after 400 + 450 ms',
+        (tester) async {
+          // Arrange
+          await pumpMoment(tester, const HikaStamp.order(number: 1042));
+
+          // Act
+          await tester.pump(HikaStamp.delay);
+          await tester.pump(HikaMotion.moment);
+
+          // Assert
+          expect(transform(tester), stampedAt(1, -8));
+          expect(fade(tester), 1);
+        },
+      );
+
+      testWidgets('should fire one haptic at the hit', (tester) async {
+        // Arrange
+        final haptics = recordHaptics(tester);
+        await pumpMoment(tester, const HikaStamp.order(number: 1042));
+
+        // Act + Assert: the hit = 400 delay + 2 of 3 steps of 450 = 700 ms
+        await tester.pump(const Duration(milliseconds: 699));
+        expect(haptics, isEmpty);
+        await tester.pump(const Duration(milliseconds: 2));
+        expect(haptics, [medium]);
+        await tester.pump(HikaMotion.moment);
+        expect(haptics, [medium]);
+      });
+
+      testWidgets('should only fade over base when animations are disabled', (
+        tester,
+      ) async {
+        // Arrange
+        await pumpMoment(
+          tester,
+          const HikaStamp.order(number: 1042),
+          disableAnimations: true,
+        );
+        expect(transform(tester), stampedAt(1, -8));
+        expect(fade(tester), 0);
+
+        // Act
+        await tester.pump(HikaStamp.delay + HikaMotion.base ~/ 2);
+
+        // Assert
+        expect(transform(tester), stampedAt(1, -8));
+        expect(fade(tester), closeTo(0.5, 0.01));
+        await tester.pump(HikaMotion.base ~/ 2);
+        expect(fade(tester), 1);
+      });
+
+      testWidgets('should still fire the haptic when animations are disabled', (
+        tester,
+      ) async {
+        // Arrange
+        final haptics = recordHaptics(tester);
+
+        // Act
+        await pumpMoment(
+          tester,
+          const HikaStamp.order(number: 1042),
+          disableAnimations: true,
+        );
+        await tester.pump(HikaStamp.delay + HikaMotion.base);
+
+        // Assert
+        expect(haptics, [medium]);
+      });
+
+      testWidgets('should show the end state at once when animate is false', (
+        tester,
+      ) async {
+        // Arrange
+        final haptics = recordHaptics(tester);
+
+        // Act
+        await pumpMoment(
+          tester,
+          const HikaStamp.delivered(amount: 17, animate: false),
+        );
+
+        // Assert
+        expect(transform(tester), stampedAt(1, -8));
+        expect(fade(tester), 1);
+        expect(tester.hasRunningAnimations, isFalse);
+        expect(haptics, isEmpty);
+      });
+
+      testWidgets('should dispose the controller', (tester) async {
+        // Arrange
+        await pumpMoment(tester, const HikaStamp.order(number: 1042));
+        await tester.pump(HikaStamp.delay);
+
+        // Act: leave mid moment
+        await tester.pumpWidget(const SizedBox());
+
+        // Assert: an undisposed running ticker throws on dispose
+        expect(tester.takeException(), isNull);
+      });
+    });
   });
 }
````
