# design_system-06-04 — `showHikaSnackbar`

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Screens need a short message after an action («تمت الإضافة إلى السلة», «تم حذف الصنف») that floats above the bottom nav, sometimes with an action («عرض السلة», «إعادة المحاولة», «تراجع»).
- One call per kind: `showHikaSnackbar(context, message, tone:, actionLabel:, onAction:)` and `showHikaUndoSnackbar(context, message, onUndo)`.

## Assumptions
- Sizes from `HO-C-Feedback`: min 56, padding 8 / start 16 / end 4, radius `md`, `elevation1`, gap 8, icon 22, side margin 16, 8 above the bottom bar.
- Icon color = the tint (`successBg` / `errorBg`) as the stroke on the dark box, as in the design.
- Text is `label` (14/500) in `onPrimary` (white); action = `HikaLinkButton(onDark: true)` (`primaryTint`, padding 12, 48 touch).
- Snackbar with an action still hides after 4 s (plan assumption 2); undo stays 6 s.
- A new snackbar replaces the current one (no queue).

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Material `ScaffoldMessenger` + `SnackBar` with a transparent bg, our own box in `content` | Own `Overlay` entry · Material snackbar styled by `SnackBarThemeData` | Material gives position above `bottomNavigationBar`, swipe to close, live-region announce, timer; theme can't draw `elevation1` or the 8/16/4 padding | `backgroundColor: transparent`, `elevation: 0`, `clipBehavior: Clip.none` (else Material clips our shadow) |
| Action inside `content` (`HikaLinkButton`), not `SnackBar.action` | `SnackBarAction` | Our link style + 48 touch; `SnackBarAction` is Material-styled | We hide it ourselves on tap (`hideCurrentSnackBar(reason: action)`) |
| No `persist: false` line | Plan said `persist: false` | `persist` defaults to `action != null`; we pass no Material `action`, so it is already `false`. Mutation check: the line changed nothing → removed | If someone later moves the action to `SnackBar.action`, it would stay open (the 4 s test would catch it) |
| `clearSnackBars()` then `showSnackBar` | Material queue (default) | Design: one message at a time, the newest wins | The old one plays its 200 ms exit first |
| `snackBarAnimationStyle`: in `slowIn` (300), out `slowOut` (200); `AnimationStyle.noAnimation` with reduced motion | Material default 250 / 250 | Motion tokens from the design; reduced-motion rule of the kit | Read from the caller's `MediaQuery`, not the messenger's |
| Two top-level functions + private body widget | Public `HikaSnackbar` widget · extension on `BuildContext` | Callers never place a snackbar in a tree; they only fire one | Body is private → tested through the functions |

## Thinking steps
1. Read `HO-C-Feedback` snackbar markup: padding `8 4 8 16` in RTL = start 16, end 4; button `0 12` → `HikaLinkButton` default padding.
2. Read Flutter's `snack_bar.dart` / `scaffold.dart`: floating margin, `padding: zero` drops the inner vertical padding, Material clips with `hardEdge` by default, `persist` default, `snackBarAnimationStyle` on `showSnackBar`.
3. Build the body: `Container(minHeight 56, padding, textPrimary, md, elevation1)` → `Row(icon?, Expanded(text), link?)`.
4. Tests per behavior, then 8 mutations (no clear, 4→5 s, 6→7 s, no reduced motion, no hide on action, error icon color, `onDark`, `persist: true`): all failed their test. Removing `persist: false` failed nothing → dead line, removed.

## Files
- `lib/core/widgets/hika_snackbar.dart` — `HikaSnackbarTone`, `showHikaSnackbar`, `showHikaUndoSnackbar`, private `_HikaSnackbarBody`
- `lib/core/l10n/app_ar.arb` — `snackbarUndo` («تراجع») + generated l10n
- `lib/core/dev/design_gallery/feedback_sections.dart` — `SnackbarSection` (5 buttons, one per kind)
- `lib/core/dev/design_gallery/design_gallery_page.dart` — adds the section
- `test/core/widgets/hika_snackbar_test.dart` — 13 tests; gallery overflow test lists `Snackbar`

