# design_system-06-06 — `showHikaDialog`

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Irreversible actions (logout, delete address, cancel order) need one confirm dialog that looks like `HO-C-Overlays` and tells the caller yes or no.
- One call: `final ok = await showHikaDialog(context, title:, message:, actionLabel:, cancelLabel:, destructive:)` → `true` only on the action.

## Assumptions
- Sizes from `HO-C-Overlays`: side margin 24, padding 24, radius `lg`, `surface`, `elevation2`, scrim `c.scrim` (`#2B2523` at 50 %). Title `h2`, message `body` `textSecondary`, gap 8, then 20 to the buttons, buttons 52 with gap 8.
- `cancelLabel` is required (no default «رجوع» ARB key; plan assumption 9: dialog texts come from the caller). `message` is required too (the design always has one).
- Open / close animation = Material default (the design gives no timing). Reduced motion → `AnimationStyle.noAnimation`.
- Screen readers: `SemanticsRole.alertDialog` (design `role=alertdialog`), title is a header that names the route.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Material `showDialog` + `Dialog` with a transparent bg, our own `DecoratedBox` inside | `AlertDialog` · own `PageRoute` | `showDialog` gives the route, back to close, focus trap, scrim, a11y; `AlertDialog` forces its own paddings / button bar | Same trick as the snackbar: `backgroundColor: transparent`, `elevation: 0`, `Clip.none` so the `elevation2` shadow shows |
| Return `Future<bool>` (`null` from back → `false`) | `Future<bool?>` | Caller writes `if (await showHikaDialog(...))`; back and «رجوع» mean the same thing | Caller can't tell back from cancel (no screen needs that) |
| `barrierDismissible: false` | Material default (`true`) | Design rule: an irreversible choice is never made by a stray tap | Only back or «رجوع» close it |
| `if (destructive) dangerTonal else primary` | A `variant` param | Only 2 cases in the design; a bool reads clearly at the call site | A third look would need a new param |
| `SingleChildScrollView` around the content (added, not in the plan) | No scroll | At 360 × 400 with font 200 % the text + 2 × 52 buttons overflow | Scrolls only when it does not fit; no cost otherwise |
| Gap 20 as a local const | New spacing token | Off the scale, one use (plan assumption 8) | A second use would make it a token |

## Thinking steps
1. Read `HO-C-Overlays` dialog markup: `left/right 24`, `padding 24`, `radius 20`, inner gap 8, outer gap 20, buttons `min-height 52`, scrim `rgba(43,37,35,.5)` = existing `scrim` token.
2. Read Flutter's `dialog.dart`: `showDialog` has `barrierDismissible`, `barrierColor`, `animationStyle`; `Dialog` has `insetPadding` (default 40 × 24 → set 24), `semanticsRole`, its own `Material` (clips, M3 shape).
3. Build: `Dialog` → `DecoratedBox` → `SingleChildScrollView(padding 24)` → `Column(title, 8, message, 20, action, 8, cancel)`.
4. Tests per behavior, then 8 mutations (scrim closes, back → `true`, no `namesRoute`, animation on, no scroll, swapped variant, wrong bg, cancel → `true`): each failed its test.
5. Review caught `dart format lib test` reflowing an unrelated file (`selection_sections.dart`) → restored; format only the task's files.

## Files
- `lib/core/widgets/hika_dialog.dart` — `showHikaDialog` + private `_HikaDialog`
- `lib/core/dev/design_gallery/feedback_sections.dart` — `OverlaysSection` (danger dialog + normal dialog); 07 adds the sheet here
- `lib/core/dev/design_gallery/design_gallery_page.dart` — adds the section
- `test/core/widgets/hika_dialog_test.dart` — 12 tests; gallery overflow test lists `Overlays`

## Principles & patterns
- **Wrap the framework, don't replace it** — Material does the route, back, focus and scrim; we only draw the box — overkill to write a custom route unless the design needs a motion Material can't give.
- **Make the safe answer the default** — anything that is not the action returns `false`, so a bug can't confirm a delete by accident.
- **Function API for fire-and-forget UI** — like the snackbar; callers never place a dialog in a tree.

