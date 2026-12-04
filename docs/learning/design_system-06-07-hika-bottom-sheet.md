# design_system-06-07 — `showHikaBottomSheet`

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Screens need one modal sheet (help, branch picker, "login required" in E2) with the design's handle, title, close button, scrolling body and an optional fixed button.
- One call: `showHikaBottomSheet<T>(context, title:, child:, bottom:)` → `Future<T?>` (what the sheet pops; `null` when closed).

## Assumptions
- Sizes from `HO-C-Overlays`: top radius `lg`, `surface`, `elevation2` (already `0 -4 24`), scrim `c.scrim`. Handle 36 × 4 `borderStrong` `full`, 8 from the top. Header padding start 16, end 4, top 8, bottom 4; title `h2`; close 48 with icon `close` 24 in `textPrimary`, no circle (unlike `HikaIconButton`).
- `bottom` sits in the fixed bottom bar of `M1-Buttons`: 72 high, 16 side padding, 1 `border` line on top, content centered (`HikaSpacing.fixedBottomBarHeight`).
- The bottom safe area pads the content; the white box goes under the home indicator (design `padding-bottom: 34`).
- Keyboard insets are not handled (no sheet with a text field in the plan yet). Max width: our `constraints` replace Material's 640 cap (phones only).

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Material `showModalBottomSheet`, transparent bg, our own `DecoratedBox` | Own route · `DraggableScrollableSheet` | Material gives drag to close, scrim tap, back, route semantics; the design has no snap points | Same trick as dialog / snackbar: `transparent`, `elevation: 0`, `Clip.none` |
| `isScrollControlled: true` + `constraints.maxHeight = 90 %` | Default (`isScrollControlled: false`) | Default caps at 9 / 16 of the screen; the design cap is 90 % | Height must come from the content (`Column(mainAxisSize: min)`) |
| `Column(handle, header, Flexible(SingleChildScrollView(child)), bottom bar)` | Whole sheet in one scroll view | Header and button stay put; only the body scrolls | Caller must not pass its own unbounded scroll view (a `ListView` needs `shrinkWrap`) |
| Our own handle (`showDragHandle: false`) | Material `showDragHandle` | Material's handle area is 48 high and breaks the 8 px top (plan assumption 5) | Handle is decorative; the close button is the screen-reader way out |
| Close button built on `HikaPressable` here | `HikaIconButton.neutral` | Design: bare 24 icon, no 40 circle or border | One small private widget-tree; a second use would make it a shared widget |
| `sheetAnimationStyle`: in `slowIn` 300, out `slowOut` 200; none with reduced motion | Material default (250 / 200) | Motion tokens from the design + kit's reduced-motion rule | Read from the caller's `MediaQuery` |
| Generic `<T>` result | `Future<void>` | A picker sheet (branch, address) returns the choice | Callers that pop nothing pass `<void>` |

## Thinking steps
1. Read `HO-C-Overlays` sheet markup: `padding 8 0 34` (handle top + home indicator), header `8 4 4 16` in RTL = start 16, end 4; shadow `0 -4 24` = `elevation2`.
2. Read `showModalBottomSheet`: `isScrollControlled`, `constraints`, `sheetAnimationStyle`, `showDragHandle`, `enableDrag` / `isDismissible` defaults.
3. Fixed button bar: `M1-Buttons` shows `72 high, padding 10 16, border-top` → reuse `fixedBottomBarHeight` and center, so no off-scale 10.
4. Tests per behavior + a safe-area test, then 13 mutations (90 → 100 %, 300 → 200 ms, 200 → 300 ms, animation on, no drag, no scrim close, no `Flexible`, bottom inside the scroll, close does nothing, no header, handle 40, no bottom safe area, close 40): all failed their test.
5. ARB file is CRLF → `perl` multiline match missed it; used an exact edit instead.

## Files
- `lib/core/widgets/hika_bottom_sheet.dart` — `showHikaBottomSheet` + private `_HikaBottomSheet`
- `lib/core/l10n/app_ar.arb` — `sheetClose` («إغلاق») + generated l10n
- `lib/core/dev/design_gallery/feedback_sections.dart` — `OverlaysSection` gets 2 sheet buttons (short, long with fixed button) + private `_SheetRows`
- `test/core/widgets/hika_bottom_sheet_test.dart` — 13 tests