## Principles & patterns
- **Wrap the framework, don't replace it** — Material does placement, swipe, timer, a11y; we only draw — overkill to write an `Overlay` version unless the design needs a position Material can't give.
- **Function API for fire-and-forget UI** — like `showDialog`; a widget API would be overkill for something no one places in a tree.
- **Mutation testing** — proves tests bite and found a line that did nothing.

## Tests
- `should show message on textPrimary with md radius` — box color, radius and white text.
- `should show no icon when tone is plain` / `should show the success|error icon when tone is …` — icon only for its tone, tint color.
- `should call onAction and hide when the action is tapped` — our own hide (Material doesn't know about the action).
- `should hide after 4 s when shown` — visible at 3.9 s, gone after 4 s (boundary).
- `should hide after 4 s even with an action` — the a11y-vs-design choice, locked.
- `should replace the current snackbar when a new one is shown` — no queue.
- `should give the action a 48 touch area` · `should use primaryTint for the action`.
- `should not animate when animations are disabled` — one frame, no running animations.
- `should stay 6 s when it is an undo snackbar` · `should call onUndo when «تراجع» is tapped`.
- Not tested: the 16 / 8 margins and the shadow (Material layout + const values, checked in the gallery); the `assert` on `actionLabel` / `onAction` (same rule as the alert, already tested there).

## Quiz
1. Why does the code set `clipBehavior: Clip.none` on the `SnackBar`? What would you see without it?
2. Why is `persist: false` not needed here, and when would it become needed?
3. Why read `disableAnimationsOf` from the caller's `context` before calling `showSnackBar`?
4. What happens to the first snackbar if you call `showHikaSnackbar` twice without `clearSnackBars()`?
5. A TalkBack user gets a 4 s snackbar with «عرض السلة». What risk does that bring, and where else could they find the same action?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Same as the task commit. -->

````diff
diff --git a/lib/core/dev/design_gallery/design_gallery_page.dart b/lib/core/dev/design_gallery/design_gallery_page.dart
index 58a052c..ca91cfa 100644
--- a/lib/core/dev/design_gallery/design_gallery_page.dart
+++ b/lib/core/dev/design_gallery/design_gallery_page.dart
@@ -39,6 +39,7 @@ class DesignGalleryPage extends StatelessWidget {
           TabsSection(),
           BadgesSection(),
           AlertsSection(),
+          SnackbarSection(),
         ],
       ),
     );
diff --git a/lib/core/dev/design_gallery/feedback_sections.dart b/lib/core/dev/design_gallery/feedback_sections.dart
index 6b67132..21b432c 100644
--- a/lib/core/dev/design_gallery/feedback_sections.dart
+++ b/lib/core/dev/design_gallery/feedback_sections.dart
@@ -2,7 +2,9 @@ import 'package:flutter/material.dart';
 
 import '../../theme/hika_spacing.dart';
 import '../../widgets/hika_badge.dart';
+import '../../widgets/hika_button.dart';
 import '../../widgets/hika_icon.dart';
+import '../../widgets/hika_snackbar.dart';
 import '../../widgets/inline_alert.dart';
 import 'gallery_section.dart';
 
@@ -88,3 +90,59 @@ class AlertsSection extends StatelessWidget {
     );
   }
 }
