# design_system-06-10 — InlineErrorBlock + OfflineBar + HikaRefresh

## Problem
- The small states that live inside a working screen: one part failed (error block), no internet but saved data is shown (offline bar), and pull to refresh

## Assumptions
- Texts come from the caller (screen-specific), only «إعادة المحاولة» is the shared ARB key `retry` (from 06-09)
- The offline bar has no outer margin; the screen (or `HikaStatusView` in 06-11) places it under the app bar (design margin 4 16 8)
- The error block is not a live region (the plan and the design do not ask for it; the screen that shows it already moved focus or the user is looking at it)
- Pull to refresh shows Material's arc while dragging, not the design's arrow (plan assumption 6)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Error block: message + link in an `OverflowBar` | `Row` with `Expanded` text + link (overflowed at 360 / 130 %); `Flexible` on both (each gets half the width) | One line like the design when it fits, link drops under the message when it does not, no overflow at any font size | The link keeps its 12 side padding in the column case, so it sits 12 in from the text start |
| `HikaRefresh` = themed `RefreshIndicator` | Custom indicator with the design's arrow | Material gives the pull physics, semantics and the 40 circle with a shadow for free | Arc instead of arrow; elevation shadow, not the exact `elevation1` |
| Offline bar text = `caption` + `w500` inline | New 13/500 token | One use (plan assumption 8) | One local override |
| Padding 14 local const in the offline bar | Spacing token 14 | Off-scale design value, same as the inline alert | Two local 14s now (alert + bar) |

## Thinking steps
1. Read the rules from `HO-C-Feedback` (offline bar, newer) and `M1-Feedback` (error block, refresh)
2. Reuse what exists: `HikaLinkButton`, `HikaIcon`, `retry` ARB, tokens
3. Gallery test failed: in the test font every glyph is as wide as the font size, so «إعادة المحاولة» beside the message overflowed. On the device it fits, but at 200 % it would not → fixed the layout, not the test
4. Mutation check on each widget; `spaceBetween` survived → added a test that the link touches the end padding

## Files
- `lib/core/widgets/inline_error_block.dart` — surface box, border, error icon 22, message, retry link
- `lib/core/widgets/offline_bar.dart` — dark bar, offline icon 18, 13/500 white text, live region
- `lib/core/widgets/hika_refresh.dart` — `RefreshIndicator` with `primary` arc on `surface`
- `lib/core/dev/design_gallery/feedback_sections.dart` — the three in `StatesSection` (refresh in a 160 frame)
- `test/core/widgets/inline_error_block_test.dart`, `offline_bar_test.dart`, `hika_refresh_test.dart`

## Principles & patterns
- **Adaptive layout (`OverflowBar`)** — row when it fits, column when not — overkill when the content has a fixed short size
- **Thin wrapper over a framework widget** — `HikaRefresh` only sets colors so screens never repeat them — overkill if used once
- **Live region** — offline bar is announced when it appears — wrong for content that changes often (would spam the screen reader)

## Tests
- `should show error icon, message and retry link` — icon, size, colors and the shared ARB label
- `should use surface bg, border and md radius` — the box from the design
- `should put retry beside the message when both fit` — same line, at the end edge (text shrunk: test font is wide)
- `should put retry under the message when both do not fit` — 300 wide at 130 %, no overflow
- `should call onRetry when retry is tapped`
- `should use textPrimary bg, md radius and the offline icon` · `should show the message in 13 / 500 white` · `should be a live region with the message`
- `should use primary arc on a surface circle` · `should call onRefresh when pulled` (fling down)
- Not tested: Material's refresh arc drawing and drag physics (framework code)
- Mutations killed: live region off, bar color, text weight, arc color, onRefresh, `OverflowBar` → `Row`, `spaceBetween` → `start`, onRetry, border color

## Quiz
1. Why does a `Row` with `Expanded(message)` + link overflow at big fonts, and how does `OverflowBar` avoid it?
2. Why would `Flexible` on both children not fix it well?
3. Why is the link 17 px (not 16) from the block edge?
4. Why must the child of `HikaRefresh` use `AlwaysScrollableScrollPhysics` when its content may be short?
5. When would making the error block a live region be a bad idea?