## Principles & patterns
- **Wrap the framework, don't replace it** — third overlay on the same recipe (transparent Material host + our box) — overkill to own the route unless we need snap points or custom drag.
- **Fixed chrome, scrolling content** — `Flexible` + `SingleChildScrollView` inside a min-size `Column` — overkill when the content can never be taller than the cap.
- **Tokens over magic numbers** — the bar reuses `fixedBottomBarHeight` instead of the design's raw `padding 10`.

## Tests
- `should show a 36 × 4 handle in borderStrong` · `should show the title as a header` · `should give the close button 48 and the label «إغلاق»` — the design pieces and a11y.
- `should close when close is tapped` (returns `null`) · `when the scrim is tapped` · `when dragged down` — the 3 ways out the design lists.
- `should be at most 90 % of the screen high when the body is taller` — the cap, sheet still at the bottom edge.
- `should scroll the body when it is taller than the sheet` — last line reachable, title still on screen.
- `should keep the bottom widget visible while the body scrolls` — same rect before and after a drag.
- `should keep the bottom widget above the bottom safe area` — 34 px home indicator.
- `should take 300 ms to open` · `should take 200 ms to close` — still running 10 ms before the end, done 10 ms after.
- `should not animate when animations are disabled`.
- Not tested: back button (Material route behavior), shadow and paddings (const values, checked in the gallery).

## Quiz
1. What does `isScrollControlled: true` change, and what height would the sheet get without it?
2. Why is the body wrapped in `Flexible` and not `Expanded`? What happens to a short sheet with `Expanded`?
3. Why can a caller not pass a plain `ListView` as `child`? What are two ways to fix it?
4. The dialog ignores scrim taps but the sheet closes on them. Why the difference?
5. Why is `SafeArea` inside the `DecoratedBox` and not around it?

## Diff

````diff
diff --git a/lib/core/dev/design_gallery/feedback_sections.dart b/lib/core/dev/design_gallery/feedback_sections.dart
index 6f4bb44..0d18189 100644
--- a/lib/core/dev/design_gallery/feedback_sections.dart
+++ b/lib/core/dev/design_gallery/feedback_sections.dart
@@ -2,6 +2,7 @@ import 'package:flutter/material.dart';
 
 import '../../theme/hika_spacing.dart';
 import '../../widgets/hika_badge.dart';
+import '../../widgets/hika_bottom_sheet.dart';
 import '../../widgets/hika_button.dart';
 import '../../widgets/hika_dialog.dart';
 import '../../widgets/hika_icon.dart';
@@ -148,7 +149,8 @@ class SnackbarSection extends StatelessWidget {
   }
 }
 
-/// Overlays: buttons that open the confirm dialog, destructive and not.
+/// Overlays: buttons that open the confirm dialog (destructive and not) and
+/// the bottom sheet (short, and long with a fixed button).
 class OverlaysSection extends StatelessWidget {
   const OverlaysSection({super.key});
 
@@ -181,8 +183,45 @@ class OverlaysSection extends StatelessWidget {
               cancelLabel: 'رجوع',
             ),
           ),
+          HikaButton.secondary(
+            label: 'Sheet',
+            onPressed: () => showHikaBottomSheet<void>(
+              context,
+              title: 'المساعدة',
+              child: const _SheetRows(count: 2),
+            ),
+          ),
+          HikaButton.secondary(
+            label: 'Long sheet with button',
+            onPressed: () => showHikaBottomSheet<void>(
+              context,
+              title: 'اختر الفرع',
+              bottom: HikaButton.primary(
+                label: 'تأكيد',
+                onPressed: () => Navigator.of(context).pop(),
+                size: HikaButtonSize.large,
+              ),
+              child: const _SheetRows(count: 20),
+            ),
+          ),
         ],
       ),
     );
   }
 }
+
+/// Sample sheet body: [count] plain rows.
+class _SheetRows extends StatelessWidget {
+  const _SheetRows({required this.count});
+
+  final int count;
+
+  @override
+  Widget build(BuildContext context) {
+    return Column(
+      children: [
+        for (var i = 1; i <= count; i++) ListTile(title: Text('سطر رقم $i')),
+      ],
+    );
+  }
+}
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index 47d4acf..47c8fcb 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -133,5 +133,9 @@
   "snackbarUndo": "تراجع",
   "@snackbarUndo": {
     "description": "Action on a snackbar that undoes what was just done (e.g. removing an item)."
+  },
+  "sheetClose": "إغلاق",
+  "@sheetClose": {
+    "description": "Screen reader label of the close button in a bottom sheet header."
   }
 }