+
+/// Snackbars: one button per kind, each opens it at the bottom of the page.
+class SnackbarSection extends StatelessWidget {
+  const SnackbarSection({super.key});
+
+  static void _noop() {}
+
+  @override
+  Widget build(BuildContext context) {
+    return GallerySection(
+      title: 'Snackbar',
+      child: Wrap(
+        spacing: HikaSpacing.sm,
+        runSpacing: HikaSpacing.sm,
+        children: [
+          HikaButton.secondary(
+            label: 'With action',
+            onPressed: () => showHikaSnackbar(
+              context,
+              'تمت الإضافة إلى السلة',
+              actionLabel: 'عرض السلة',
+              onAction: _noop,
+            ),
+          ),
+          HikaButton.secondary(
+            label: 'Success',
+            onPressed: () => showHikaSnackbar(
+              context,
+              'تم حفظ العنوان',
+              tone: HikaSnackbarTone.success,
+            ),
+          ),
+          HikaButton.secondary(
+            label: 'Error',
+            onPressed: () => showHikaSnackbar(
+              context,
+              'تعذّرت إضافة الصنف بسبب ضعف الاتصال',
+              tone: HikaSnackbarTone.error,
+              actionLabel: 'إعادة المحاولة',
+              onAction: _noop,
+            ),
+          ),
+          HikaButton.secondary(
+            label: 'Plain',
+            onPressed: () => showHikaSnackbar(context, 'شكراً على تقييمك'),
+          ),
+          HikaButton.secondary(
+            label: 'Undo',
+            onPressed: () =>
+                showHikaUndoSnackbar(context, 'تم حذف الصنف من السلة', _noop),
+          ),
+        ],
+      ),
+    );
+  }
+}
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index 7b2e0bf..2dae99f 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -129,5 +129,9 @@
   "ratingStar5": "5 من 5، ممتاز",
   "@ratingStar5": {
     "description": "Screen-reader label of star 5 in the order rating."
+  },
+  "snackbarUndo": "تراجع",
+  "@snackbarUndo": {
+    "description": "Action on a snackbar that undoes what was just done (e.g. removing an item)."
   }
 }