## Tests
- `should return true when the action is tapped` · `should return false when cancel is tapped` · `should return false when back is pressed` — the 3 exits and their results.
- `should not close when the scrim is tapped` — the design rule for irreversible actions.
- `should show a surface box with lg radius over the scrim` — tokens on the box and the barrier.
- `should use dangerTonal when destructive` / `should use primary when not destructive` · `should use a large secondary button for cancel` · `should put the action above cancel`.
- `should name the route with the title` — screen reader hears the title when it opens.
- `should scroll without overflow when the text is too tall` — 360 × 400 at font 200 %.
- `should not animate when animations are disabled` — one frame, no running animations.
- Not tested: the 24 margin / padding, 8 / 20 gaps and the shadow (const values, checked in the gallery); Material's focus trap (framework behavior).
- Test helper `show()` is never awaited before the dialog closes: awaiting it would wait for a tap that never comes (the first run hung on this).

## Quiz
1. Why does `showHikaDialog` return `Future<bool>` and not `Future<bool?>`? What does `showDialog` return when back is pressed?
2. Why is `barrierDismissible` `false` here, while the bottom sheet (07) closes on a scrim tap?
3. Why does the dialog use a transparent `Dialog` with our own `DecoratedBox` instead of `Dialog(backgroundColor: surface, shape: ...)`?
4. In the test, what goes wrong if a helper does `await tester.pumpAndSettle(); return await showHikaDialog(...)` and the test awaits it before tapping?
5. When would the `SingleChildScrollView` actually scroll on a real phone?

## Diff

````diff
diff --git a/lib/core/dev/design_gallery/design_gallery_page.dart b/lib/core/dev/design_gallery/design_gallery_page.dart
index ca91cfa..d6cca27 100644
--- a/lib/core/dev/design_gallery/design_gallery_page.dart
+++ b/lib/core/dev/design_gallery/design_gallery_page.dart
@@ -40,6 +40,7 @@ class DesignGalleryPage extends StatelessWidget {
           BadgesSection(),
           AlertsSection(),
           SnackbarSection(),
+          OverlaysSection(),
         ],
       ),
     );
diff --git a/lib/core/dev/design_gallery/feedback_sections.dart b/lib/core/dev/design_gallery/feedback_sections.dart
index 1014dfe..6f4bb44 100644
--- a/lib/core/dev/design_gallery/feedback_sections.dart
+++ b/lib/core/dev/design_gallery/feedback_sections.dart
@@ -3,6 +3,7 @@ import 'package:flutter/material.dart';
 import '../../theme/hika_spacing.dart';
 import '../../widgets/hika_badge.dart';
 import '../../widgets/hika_button.dart';
+import '../../widgets/hika_dialog.dart';
 import '../../widgets/hika_icon.dart';
 import '../../widgets/hika_snackbar.dart';
 import '../../widgets/inline_alert.dart';
@@ -146,3 +147,42 @@ class SnackbarSection extends StatelessWidget {
     );
   }
 }