diff --git a/lib/core/widgets/hika_bottom_sheet.dart b/lib/core/widgets/hika_bottom_sheet.dart
new file mode 100644
index 0000000..f106974
--- /dev/null
+++ b/lib/core/widgets/hika_bottom_sheet.dart
@@ -0,0 +1,139 @@
+import 'package:flutter/material.dart';
+
+import '../l10n/generated/app_localizations.dart';
+import '../theme/hika_motion.dart';
+import '../theme/hika_radii.dart';
+import '../theme/hika_shadows.dart';
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import 'hika_icon.dart';
+import 'hika_pressable.dart';
+
+/// Shows a modal sheet with a handle, a [title], a close button and a
+/// scrolling [child] (design `HO-C-Overlays`).
+///
+/// It is at most 90 % of the screen high. [bottom] (usually a large
+/// `HikaButton`) stays fixed in a bar under the body. Closes by the close
+/// button, a drag down, a scrim tap or back, and returns what the sheet pops.
+Future<T?> showHikaBottomSheet<T>(
+  BuildContext context, {
+  required String title,
+  required Widget child,
+  Widget? bottom,
+}) => showModalBottomSheet<T>(
+  context: context,
+  // Height comes from the content, up to the 90 % cap below.
+  isScrollControlled: true,
+  constraints: BoxConstraints(
+    maxHeight: MediaQuery.sizeOf(context).height * _maxHeightRatio,
+  ),
+  barrierColor: context.colors.scrim,
+  // The box, radius and shadow are drawn by the body; no clip so the
+  // shadow shows.
+  backgroundColor: Colors.transparent,
+  elevation: 0,
+  clipBehavior: Clip.none,
+  sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
+      ? AnimationStyle.noAnimation
+      : const AnimationStyle(
+          duration: HikaMotion.slowIn,
+          reverseDuration: HikaMotion.slowOut,
+        ),
+  builder: (_) => _HikaBottomSheet(title: title, bottom: bottom, child: child),
+);
+
+const _maxHeightRatio = 0.9;
+
+class _HikaBottomSheet extends StatelessWidget {
+  const _HikaBottomSheet({
+    required this.title,
+    required this.bottom,
+    required this.child,
+  });
+
+  final String title;
+  final Widget? bottom;
+  final Widget child;
+
+  static const _handleWidth = 36.0;
+  static const _handleHeight = 4.0;
+
+  @override
+  Widget build(BuildContext context) {
+    final c = context.colors;
+    final bottom = this.bottom;
+
+    return DecoratedBox(
+      decoration: BoxDecoration(
+        color: c.surface,
+        borderRadius: const BorderRadius.vertical(
+          top: Radius.circular(HikaRadii.lg),
+        ),
+        boxShadow: HikaShadows.elevation2,
+      ),
+      child: SafeArea(
+        top: false,
+        child: Column(
+          mainAxisSize: MainAxisSize.min,
+          crossAxisAlignment: CrossAxisAlignment.stretch,
+          children: [
+            const SizedBox(height: HikaSpacing.sm),
+            // Decorative: drag works on the whole sheet, and screen readers
+            // use the close button.
+            Center(
+              child: Container(
+                width: _handleWidth,
+                height: _handleHeight,
+                decoration: BoxDecoration(
+                  color: c.borderStrong,
+                  borderRadius: BorderRadius.circular(HikaRadii.full),
+                ),
+              ),
+            ),
+            Padding(
+              padding: const EdgeInsetsDirectional.only(
+                start: HikaSpacing.lg,
+                end: HikaSpacing.xs,
+                top: HikaSpacing.sm,
+                bottom: HikaSpacing.xs,
+              ),
+              child: Row(
+                children: [
+                  Expanded(
+                    child: Semantics(
+                      header: true,
+                      child: Text(title, style: context.textStyles.h2),
+                    ),
+                  ),
+                  HikaPressable(
+                    onTap: () => Navigator.of(context).pop(),
+                    semanticLabel: AppLocalizations.of(context).sheetClose,
+                    builder: (context, _) => SizedBox.square(
+                      dimension: HikaSpacing.minTouchTarget,
+                      child: Center(
+                        child: HikaIcon(HikaIcons.close, color: c.textPrimary),
+                      ),
+                    ),
+                  ),
+                ],
+              ),
+            ),
+            Flexible(child: SingleChildScrollView(child: child)),
+            if (bottom != null)
+              Container(
+                height: HikaSpacing.fixedBottomBarHeight,
+                padding: const EdgeInsets.symmetric(
+                  horizontal: HikaSpacing.screenMargin,
+                ),
+                alignment: Alignment.center,
+                decoration: BoxDecoration(
+                  border: Border(top: BorderSide(color: c.border)),
+                ),
+                child: bottom,
+              ),
+          ],
+        ),
+      ),
+    );
+  }
+}
diff --git a/test/core/widgets/hika_bottom_sheet_test.dart b/test/core/widgets/hika_bottom_sheet_test.dart
new file mode 100644
index 0000000..76716ed
--- /dev/null
+++ b/test/core/widgets/hika_bottom_sheet_test.dart
@@ -0,0 +1,286 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_bottom_sheet.dart';
+
+void main() {
+  const colors = HikaColors.light;
+  const title = 'المساعدة';
+  const body = 'الاتصال بالمطعم';
+  const bottomLabel = 'تأكيد';
+  const screen = Size(400, 800);
+
+  late BuildContext context;
+
+  Future<void> pump(WidgetTester tester, {bool reduceMotion = false}) async {
+    tester.view.physicalSize = screen;
+    tester.view.devicePixelRatio = 1;
+    addTearDown(tester.view.reset);
+    await tester.pumpWidget(
+      MaterialApp(
+        theme: HikaTheme.light(),
+        locale: const Locale('ar'),
+        localizationsDelegates: AppLocalizations.localizationsDelegates,
+        supportedLocales: AppLocalizations.supportedLocales,
+        home: Builder(
+          builder: (outer) => MediaQuery(
+            data: MediaQuery.of(outer)
+                .copyWith(disableAnimations: reduceMotion),
+            child: Scaffold(
+              body: Builder(
+                builder: (inner) {
+                  context = inner;
+                  return const SizedBox.expand();
+                },
+              ),
+            ),
+          ),
+        ),
+      ),
+    );
+  }
+
+  // Not awaited before closing: the future completes only when the sheet
+  // closes.
+  Future<Object?> show({Widget? child, Widget? bottom}) => showHikaBottomSheet(
+    context,
+    title: title,
+    bottom: bottom,
+    child: child ?? const SizedBox(height: 100, child: Text(body)),
+  );
+
+  // A body taller than the screen.
+  const tallBody = Column(
+    children: [Text(body), SizedBox(height: 2000), Text('آخر السطر')],
+  );
+
+  Finder handle() => find.byWidgetPredicate(
+    (w) =>
+        w is Container &&
+        w.decoration is BoxDecoration &&
+        (w.decoration! as BoxDecoration).color == colors.borderStrong,
+  );
+
+  group('showHikaBottomSheet', () {
+    testWidgets('should show a 36 × 4 handle in borderStrong', (tester) async {
+      // Arrange
+      await pump(tester);
+
+      // Act
+      show().ignore();
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(tester.getSize(handle()), const Size(36, 4));
+    });
+
+    testWidgets('should show the title as a header', (tester) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+      await pump(tester);
+
+      // Act
+      show().ignore();
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(
+        tester.getSemantics(find.text(title)),
+        isSemantics(label: title, isHeader: true),
+      );
+      semantics.dispose();
+    });
+
+    testWidgets('should give the close button 48 and the label «إغلاق»', (
+      tester,
+    ) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+      await pump(tester);
+
+      // Act
+      show().ignore();
+      await tester.pumpAndSettle();
+
+      // Assert
+      final close = find.bySemanticsLabel('إغلاق');
+      expect(close, findsOneWidget);
+      expect(tester.getSize(close), const Size(48, 48));
+      expect(
+        tester.getSemantics(close),
+        isSemantics(label: 'إغلاق', isButton: true, hasTapAction: true),
+      );
+      semantics.dispose();
+    });
+
+    testWidgets('should close when close is tapped', (tester) async {
+      // Arrange
+      await pump(tester);
+      final result = show();
+      await tester.pumpAndSettle();
+
+      // Act
+      await tester.tap(find.bySemanticsLabel('إغلاق'));
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(find.text(title), findsNothing);
+      expect(await result, isNull);
+    });
+
+    testWidgets('should close when the scrim is tapped', (tester) async {
+      // Arrange
+      await pump(tester);
+      show().ignore();
+      await tester.pumpAndSettle();
+
+      // Act
+      await tester.tapAt(const Offset(200, 20));
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(find.text(title), findsNothing);
+    });
+
+    testWidgets('should close when dragged down', (tester) async {
+      // Arrange
+      await pump(tester);
+      show().ignore();
+      await tester.pumpAndSettle();
+
+      // Act
+      await tester.drag(find.text(title), const Offset(0, 400));
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(find.text(title), findsNothing);
+    });
+
+    testWidgets('should be at most 90 % of the screen high when the body is '
+        'taller', (tester) async {
+      // Arrange
+      await pump(tester);
+
+      // Act
+      show(child: tallBody).ignore();
+      await tester.pumpAndSettle();
+
+      // Assert
+      final sheet = tester.getRect(find.byType(BottomSheet));
+      expect(sheet.height, screen.height * 0.9);
+      expect(sheet.bottom, screen.height);
+    });
+
+    testWidgets('should scroll the body when it is taller than the sheet', (
+      tester,
+    ) async {
+      // Arrange
+      await pump(tester);
+      show(child: tallBody).ignore();
+      await tester.pumpAndSettle();
+
+      // Act
+      await tester.scrollUntilVisible(
+        find.text('آخر السطر'),
+        500,
+        scrollable: find.byType(Scrollable),
+      );
+
+      // Assert
+      expect(find.text('آخر السطر').hitTestable(), findsOneWidget);
+      expect(find.text(title).hitTestable(), findsOneWidget);
+    });
+
+    testWidgets(
+      'should keep the bottom widget visible while the body scrolls',
+      (tester) async {
+        // Arrange
+        await pump(tester);
+        show(child: tallBody, bottom: const Text(bottomLabel)).ignore();
+        await tester.pumpAndSettle();
+        final before = tester.getRect(find.text(bottomLabel));
+
+        // Act
+        await tester.drag(find.text(body), const Offset(0, -500));
+        await tester.pumpAndSettle();
+
+        // Assert
+        expect(find.text(body).hitTestable(), findsNothing);
+        expect(tester.getRect(find.text(bottomLabel)), before);
+        expect(before.bottom, lessThanOrEqualTo(screen.height));
+      },
+    );
+
+    testWidgets('should keep the bottom widget above the bottom safe area', (
+      tester,
+    ) async {
+      // Arrange
+      tester.view.padding = const FakeViewPadding(bottom: 34);
+      addTearDown(tester.view.resetPadding);
+      await pump(tester);
+
+      // Act
+      show(bottom: const Text(bottomLabel)).ignore();
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(tester.getRect(find.byType(BottomSheet)).bottom, screen.height);
+      expect(
+        tester.getRect(find.text(bottomLabel)).bottom,
+        lessThanOrEqualTo(screen.height - 34),
+      );
+    });
+
+    testWidgets('should take 300 ms to open', (tester) async {
+      // Arrange
+      await pump(tester);
+
+      // Act
+      show().ignore();
+      await tester.pump();
+      await tester.pump(const Duration(milliseconds: 290));
+      final openingAt290 = tester.hasRunningAnimations;
+      await tester.pump(const Duration(milliseconds: 20));
+
+      // Assert
+      expect(openingAt290, isTrue);
+      expect(tester.hasRunningAnimations, isFalse);
+    });
+
+    testWidgets('should take 200 ms to close', (tester) async {
+      // Arrange
+      await pump(tester);
+      show().ignore();
+      await tester.pumpAndSettle();
+
+      // Act
+      await tester.tap(find.bySemanticsLabel('إغلاق'));
+      await tester.pump();
+      await tester.pump(const Duration(milliseconds: 190));
+      final closingAt190 = tester.hasRunningAnimations;
+      await tester.pump(const Duration(milliseconds: 20));
+
+      // Assert
+      expect(closingAt190, isTrue);
+      expect(tester.hasRunningAnimations, isFalse);
+      expect(find.text(title), findsNothing);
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