diff --git a/lib/core/widgets/hika_snackbar.dart b/lib/core/widgets/hika_snackbar.dart
new file mode 100644
index 0000000..cf85130
--- /dev/null
+++ b/lib/core/widgets/hika_snackbar.dart
@@ -0,0 +1,169 @@
+import 'package:flutter/material.dart';
+
+import '../l10n/generated/app_localizations.dart';
+import '../theme/hika_motion.dart';
+import '../theme/hika_radii.dart';
+import '../theme/hika_shadows.dart';
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import 'hika_icon.dart';
+import 'hika_link_button.dart';
+
+/// Snackbar kinds (design `HO-C-Feedback`): [plain] has no icon.
+enum HikaSnackbarTone { plain, success, error }
+
+/// Shows a short message floating above the bottom nav / fixed button bar
+/// (design `HO-C-Feedback`). It replaces the current snackbar and hides after
+/// 4 s, even with an action. Tapping the action hides it, then calls [onAction].
+void showHikaSnackbar(
+  BuildContext context,
+  String message, {
+  HikaSnackbarTone tone = HikaSnackbarTone.plain,
+  String? actionLabel,
+  VoidCallback? onAction,
+}) {
+  assert(
+    (actionLabel == null) == (onAction == null),
+    'actionLabel and onAction go together',
+  );
+  _show(
+    context,
+    message,
+    tone: tone,
+    actionLabel: actionLabel,
+    onAction: onAction,
+    duration: const Duration(seconds: 4),
+  );
+}
+
+/// [showHikaSnackbar] with a «تراجع» action, kept 6 s to give time to undo.
+void showHikaUndoSnackbar(
+  BuildContext context,
+  String message,
+  VoidCallback onUndo,
+) => _show(
+  context,
+  message,
+  tone: HikaSnackbarTone.plain,
+  actionLabel: AppLocalizations.of(context).snackbarUndo,
+  onAction: onUndo,
+  duration: const Duration(seconds: 6),
+);
+
+void _show(
+  BuildContext context,
+  String message, {
+  required HikaSnackbarTone tone,
+  required String? actionLabel,
+  required VoidCallback? onAction,
+  required Duration duration,
+}) {
+  final messenger = ScaffoldMessenger.of(context);
+  final reduceMotion = MediaQuery.disableAnimationsOf(context);
+
+  messenger
+    ..clearSnackBars()
+    ..showSnackBar(
+      SnackBar(
+        content: _HikaSnackbarBody(
+          message: message,
+          tone: tone,
+          actionLabel: actionLabel,
+          onAction: onAction == null
+              ? null
+              : () {
+                  messenger.hideCurrentSnackBar(
+                    reason: SnackBarClosedReason.action,
+                  );
+                  onAction();
+                },
+        ),
+        duration: duration,
+        behavior: SnackBarBehavior.floating,
+        margin: const EdgeInsets.fromLTRB(
+          HikaSpacing.screenMargin,
+          0,
+          HikaSpacing.screenMargin,
+          HikaSpacing.sm,
+        ),
+        padding: EdgeInsets.zero,
+        // The box, radius and shadow are drawn by the body; no clip so the
+        // shadow shows.
+        backgroundColor: Colors.transparent,
+        elevation: 0,
+        clipBehavior: Clip.none,
+      ),
+      snackBarAnimationStyle: reduceMotion
+          ? AnimationStyle.noAnimation
+          : const AnimationStyle(
+              duration: HikaMotion.slowIn,
+              reverseDuration: HikaMotion.slowOut,
+            ),
+    );
+}
+
+class _HikaSnackbarBody extends StatelessWidget {
+  const _HikaSnackbarBody({
+    required this.message,
+    required this.tone,
+    required this.actionLabel,
+    required this.onAction,
+  });
+
+  final String message;
+  final HikaSnackbarTone tone;
+  final String? actionLabel;
+  final VoidCallback? onAction;
+
+  static const _minHeight = 56.0;
+  static const _iconSize = 22.0;
+
+  @override
+  Widget build(BuildContext context) {
+    final c = context.colors;
+    final actionLabel = this.actionLabel;
+    // Tint colors as the icon stroke, on the dark box.
+    final icon = switch (tone) {
+      HikaSnackbarTone.plain => null,
+      HikaSnackbarTone.success => (
+        glyph: HikaIcons.success,
+        color: c.successBg,
+      ),
+      HikaSnackbarTone.error => (glyph: HikaIcons.error, color: c.errorBg),
+    };
+
+    return Container(
+      constraints: const BoxConstraints(minHeight: _minHeight),
+      padding: const EdgeInsetsDirectional.only(
+        start: HikaSpacing.lg,
+        end: HikaSpacing.xs,
+        top: HikaSpacing.sm,
+        bottom: HikaSpacing.sm,
+      ),
+      decoration: BoxDecoration(
+        color: c.textPrimary,
+        borderRadius: BorderRadius.circular(HikaRadii.md),
+        boxShadow: HikaShadows.elevation1,
+      ),
+      child: Row(
+        spacing: HikaSpacing.sm,
+        children: [
+          if (icon != null)
+            HikaIcon(icon.glyph, size: _iconSize, color: icon.color),
+          Expanded(
+            child: Text(
+              message,
+              style: context.textStyles.label.copyWith(color: c.onPrimary),
+            ),
+          ),
+          if (actionLabel != null)
+            HikaLinkButton(
+              label: actionLabel,
+              onPressed: onAction,
+              onDark: true,
+            ),
+        ],
+      ),
+    );
+  }
+}
diff --git a/test/core/dev/design_gallery/design_gallery_page_test.dart b/test/core/dev/design_gallery/design_gallery_page_test.dart
index 5b08a99..634e7ad 100644
--- a/test/core/dev/design_gallery/design_gallery_page_test.dart
+++ b/test/core/dev/design_gallery/design_gallery_page_test.dart
@@ -25,6 +25,7 @@ void main() {
       'Tabs',
       'Badges',
       'Alerts',
+      'Snackbar',
     ];
 
     // Smallest and largest supported widths, at the largest supported font scale.