+
+/// Overlays: buttons that open the confirm dialog, destructive and not.
+class OverlaysSection extends StatelessWidget {
+  const OverlaysSection({super.key});
+
+  @override
+  Widget build(BuildContext context) {
+    return GallerySection(
+      title: 'Overlays',
+      child: Wrap(
+        spacing: HikaSpacing.sm,
+        runSpacing: HikaSpacing.sm,
+        children: [
+          HikaButton.secondary(
+            label: 'Danger dialog',
+            onPressed: () => showHikaDialog(
+              context,
+              title: 'تسجيل الخروج من الحساب',
+              message: 'السلة والنقاط محفوظة في حسابك',
+              actionLabel: 'تسجيل الخروج',
+              cancelLabel: 'رجوع',
+              destructive: true,
+            ),
+          ),
+          HikaButton.secondary(
+            label: 'Dialog',
+            onPressed: () => showHikaDialog(
+              context,
+              title: 'تغيير عنوان التوصيل',
+              message: 'هتتحدث رسوم التوصيل حسب العنوان الجديد',
+              actionLabel: 'تغيير العنوان',
+              cancelLabel: 'رجوع',
+            ),
+          ),
+        ],
+      ),
+    );
+  }
+}
diff --git a/lib/core/widgets/hika_dialog.dart b/lib/core/widgets/hika_dialog.dart
new file mode 100644
index 0000000..7d39b0e
--- /dev/null
+++ b/lib/core/widgets/hika_dialog.dart
@@ -0,0 +1,124 @@
+import 'dart:ui' show SemanticsRole;
+
+import 'package:flutter/material.dart';
+
+import '../theme/hika_radii.dart';
+import '../theme/hika_shadows.dart';
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import 'hika_button.dart';
+
+/// Asks the user to confirm an irreversible action (design `HO-C-Overlays`).
+///
+/// [actionLabel] and [cancelLabel] are verbs, never «نعم / لا». The action is
+/// on top: [HikaButton.dangerTonal] when [destructive], else
+/// [HikaButton.primary]; cancel is [HikaButton.secondary] under it.
+///
+/// Returns `true` only when the action is tapped. Cancel and back return
+/// `false`. Tapping the scrim does nothing.
+Future<bool> showHikaDialog(
+  BuildContext context, {
+  required String title,
+  required String message,
+  required String actionLabel,
+  required String cancelLabel,
+  bool destructive = false,
+}) async {
+  final confirmed = await showDialog<bool>(
+    context: context,
+    barrierDismissible: false,
+    barrierColor: context.colors.scrim,
+    animationStyle: MediaQuery.disableAnimationsOf(context)
+        ? AnimationStyle.noAnimation
+        : null,
+    builder: (_) => _HikaDialog(
+      title: title,
+      message: message,
+      actionLabel: actionLabel,
+      cancelLabel: cancelLabel,
+      destructive: destructive,
+    ),
+  );
+  return confirmed ?? false;
+}
+
+class _HikaDialog extends StatelessWidget {
+  const _HikaDialog({
+    required this.title,
+    required this.message,
+    required this.actionLabel,
+    required this.cancelLabel,
+    required this.destructive,
+  });
+
+  final String title;
+  final String message;
+  final String actionLabel;
+  final String cancelLabel;
+  final bool destructive;
+
+  /// Text to buttons (off the spacing scale, from the design).
+  static const _textToButtons = 20.0;
+
+  @override
+  Widget build(BuildContext context) {
+    final c = context.colors;
+    final styles = context.textStyles;
+    void close(bool confirmed) => Navigator.of(context).pop(confirmed);
+
+    return Dialog(
+      insetPadding: const EdgeInsets.all(HikaSpacing.xl),
+      semanticsRole: SemanticsRole.alertDialog,
+      // The box, radius and shadow are drawn below; no clip so the shadow shows.
+      backgroundColor: Colors.transparent,
+      elevation: 0,
+      clipBehavior: Clip.none,
+      child: DecoratedBox(
+        decoration: BoxDecoration(
+          color: c.surface,
+          borderRadius: BorderRadius.circular(HikaRadii.lg),
+          boxShadow: HikaShadows.elevation2,
+        ),
+        // Scrolls only when big text does not fit the screen.
+        child: SingleChildScrollView(
+          padding: const EdgeInsets.all(HikaSpacing.xl),
+          child: Column(
+            mainAxisSize: MainAxisSize.min,
+            crossAxisAlignment: CrossAxisAlignment.stretch,
+            children: [
+              Semantics(
+                header: true,
+                namesRoute: true,
+                child: Text(title, style: styles.h2),
+              ),
+              const SizedBox(height: HikaSpacing.sm),
+              Text(
+                message,
+                style: styles.body.copyWith(color: c.textSecondary),
+              ),
+              const SizedBox(height: _textToButtons),
+              if (destructive)
+                HikaButton.dangerTonal(
+                  label: actionLabel,
+                  onPressed: () => close(true),
+                  size: HikaButtonSize.large,
+                )
+              else
+                HikaButton.primary(
+                  label: actionLabel,
+                  onPressed: () => close(true),
+                  size: HikaButtonSize.large,
+                ),
+              const SizedBox(height: HikaSpacing.sm),
+              HikaButton.secondary(
+                label: cancelLabel,
+                onPressed: () => close(false),
+                size: HikaButtonSize.large,
+              ),
+            ],
+          ),
+        ),
+      ),
+    );
+  }
+}
diff --git a/test/core/dev/design_gallery/design_gallery_page_test.dart b/test/core/dev/design_gallery/design_gallery_page_test.dart
index 634e7ad..c75e876 100644
--- a/test/core/dev/design_gallery/design_gallery_page_test.dart
+++ b/test/core/dev/design_gallery/design_gallery_page_test.dart
@@ -26,6 +26,7 @@ void main() {
       'Badges',
       'Alerts',
       'Snackbar',
+      'Overlays',
     ];
 
     // Smallest and largest supported widths, at the largest supported font scale.