## Diff
````diff
diff --git a/lib/core/dev/design_gallery/feedback_sections.dart b/lib/core/dev/design_gallery/feedback_sections.dart
index e4910c8..170d1a6 100644
--- a/lib/core/dev/design_gallery/feedback_sections.dart
+++ b/lib/core/dev/design_gallery/feedback_sections.dart
@@ -9,8 +9,11 @@ import '../../widgets/hika_button.dart';
 import '../../widgets/hika_dialog.dart';
 import '../../widgets/hika_icon.dart';
 import '../../widgets/hika_illustration.dart';
+import '../../widgets/hika_refresh.dart';
 import '../../widgets/hika_snackbar.dart';
 import '../../widgets/inline_alert.dart';
+import '../../widgets/inline_error_block.dart';
+import '../../widgets/offline_bar.dart';
 import '../../widgets/skeleton.dart';
 import '../../widgets/state_views.dart';
 import 'gallery_section.dart';
@@ -276,8 +279,9 @@ class SkeletonSection extends StatelessWidget {
   }
 }
 
-/// Big states: the empty template, the error and offline full screens, each
-/// in a framed box of the design's height.
+/// States: the small ones inside a working screen (offline bar, error block,
+/// pull to refresh), then the empty template, the error and offline full
+/// screens, each in a framed box of the design's height.
 class StatesSection extends StatelessWidget {
   const StatesSection({super.key});
 
@@ -291,6 +295,11 @@ class StatesSection extends StatelessWidget {
         crossAxisAlignment: CrossAxisAlignment.stretch,
         spacing: HikaSpacing.lg,
         children: [
+          OfflineBar(
+            message: 'لا يوجد اتصال بالإنترنت هذه آخر نسخة محفوظة من القائمة',
+          ),
+          InlineErrorBlock(message: 'تعذر تحميل العروض', onRetry: _noop),
+          _StateFrame(height: 160, child: _RefreshDemo()),
           _StateFrame(
             height: 320,
             child: EmptyState(
@@ -317,6 +326,26 @@ class StatesSection extends StatelessWidget {
   }
 }
 
+/// A short list to pull down; the refresh takes 1 s.
+class _RefreshDemo extends StatelessWidget {
+  const _RefreshDemo();
+
+  static Future<void> _refresh() =>
+      Future<void>.delayed(const Duration(seconds: 1));
+
+  @override
+  Widget build(BuildContext context) {
+    return HikaRefresh(
+      onRefresh: _refresh,
+      child: ListView(
+        physics: const AlwaysScrollableScrollPhysics(),
+        padding: const EdgeInsets.all(HikaSpacing.lg),
+        children: const [Text('اسحب لأسفل للتحديث')],
+      ),
+    );
+  }
+}
+
 /// A screen-like frame: the states need a bounded height.
 class _StateFrame extends StatelessWidget {
   const _StateFrame({required this.height, required this.child});
diff --git a/lib/core/widgets/hika_refresh.dart b/lib/core/widgets/hika_refresh.dart
new file mode 100644
index 0000000..0c94c7f
--- /dev/null
+++ b/lib/core/widgets/hika_refresh.dart
@@ -0,0 +1,24 @@
+import 'package:flutter/material.dart';
+
+import '../theme/theme_context.dart';
+
+/// Pull to refresh (design `M1-Feedback`): a white circle with a `primary`
+/// arc, the old content stays on screen. [child] must be a scroll view that
+/// can always be pulled (`AlwaysScrollableScrollPhysics` when it may be short).
+class HikaRefresh extends StatelessWidget {
+  const HikaRefresh({required this.onRefresh, required this.child, super.key});
+
+  final RefreshCallback onRefresh;
+  final Widget child;
+
+  @override
+  Widget build(BuildContext context) {
+    final c = context.colors;
+    return RefreshIndicator(
+      onRefresh: onRefresh,
+      color: c.primary,
+      backgroundColor: c.surface,
+      child: child,
+    );
+  }
+}
diff --git a/lib/core/widgets/inline_error_block.dart b/lib/core/widgets/inline_error_block.dart
new file mode 100644
index 0000000..f5d7851
--- /dev/null
+++ b/lib/core/widgets/inline_error_block.dart
@@ -0,0 +1,61 @@
+import 'package:flutter/material.dart';
+
+import '../l10n/generated/app_localizations.dart';
+import '../theme/hika_radii.dart';
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import 'hika_icon.dart';
+import 'hika_link_button.dart';
+
+/// One part of a working screen failed to load (design `M1-Feedback`): error
+/// icon, [message] and a «إعادة المحاولة» link that calls [onRetry].
+class InlineErrorBlock extends StatelessWidget {
+  const InlineErrorBlock({
+    required this.message,
+    required this.onRetry,
+    super.key,
+  });
+
+  final String message;
+  final VoidCallback onRetry;
+
+  static const _iconSize = 22.0;
+
+  @override
+  Widget build(BuildContext context) {
+    final c = context.colors;
+    return Container(
+      padding: const EdgeInsets.all(HikaSpacing.lg),
+      decoration: BoxDecoration(
+        color: c.surface,
+        border: Border.all(color: c.border),
+        borderRadius: BorderRadius.circular(HikaRadii.md),
+      ),
+      child: Row(
+        spacing: HikaSpacing.md,
+        children: [
+          HikaIcon(HikaIcons.error, size: _iconSize, color: c.errorFg),
+          Expanded(
+            // Message and link on one line (design); the link goes under the
+            // message when both do not fit (long message or big font).
+            child: OverflowBar(
+              alignment: MainAxisAlignment.spaceBetween,
+              children: [
+                Text(
+                  message,
+                  style: context.textStyles.bodySmall.copyWith(
+                    color: c.textPrimary,
+                  ),
+                ),
+                HikaLinkButton(
+                  label: AppLocalizations.of(context).retry,
+                  onPressed: onRetry,
+                ),
+              ],
+            ),
+          ),
+        ],
+      ),
+    );
+  }
+}
diff --git a/lib/core/widgets/offline_bar.dart b/lib/core/widgets/offline_bar.dart
new file mode 100644
index 0000000..25ba120
--- /dev/null
+++ b/lib/core/widgets/offline_bar.dart
@@ -0,0 +1,55 @@
+import 'package:flutter/material.dart';
+
+import '../theme/hika_radii.dart';
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import 'hika_icon.dart';
+
+/// "No internet, this is the saved copy" (design `HO-C-Feedback`). Sits under
+/// the app bar, above content that still works. Read by screen readers when
+/// it appears.
+class OfflineBar extends StatelessWidget {
+  const OfflineBar({required this.message, super.key});
+
+  final String message;
+
+  static const _iconSize = 18.0;
+
+  // Design value, off the 4 scale (also local in the inline alert).
+  static const _horizontalPadding = 14.0;
+
+  @override
+  Widget build(BuildContext context) {
+    final c = context.colors;
+    return Semantics(
+      container: true,
+      liveRegion: true,
+      child: Container(
+        padding: const EdgeInsets.symmetric(
+          horizontal: _horizontalPadding,
+          vertical: HikaSpacing.sm,
+        ),
+        decoration: BoxDecoration(
+          color: c.textPrimary,
+          borderRadius: BorderRadius.circular(HikaRadii.md),
+        ),
+        child: Row(
+          spacing: HikaSpacing.sm,
+          children: [
+            HikaIcon(HikaIcons.offline, size: _iconSize, color: c.onPrimary),
+            Expanded(
+              child: Text(
+                message,
+                // Design: 13 / 500, the one use of this weight on caption.
+                style: context.textStyles.caption.copyWith(
+                  fontWeight: FontWeight.w500,
+                  color: c.onPrimary,
+                ),
+              ),
+            ),
+          ],
+        ),
+      ),
+    );
+  }
+}
diff --git a/test/core/widgets/hika_refresh_test.dart b/test/core/widgets/hika_refresh_test.dart
new file mode 100644
index 0000000..70fe236
--- /dev/null
+++ b/test/core/widgets/hika_refresh_test.dart
@@ -0,0 +1,53 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_refresh.dart';
+
+void main() {
+  const colors = HikaColors.light;
+  const item = 'عنصر';
+
+  Future<void> pump(WidgetTester tester, RefreshCallback onRefresh) =>
+      tester.pumpWidget(
+        MaterialApp(
+          theme: HikaTheme.light(),
+          home: Scaffold(
+            body: HikaRefresh(
+              onRefresh: onRefresh,
+              child: ListView(
+                physics: const AlwaysScrollableScrollPhysics(),
+                children: const [Text(item)],
+              ),
+            ),
+          ),
+        ),
+      );
+
+  group('HikaRefresh', () {
+    testWidgets('should use primary arc on a surface circle', (tester) async {
+      // Arrange + Act
+      await pump(tester, () async {});
+
+      // Assert
+      final indicator = tester.widget<RefreshIndicator>(
+        find.byType(RefreshIndicator),
+      );
+      expect(indicator.color, colors.primary);
+      expect(indicator.backgroundColor, colors.surface);
+    });
+
+    testWidgets('should call onRefresh when pulled', (tester) async {
+      // Arrange
+      var refreshes = 0;
+      await pump(tester, () async => refreshes++);
+
+      // Act
+      await tester.fling(find.text(item), const Offset(0, 300), 1000);
+      await tester.pumpAndSettle();
+
+      // Assert
+      expect(refreshes, 1);
+    });
+  });
+}
diff --git a/test/core/widgets/inline_error_block_test.dart b/test/core/widgets/inline_error_block_test.dart
new file mode 100644
index 0000000..8484030
--- /dev/null
+++ b/test/core/widgets/inline_error_block_test.dart
@@ -0,0 +1,125 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_icon.dart';
+import 'package:hika_app/core/widgets/hika_link_button.dart';
+import 'package:hika_app/core/widgets/inline_error_block.dart';
+
+void main() {
+  const colors = HikaColors.light;
+  const message = 'تعذر تحميل العروض';
+  const retry = 'إعادة المحاولة';
+
+  Future<void> pump(
+    WidgetTester tester, {
+    VoidCallback? onRetry,
+    double width = 343,
+    double textScale = 1,
+  }) => tester.pumpWidget(
+    MaterialApp(
+      theme: HikaTheme.light(),
+      locale: const Locale('ar'),
+      localizationsDelegates: AppLocalizations.localizationsDelegates,
+      supportedLocales: AppLocalizations.supportedLocales,
+      home: Builder(
+        builder: (outer) => MediaQuery(
+          data: MediaQuery.of(outer)
+              .copyWith(textScaler: TextScaler.linear(textScale)),
+          child: Center(
+            child: SizedBox(
+              width: width,
+              child: InlineErrorBlock(
+                message: message,
+                onRetry: onRetry ?? () {},
+              ),
+            ),
+          ),
+        ),
+      ),
+    ),
+  );
+
+  group('InlineErrorBlock', () {
+    testWidgets('should show error icon, message and retry link', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester);
+
+      // Assert
+      final icon = tester.widget<HikaIcon>(find.byType(HikaIcon));
+      expect(icon.icon, HikaIcons.error);
+      expect(icon.size, 22);
+      expect(icon.color, colors.errorFg);
+      final text = tester.widget<Text>(find.text(message));
+      expect(text.style!.fontSize, 14);
+      expect(text.style!.fontWeight, FontWeight.w400);
+      expect(text.style!.color, colors.textPrimary);
+      final link = tester.widget<HikaLinkButton>(find.byType(HikaLinkButton));
+      expect(link.label, retry);
+      expect(link.onDark, isFalse);
+    });
+
+    testWidgets('should use surface bg, border and md radius', (tester) async {
+      // Arrange + Act
+      await pump(tester);
+
+      // Assert
+      final box = tester.widget<Container>(
+        find.descendant(
+          of: find.byType(InlineErrorBlock),
+          matching: find.byType(Container),
+        ),
+      );
+      final decoration = box.decoration! as BoxDecoration;
+      expect(decoration.color, colors.surface);
+      expect(decoration.border, Border.all(color: colors.border));
+      expect(decoration.borderRadius, BorderRadius.circular(12));
+      expect(box.padding, const EdgeInsets.all(16));
+    });
+
+    testWidgets('should put retry beside the message when both fit', (
+      tester,
+    ) async {
+      // Arrange + Act: the test font draws each glyph 14 wide, so shrink it.
+      await pump(tester, textScale: 0.5);
+
+      // Assert
+      final messageBox = tester.getRect(find.text(message));
+      final linkBox = tester.getRect(find.text(retry));
+      expect(linkBox.center.dy, closeTo(messageBox.center.dy, 0.5));
+      expect(linkBox.right, lessThan(messageBox.left)); // RTL: link at the end
+      // The link touches the end padding (left in RTL): border 1 + padding 16.
+      final block = tester.getRect(find.byType(InlineErrorBlock));
+      expect(tester.getRect(find.byType(HikaLinkButton)).left, block.left + 17);
+    });
+
+    testWidgets('should put retry under the message when both do not fit', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, width: 300, textScale: 1.3);
+
+      // Assert
+      expect(tester.takeException(), isNull);
+      expect(
+        tester.getRect(find.text(retry)).top,
+        greaterThanOrEqualTo(tester.getRect(find.text(message)).bottom),
+      );
+    });
+
+    testWidgets('should call onRetry when retry is tapped', (tester) async {
+      // Arrange
+      var taps = 0;
+      await pump(tester, onRetry: () => taps++);
+
+      // Act
+      await tester.tap(find.text(retry));
+
+      // Assert
+      expect(taps, 1);
+    });
+  });
+}
diff --git a/test/core/widgets/offline_bar_test.dart b/test/core/widgets/offline_bar_test.dart
new file mode 100644
index 0000000..1765113
--- /dev/null
+++ b/test/core/widgets/offline_bar_test.dart
@@ -0,0 +1,73 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_icon.dart';
+import 'package:hika_app/core/widgets/offline_bar.dart';
+
+void main() {
+  const colors = HikaColors.light;
+  const message = 'لا يوجد اتصال بالإنترنت هذه آخر نسخة محفوظة من القائمة';
+
+  Future<void> pump(WidgetTester tester) => tester.pumpWidget(
+    MaterialApp(
+      theme: HikaTheme.light(),
+      home: const Directionality(
+        textDirection: TextDirection.rtl,
+        child: Center(
+          child: SizedBox(width: 343, child: OfflineBar(message: message)),
+        ),
+      ),
+    ),
+  );
+
+  group('OfflineBar', () {
+    testWidgets('should use textPrimary bg, md radius and the offline icon', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester);
+
+      // Assert
+      final box = tester.widget<Container>(
+        find.descendant(
+          of: find.byType(OfflineBar),
+          matching: find.byType(Container),
+        ),
+      );
+      final decoration = box.decoration! as BoxDecoration;
+      expect(decoration.color, colors.textPrimary);
+      expect(decoration.borderRadius, BorderRadius.circular(12));
+      expect(
+        box.padding,
+        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
+      );
+      final icon = tester.widget<HikaIcon>(find.byType(HikaIcon));
+      expect(icon.icon, HikaIcons.offline);
+      expect(icon.size, 18);
+      expect(icon.color, colors.onPrimary);
+    });
+
+    testWidgets('should show the message in 13 / 500 white', (tester) async {
+      // Arrange + Act
+      await pump(tester);
+
+      // Assert
+      final style = tester.widget<Text>(find.text(message)).style!;
+      expect(style.fontSize, 13);
+      expect(style.fontWeight, FontWeight.w500);
+      expect(style.color, colors.onPrimary);
+    });
+
+    testWidgets('should be a live region with the message', (tester) async {
+      // Arrange + Act
+      await pump(tester);
+
+      // Assert
+      expect(
+        tester.getSemantics(find.text(message)),
+        isSemantics(label: message, isLiveRegion: true),
+      );
+    });
+  });
+}
````