diff --git a/test/core/widgets/hika_snackbar_test.dart b/test/core/widgets/hika_snackbar_test.dart
new file mode 100644
index 0000000..1aa9b7e
--- /dev/null
+++ b/test/core/widgets/hika_snackbar_test.dart
@@ -0,0 +1,254 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_radii.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_icon.dart';
+import 'package:hika_app/core/widgets/hika_link_button.dart';
+import 'package:hika_app/core/widgets/hika_snackbar.dart';
+
+void main() {
+  const colors = HikaColors.light;
+  const message = 'تمت الإضافة إلى السلة';
+  const action = 'عرض السلة';
+
+  void noop() {}
+
+  late BuildContext context;
+
+  Future<void> pump(WidgetTester tester, {bool reduceMotion = false}) =>
+      tester.pumpWidget(
+        MaterialApp(
+          theme: HikaTheme.light(),
+          locale: const Locale('ar'),
+          localizationsDelegates: AppLocalizations.localizationsDelegates,
+          supportedLocales: AppLocalizations.supportedLocales,
+          home: Builder(
+            builder: (outer) => MediaQuery(
+              data: MediaQuery.of(outer)
+                  .copyWith(disableAnimations: reduceMotion),
+              child: Scaffold(
+                body: Builder(
+                  builder: (inner) {
+                    context = inner;
+                    return const SizedBox.expand();
+                  },
+                ),
+              ),
+            ),
+          ),
+        ),
+      );
+
+  Finder icon(HikaIcons value) =>
+      find.byWidgetPredicate((w) => w is HikaIcon && w.icon == value);
+
+  group('showHikaSnackbar', () {
+    testWidgets('should show message on textPrimary with md radius', (
+      tester,
+    ) async {
+      // Arrange
+      await pump(tester);
+
+      // Act
+      showHikaSnackbar(context, message);
+      await tester.pumpAndSettle();
+
+      // Assert
+      final box = tester.widget<DecoratedBox>(
+        find
+            .ancestor(
+              of: find.text(message),
+              matching: find.byType(DecoratedBox),
+            )
+            .first,
+      );
+      final decoration = box.decoration as BoxDecoration;
+      expect(decoration.color, colors.textPrimary);
+      expect(decoration.borderRadius, BorderRadius.circular(HikaRadii.md));
+      expect(
+        tester.widget<Text>(find.text(message)).style!.color,
+        colors.onPrimary,
+      );
+    });
+
+    testWidgets('should show no icon when tone is plain', (tester) async {
+      // Arrange
+      await pump(tester);
+
+      // Act
+      showHikaSnackbar(context, message);
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(find.byType(HikaIcon), findsNothing);
+    });
+
+    // (tone, icon, icon color) from HO-C-Feedback: tint stroke on the dark box.
+    final tones = <(HikaSnackbarTone, HikaIcons, Color)>[
+      (HikaSnackbarTone.success, HikaIcons.success, colors.successBg),
+      (HikaSnackbarTone.error, HikaIcons.error, colors.errorBg),
+    ];
+    for (final (tone, glyph, color) in tones) {
+      testWidgets(
+        'should show the ${tone.name} icon when tone is ${tone.name}',
+        (tester) async {
+          // Arrange
+          await pump(tester);
+
+          // Act
+          showHikaSnackbar(context, message, tone: tone);
+          await tester.pumpAndSettle();
+
+          // Assert
+          expect(find.byType(HikaIcon), findsOneWidget);
+          expect(tester.widget<HikaIcon>(icon(glyph)).color, color);
+        },
+      );
+    }
+
+    testWidgets('should call onAction and hide when the action is tapped', (
+      tester,
+    ) async {
+      // Arrange
+      await pump(tester);
+      var taps = 0;
+      showHikaSnackbar(
+        context,
+        message,
+        actionLabel: action,
+        onAction: () => taps++,
+      );
+      await tester.pumpAndSettle();
+
+      // Act
+      await tester.tap(find.text(action));
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(taps, 1);
+      expect(find.text(message), findsNothing);
+    });
+
+    testWidgets('should hide after 4 s when shown', (tester) async {
+      // Arrange
+      await pump(tester);
+      showHikaSnackbar(context, message);
+      await tester.pumpAndSettle();
+
+      // Act + Assert: still there just before 4 s, gone after.
+      await tester.pump(const Duration(milliseconds: 3900));
+      expect(find.text(message), findsOneWidget);
+      await tester.pump(const Duration(milliseconds: 100));
+      await tester.pumpAndSettle();
+      expect(find.text(message), findsNothing);
+    });
+
+    testWidgets('should hide after 4 s even with an action', (tester) async {
+      // Arrange
+      await pump(tester);
+      showHikaSnackbar(context, message, actionLabel: action, onAction: noop);
+      await tester.pumpAndSettle();
+
+      // Act
+      await tester.pump(const Duration(seconds: 4));
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(find.text(message), findsNothing);
+    });
+
+    testWidgets('should replace the current snackbar when a new one is shown', (
+      tester,
+    ) async {
+      // Arrange
+      await pump(tester);
+      showHikaSnackbar(context, 'الأول');
+      await tester.pumpAndSettle();
+
+      // Act
+      showHikaSnackbar(context, message);
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(find.text('الأول'), findsNothing);
+      expect(find.text(message), findsOneWidget);
+    });
+
+    testWidgets('should give the action a 48 touch area', (tester) async {
+      // Arrange
+      await pump(tester);
+
+      // Act
+      showHikaSnackbar(context, message, actionLabel: action, onAction: noop);
+      await tester.pumpAndSettle();
+
+      // Assert
+      final size = tester.getSize(find.byType(HikaLinkButton));
+      expect(size.width, greaterThanOrEqualTo(48));
+      expect(size.height, greaterThanOrEqualTo(48));
+    });
+
+    testWidgets('should use primaryTint for the action', (tester) async {
+      // Arrange
+      await pump(tester);
+
+      // Act
+      showHikaSnackbar(context, message, actionLabel: action, onAction: noop);
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(
+        tester.widget<Text>(find.text(action)).style!.color,
+        colors.primaryTint,
+      );
+    });
+
+    testWidgets('should not animate when animations are disabled', (
+      tester,
+    ) async {
+      // Arrange
+      await pump(tester, reduceMotion: true);
+
+      // Act
+      showHikaSnackbar(context, message);
+      await tester.pump();
+
+      // Assert
+      expect(find.text(message), findsOneWidget);
+      expect(tester.hasRunningAnimations, isFalse);
+    });
+  });
+
+  group('showHikaUndoSnackbar', () {
+    testWidgets('should stay 6 s when it is an undo snackbar', (tester) async {
+      // Arrange
+      await pump(tester);
+      showHikaUndoSnackbar(context, message, noop);
+      await tester.pumpAndSettle();
+
+      // Act + Assert: still there after 5.9 s, gone after 6 s.
+      await tester.pump(const Duration(milliseconds: 5900));
+      expect(find.text(message), findsOneWidget);
+      await tester.pump(const Duration(milliseconds: 100));
+      await tester.pumpAndSettle();
+      expect(find.text(message), findsNothing);
+    });
+
+    testWidgets('should call onUndo when «تراجع» is tapped', (tester) async {
+      // Arrange
+      await pump(tester);
+      var undos = 0;
+      showHikaUndoSnackbar(context, message, () => undos++);
+      await tester.pumpAndSettle();
+
+      // Act
+      await tester.tap(find.text('تراجع'));
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(undos, 1);
+    });
+  });
+}
````