diff --git a/test/core/widgets/hika_dialog_test.dart b/test/core/widgets/hika_dialog_test.dart
new file mode 100644
index 0000000..532ed90
--- /dev/null
+++ b/test/core/widgets/hika_dialog_test.dart
@@ -0,0 +1,254 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_radii.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_button.dart';
+import 'package:hika_app/core/widgets/hika_dialog.dart';
+
+void main() {
+  const colors = HikaColors.light;
+  const title = 'تسجيل الخروج من الحساب';
+  const message = 'السلة والنقاط محفوظة في حسابك';
+  const action = 'تسجيل الخروج';
+  const cancel = 'رجوع';
+
+  late BuildContext context;
+
+  Future<void> pump(
+    WidgetTester tester, {
+    bool reduceMotion = false,
+    double textScale = 1,
+  }) => tester.pumpWidget(
+    MaterialApp(
+      theme: HikaTheme.light(),
+      locale: const Locale('ar'),
+      localizationsDelegates: AppLocalizations.localizationsDelegates,
+      supportedLocales: AppLocalizations.supportedLocales,
+      home: Builder(
+        builder: (outer) => MediaQuery(
+          data: MediaQuery.of(outer).copyWith(
+            disableAnimations: reduceMotion,
+            textScaler: TextScaler.linear(textScale),
+          ),
+          child: Scaffold(
+            body: Builder(
+              builder: (inner) {
+                context = inner;
+                return const SizedBox.expand();
+              },
+            ),
+          ),
+        ),
+      ),
+    ),
+  );
+
+  // Not awaited before closing: the future completes only when the dialog
+  // closes.
+  Future<bool> show({bool destructive = false}) => showHikaDialog(
+    context,
+    title: title,
+    message: message,
+    actionLabel: action,
+    cancelLabel: cancel,
+    destructive: destructive,
+  );
+
+  HikaButton button(WidgetTester tester, String label) => tester.widget(
+    find.ancestor(of: find.text(label), matching: find.byType(HikaButton)),
+  );
+
+  group('showHikaDialog', () {
+    testWidgets('should return true when the action is tapped', (tester) async {
+      // Arrange
+      await pump(tester);
+      final result = show();
+      await tester.pumpAndSettle();
+
+      // Act
+      await tester.tap(find.text(action));
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(await result, isTrue);
+      expect(find.text(title), findsNothing);
+    });
+
+    testWidgets('should return false when cancel is tapped', (tester) async {
+      // Arrange
+      await pump(tester);
+      final result = show();
+      await tester.pumpAndSettle();
+
+      // Act
+      await tester.tap(find.text(cancel));
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(await result, isFalse);
+      expect(find.text(title), findsNothing);
+    });
+
+    testWidgets('should return false when back is pressed', (tester) async {
+      // Arrange
+      await pump(tester);
+      final result = show();
+      await tester.pumpAndSettle();
+
+      // Act
+      await tester.binding.handlePopRoute();
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(await result, isFalse);
+      expect(find.text(title), findsNothing);
+    });
+
+    testWidgets('should not close when the scrim is tapped', (tester) async {
+      // Arrange
+      await pump(tester);
+      show().ignore();
+      await tester.pumpAndSettle();
+
+      // Act
+      await tester.tapAt(const Offset(4, 4));
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(find.text(title), findsOneWidget);
+    });
+
+    testWidgets('should show a surface box with lg radius over the scrim', (
+      tester,
+    ) async {
+      // Arrange
+      await pump(tester);
+
+      // Act
+      show().ignore();
+      await tester.pumpAndSettle();
+
+      // Assert
+      final box = tester.widget<DecoratedBox>(
+        find
+            .ancestor(of: find.text(title), matching: find.byType(DecoratedBox))
+            .first,
+      );
+      final decoration = box.decoration as BoxDecoration;
+      expect(decoration.color, colors.surface);
+      expect(decoration.borderRadius, BorderRadius.circular(HikaRadii.lg));
+      final barriers = tester.widgetList<ModalBarrier>(
+        find.byType(ModalBarrier),
+      );
+      expect(barriers.map((b) => b.color), contains(colors.scrim));
+    });
+
+    testWidgets('should use dangerTonal when destructive', (tester) async {
+      // Arrange
+      await pump(tester);
+
+      // Act
+      show(destructive: true).ignore();
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(button(tester, action).variant, HikaButtonVariant.dangerTonal);
+    });
+
+    testWidgets('should use primary when not destructive', (tester) async {
+      // Arrange
+      await pump(tester);
+
+      // Act
+      show().ignore();
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(button(tester, action).variant, HikaButtonVariant.primary);
+    });
+
+    testWidgets('should use a large secondary button for cancel', (
+      tester,
+    ) async {
+      // Arrange
+      await pump(tester);
+
+      // Act
+      show().ignore();
+      await tester.pumpAndSettle();
+
+      // Assert
+      final cancelButton = button(tester, cancel);
+      expect(cancelButton.variant, HikaButtonVariant.secondary);
+      expect(cancelButton.size, HikaButtonSize.large);
+      expect(button(tester, action).size, HikaButtonSize.large);
+    });
+
+    testWidgets('should put the action above cancel', (tester) async {
+      // Arrange
+      await pump(tester);
+
+      // Act
+      show().ignore();
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(
+        tester.getCenter(find.text(action)).dy,
+        lessThan(tester.getCenter(find.text(cancel)).dy),
+      );
+    });
+
+    testWidgets('should name the route with the title', (tester) async {
+      // Arrange
+      final handle = tester.ensureSemantics();
+      await pump(tester);
+
+      // Act
+      show().ignore();
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(
+        tester.getSemantics(find.text(title)),
+        isSemantics(label: title, isHeader: true, namesRoute: true),
+      );
+      handle.dispose();
+    });
+
+    testWidgets('should scroll without overflow when the text is too tall', (
+      tester,
+    ) async {
+      // Arrange
+      tester.view.physicalSize = const Size(360, 400);
+      tester.view.devicePixelRatio = 1;
+      addTearDown(tester.view.reset);
+      await pump(tester, textScale: 2);
+
+      // Act
+      show().ignore();
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(tester.takeException(), isNull);
+      expect(find.byType(SingleChildScrollView), findsOneWidget);
+    });
+
+    testWidgets('should not animate when animations are disabled', (
+      tester,
+    ) async {
+      // Arrange
+      await pump(tester, reduceMotion: true);
+
+      // Act
+      show().ignore();
+      await tester.pump();
+
+      // Assert
+      expect(find.text(title), findsOneWidget);
+      expect(tester.hasRunningAnimations, isFalse);
+    });
+  });
+}
````
