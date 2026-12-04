# design_system-06-09 — `EmptyState` + `ErrorFullScreen` + `OfflineFullScreen`

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Screens need three big "nothing to show" layouts: empty (cart, orders), server error, and offline with nothing saved. All are illustration → title → message → one button, in two sizes.

## Assumptions
- Sizes from `M1-Feedback`: empty = illustration 120, `h2`, `bodySmall` `textSecondary`, gap 8, padding 20 × 24. Full screens = 140, `h1`, `body` `textSecondary`, gap 16, padding 32 × 24, and the design's extra 8 above the button (gap 24).
- The button hugs its label (design `padding 0 24`); our primary button pads 16, so it is 16 narrower per side than the mock.
- `ErrorFullScreen` texts default to the ARB keys; `OfflineFullScreen` takes the message (it says what needs the connection), title is fixed.
- New ARB keys follow the app-text rule: `retry`, `errorScreenTitle`, `errorScreenMessage` (no comma, no tashkeel), `offlineTitle`.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| One private `_StateLayout` (all sizes as params) + `_FullScreenLayout` for the shared 140 / `h1` / retry | 3 separate layouts · one public widget with a `size` enum | One place for order, centering, scroll and header; public API stays 3 clear widgets | 10 params on a private class |
| `Center(SingleChildScrollView(Column(min)))` | `LayoutBuilder` + `ConstrainedBox(minHeight)` | Centered when it fits, scrolls when big text doesn't; less code | Needs a bounded height (documented; gallery wraps each in a 320 / 560 frame) |
| `IntrinsicWidth` around `HikaButton.primary` | New `hug` option on `HikaButton` | Plan says don't touch other widgets; primary fills width by design elsewhere | `IntrinsicWidth` lays the button out twice (cheap, one button) |
| `assert` on `actionLabel` + `onAction` together | Two silent optionals | Same rule as alert and snackbar | Debug-only check |
| Padding 20 as a local const | New token | Off the scale, one use (plan assumption 8) | — |

## Thinking steps
1. Read the 3 boxes in `M1-Feedback`: offline 560 high, `padding 32 24`, `gap 16`, button `margin-top 8`; empty / error mock `padding 20 24`, `gap 8`. Plan puts error at the full size (`h1`, 140) like offline.
2. One layout, sizes as params; full screens share a second private wrapper.
3. Tests per piece, then 14 mutations (size, styles, color, button always on, no hug, wrong art, ignored title, dead retry ×2, no header, no scroll): all failed their test.
4. First hug test used `< half the screen`; the test font draws each glyph 15 wide, so it compared label + 2 × 16 instead.

## Files
- `lib/core/widgets/state_views.dart` — `EmptyState`, `ErrorFullScreen`, `OfflineFullScreen`, private `_FullScreenLayout`, `_StateLayout`
- `lib/core/l10n/app_ar.arb` — 4 keys + generated l10n
- `lib/core/dev/design_gallery/feedback_sections.dart` — `StatesSection` + private `_StateFrame`
- `lib/core/dev/design_gallery/design_gallery_page.dart` — adds the section; gallery overflow test lists `States`
- `test/core/widgets/state_views_test.dart` — 11 tests

## Principles & patterns
- **Public names, private engine** — callers read `EmptyState` / `OfflineFullScreen`; the shared layout stays private — overkill to make the layout public until a 4th state needs it.
- **Defaults from l10n, overrides from the caller** — `title ?? l10n.errorScreenTitle`.
- **Scroll as an overflow guard** — big fonts on small phones scroll instead of breaking.

## Tests
- `should show 120 illustration, h2 title and message when EmptyState` · `should hide the button when EmptyState has no action` · `should call onAction when the button is tapped` · `should hug the button label when there is room`.
- `should show 140 server error illustration and default texts when ErrorFullScreen` · `should use h1 title and body message` · `should call onRetry when retry is tapped`.
- `should show offline illustration, title and the given message` · `should call onRetry when retry is tapped` · `should mark the title as a header`.
- `should scroll instead of overflow at 130 % font on 360 × 640` — no exception, retry reachable by scroll.
- Not tested: paddings and gaps (const values, checked in the gallery).

## Quiz
1. Why does `EmptyState` crash when put straight into a `Column` inside a `ListView`? How does the gallery avoid it?
2. What does `IntrinsicWidth` do to `HikaButton.primary`, which wraps itself in `SizedBox(width: double.infinity)`?
3. Why is `OfflineFullScreen.message` required while `ErrorFullScreen.message` is optional?
4. Why `Center(SingleChildScrollView(...))` and not `SingleChildScrollView(Center(...))`?
5. Why did `void noop() {}` have to move out of `main()` for `const ErrorFullScreen(onRetry: noop)`?

## Diff

````diff
diff --git a/lib/core/dev/design_gallery/design_gallery_page.dart b/lib/core/dev/design_gallery/design_gallery_page.dart
index b22ed30..4604846 100644
--- a/lib/core/dev/design_gallery/design_gallery_page.dart
+++ b/lib/core/dev/design_gallery/design_gallery_page.dart
@@ -42,6 +42,7 @@ class DesignGalleryPage extends StatelessWidget {
           SnackbarSection(),
           OverlaysSection(),
           SkeletonSection(),
+          StatesSection(),
         ],
       ),
     );
diff --git a/lib/core/dev/design_gallery/feedback_sections.dart b/lib/core/dev/design_gallery/feedback_sections.dart
index 3364a5e..e4910c8 100644
--- a/lib/core/dev/design_gallery/feedback_sections.dart
+++ b/lib/core/dev/design_gallery/feedback_sections.dart
@@ -2,14 +2,17 @@ import 'package:flutter/material.dart';
 
 import '../../theme/hika_radii.dart';
 import '../../theme/hika_spacing.dart';
+import '../../theme/theme_context.dart';
 import '../../widgets/hika_badge.dart';
 import '../../widgets/hika_bottom_sheet.dart';
 import '../../widgets/hika_button.dart';
 import '../../widgets/hika_dialog.dart';
 import '../../widgets/hika_icon.dart';
+import '../../widgets/hika_illustration.dart';
 import '../../widgets/hika_snackbar.dart';
 import '../../widgets/inline_alert.dart';
 import '../../widgets/skeleton.dart';
+import '../../widgets/state_views.dart';
 import 'gallery_section.dart';
 
 /// Badges: the 4 tones with the design's examples, and count badges.
@@ -272,3 +275,65 @@ class SkeletonSection extends StatelessWidget {
     );
   }
 }
+
+/// Big states: the empty template, the error and offline full screens, each
+/// in a framed box of the design's height.
+class StatesSection extends StatelessWidget {
+  const StatesSection({super.key});
+
+  static void _noop() {}
+
+  @override
+  Widget build(BuildContext context) {
+    return const GallerySection(
+      title: 'States',
+      child: Column(
+        crossAxisAlignment: CrossAxisAlignment.stretch,
+        spacing: HikaSpacing.lg,
+        children: [
+          _StateFrame(
+            height: 320,
+            child: EmptyState(
+              illustration: HikaIllustrations.emptyCart,
+              title: 'السلة فارغة',
+              message: 'ستظهر الأصناف هنا عند إضافتها',
+              actionLabel: 'تصفح القائمة',
+              onAction: _noop,
+            ),
+          ),
+          _StateFrame(height: 560, child: ErrorFullScreen(onRetry: _noop)),
+          _StateFrame(
+            height: 560,
+            child: OfflineFullScreen(
+              message:
+                  'تحتاج القائمة إلى اتصال بالإنترنت لتحميلها أول مرة '
+                  'وستكتمل الصفحة تلقائيا عند عودة الاتصال',
+              onRetry: _noop,
+            ),
+          ),
+        ],
+      ),
+    );
+  }
+}
+
+/// A screen-like frame: the states need a bounded height.
+class _StateFrame extends StatelessWidget {
+  const _StateFrame({required this.height, required this.child});
+
+  final double height;
+  final Widget child;
+
+  @override
+  Widget build(BuildContext context) {
+    return Container(
+      height: height,
+      decoration: BoxDecoration(
+        color: context.colors.background,
+        border: Border.all(color: context.colors.border),
+        borderRadius: BorderRadius.circular(HikaRadii.lg),
+      ),
+      child: child,
+    );
+  }
+}
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index 499d15d..fda5e91 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -141,5 +141,21 @@
   "loadingLabel": "جار التحميل",
   "@loadingLabel": {
     "description": "Screen reader label of a skeleton block shown while content loads."
+  },
+  "retry": "إعادة المحاولة",
+  "@retry": {
+    "description": "Button that tries a failed load again."
+  },
+  "errorScreenTitle": "حدثت مشكلة من جهتنا",
+  "@errorScreenTitle": {
+    "description": "Default title of the full-screen server error state."
+  },
+  "errorScreenMessage": "المشكلة من جهتنا وغالبا تحل بإعادة المحاولة بعد دقيقة",
+  "@errorScreenMessage": {
+    "description": "Default message of the full-screen server error state."
+  },
+  "offlineTitle": "لا يوجد اتصال بالإنترنت",
+  "@offlineTitle": {
+    "description": "Title of the full-screen offline state (no saved data)."
   }
 }
diff --git a/lib/core/widgets/state_views.dart b/lib/core/widgets/state_views.dart
new file mode 100644
index 0000000..eb5cd5a
--- /dev/null
+++ b/lib/core/widgets/state_views.dart
@@ -0,0 +1,209 @@
+import 'package:flutter/material.dart';
+
+import '../l10n/generated/app_localizations.dart';
+import '../theme/hika_spacing.dart';
+import '../theme/theme_context.dart';
+import 'hika_button.dart';
+import 'hika_illustration.dart';
+
+/// "Nothing here yet" inside a screen (design `M1-Feedback`): a 120
+/// illustration, an `h2` title, one line, and a button for the first step.
+class EmptyState extends StatelessWidget {
+  const EmptyState({
+    required this.illustration,
+    required this.title,
+    required this.message,
+    this.actionLabel,
+    this.onAction,
+    super.key,
+  }) : assert(
+         (actionLabel == null) == (onAction == null),
+         'actionLabel and onAction go together',
+       );
+
+  final HikaIllustrations illustration;
+  final String title;
+  final String message;
+  final String? actionLabel;
+  final VoidCallback? onAction;
+
+  /// Off the spacing scale, from the design.
+  static const _verticalPadding = 20.0;
+
+  @override
+  Widget build(BuildContext context) {
+    final styles = context.textStyles;
+    return _StateLayout(
+      illustration: HikaIllustration(
+        illustration,
+        size: HikaIllustrationSize.inline,
+      ),
+      title: title,
+      titleStyle: styles.h2,
+      message: message,
+      messageStyle: styles.bodySmall,
+      padding: const EdgeInsets.symmetric(
+        horizontal: HikaSpacing.xl,
+        vertical: _verticalPadding,
+      ),
+      gap: HikaSpacing.sm,
+      buttonGap: HikaSpacing.sm,
+      actionLabel: actionLabel,
+      onAction: onAction,
+    );
+  }
+}
+
+/// Full-screen "something broke on our side" with a retry button. [title] and
+/// [message] default to the generic texts.
+class ErrorFullScreen extends StatelessWidget {
+  const ErrorFullScreen({
+    required this.onRetry,
+    this.title,
+    this.message,
+    super.key,
+  });
+
+  final VoidCallback onRetry;
+  final String? title;
+  final String? message;
+
+  @override
+  Widget build(BuildContext context) {
+    final l10n = AppLocalizations.of(context);
+    return _FullScreenLayout(
+      illustration: HikaIllustrations.serverError,
+      title: title ?? l10n.errorScreenTitle,
+      message: message ?? l10n.errorScreenMessage,
+      onRetry: onRetry,
+    );
+  }
+}
+
+/// Full-screen "no internet and nothing saved" with a retry button. The
+/// [message] says what needs the connection.
+class OfflineFullScreen extends StatelessWidget {
+  const OfflineFullScreen({
+    required this.message,
+    required this.onRetry,
+    super.key,
+  });
+
+  final String message;
+  final VoidCallback onRetry;
+
+  @override
+  Widget build(BuildContext context) {
+    return _FullScreenLayout(
+      illustration: HikaIllustrations.offline,
+      title: AppLocalizations.of(context).offlineTitle,
+      message: message,
+      onRetry: onRetry,
+    );
+  }
+}
+
+/// The 140 / `h1` / `body` size shared by the two full screens.
+class _FullScreenLayout extends StatelessWidget {
+  const _FullScreenLayout({
+    required this.illustration,
+    required this.title,
+    required this.message,
+    required this.onRetry,
+  });
+
+  final HikaIllustrations illustration;
+  final String title;
+  final String message;
+  final VoidCallback onRetry;
+
+  @override
+  Widget build(BuildContext context) {
+    final styles = context.textStyles;
+    return _StateLayout(
+      illustration: HikaIllustration(illustration),
+      title: title,
+      titleStyle: styles.h1,
+      message: message,
+      messageStyle: styles.body,
+      padding: const EdgeInsets.symmetric(
+        horizontal: HikaSpacing.xl,
+        vertical: HikaSpacing.xxl,
+      ),
+      gap: HikaSpacing.lg,
+      // The design adds 8 above the button.
+      buttonGap: HikaSpacing.xl,
+      actionLabel: AppLocalizations.of(context).retry,
+      onAction: onRetry,
+    );
+  }
+}
+
+/// Centered column that scrolls when big text does not fit. Needs a bounded
+/// height (a screen body, a tab view or a sized box), like any scroll view.
+class _StateLayout extends StatelessWidget {
+  const _StateLayout({
+    required this.illustration,
+    required this.title,
+    required this.titleStyle,
+    required this.message,
+    required this.messageStyle,
+    required this.padding,
+    required this.gap,
+    required this.buttonGap,
+    required this.actionLabel,
+    required this.onAction,
+  });
+
+  final Widget illustration;
+  final String title;
+  final TextStyle titleStyle;
+  final String message;
+  final TextStyle messageStyle;
+  final EdgeInsets padding;
+  final double gap;
+  final double buttonGap;
+  final String? actionLabel;
+  final VoidCallback? onAction;
+
+  @override
+  Widget build(BuildContext context) {
+    final actionLabel = this.actionLabel;
+    return Center(
+      child: SingleChildScrollView(
+        padding: padding,
+        child: Column(
+          mainAxisSize: MainAxisSize.min,
+          children: [
+            illustration,
+            SizedBox(height: gap),
+            Semantics(
+              header: true,
+              child: Text(
+                title,
+                style: titleStyle,
+                textAlign: TextAlign.center,
+              ),
+            ),
+            SizedBox(height: gap),
+            Text(
+              message,
+              style: messageStyle.copyWith(color: context.colors.textSecondary),
+              textAlign: TextAlign.center,
+            ),
+            if (actionLabel != null) ...[
+              SizedBox(height: buttonGap),
+              // Hugs its label (the primary button fills the width otherwise).
+              IntrinsicWidth(
+                child: HikaButton.primary(
+                  label: actionLabel,
+                  onPressed: onAction,
+                ),
+              ),
+            ],
+          ],
+        ),
+      ),
+    );
+  }
+}
diff --git a/test/core/dev/design_gallery/design_gallery_page_test.dart b/test/core/dev/design_gallery/design_gallery_page_test.dart
index ff9b5ae..ead02c9 100644
--- a/test/core/dev/design_gallery/design_gallery_page_test.dart
+++ b/test/core/dev/design_gallery/design_gallery_page_test.dart
@@ -28,6 +28,7 @@ void main() {
       'Snackbar',
       'Overlays',
       'Skeleton',
+      'States',
     ];
 
     // Smallest and largest supported widths, at the largest supported font scale.
diff --git a/test/core/widgets/state_views_test.dart b/test/core/widgets/state_views_test.dart
new file mode 100644
index 0000000..fcd5575
--- /dev/null
+++ b/test/core/widgets/state_views_test.dart
@@ -0,0 +1,254 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_spacing.dart';
+import 'package:hika_app/core/theme/hika_text_styles.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_button.dart';
+import 'package:hika_app/core/widgets/hika_illustration.dart';
+import 'package:hika_app/core/widgets/state_views.dart';
+
+void noop() {}
+
+void main() {
+  const colors = HikaColors.light;
+  final styles = HikaTheme.light().extension<HikaTextStyles>()!;
+  const title = 'السلة فارغة';
+  const message = 'ستظهر الأصناف هنا عند إضافتها';
+  const action = 'تصفح القائمة';
+  const offlineMessage =
+      'تحتاج القائمة إلى اتصال بالإنترنت لتحميلها أول مرة وستكتمل الصفحة '
+      'تلقائيا عند عودة الاتصال';
+  const retry = 'إعادة المحاولة';
+
+  Future<void> pump(
+    WidgetTester tester,
+    Widget child, {
+    Size size = const Size(375, 812),
+    double textScale = 1,
+  }) async {
+    tester.view.physicalSize = size;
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
+                .copyWith(textScaler: TextScaler.linear(textScale)),
+            child: Scaffold(body: child),
+          ),
+        ),
+      ),
+    );
+  }
+
+  TextStyle styleOf(WidgetTester tester, String text) =>
+      tester.widget<Text>(find.text(text)).style!;
+
+  HikaIllustration illustrationOf(WidgetTester tester) =>
+      tester.widget<HikaIllustration>(find.byType(HikaIllustration));
+
+  group('EmptyState', () {
+    testWidgets(
+      'should show 120 illustration, h2 title and message when EmptyState',
+      (tester) async {
+        // Arrange
+        const empty = EmptyState(
+          illustration: HikaIllustrations.emptyCart,
+          title: title,
+          message: message,
+        );
+
+        // Act
+        await pump(tester, empty);
+
+        // Assert
+        final art = illustrationOf(tester);
+        expect(art.illustration, HikaIllustrations.emptyCart);
+        expect(art.size, HikaIllustrationSize.inline);
+        expect(styleOf(tester, title).fontSize, styles.h2.fontSize);
+        expect(styleOf(tester, message).fontSize, styles.bodySmall.fontSize);
+        expect(styleOf(tester, message).color, colors.textSecondary);
+      },
+    );
+
+    testWidgets('should hide the button when EmptyState has no action', (
+      tester,
+    ) async {
+      // Arrange
+      const empty = EmptyState(
+        illustration: HikaIllustrations.emptyCart,
+        title: title,
+        message: message,
+      );
+
+      // Act
+      await pump(tester, empty);
+
+      // Assert
+      expect(find.byType(HikaButton), findsNothing);
+    });
+
+    testWidgets('should call onAction when the button is tapped', (
+      tester,
+    ) async {
+      // Arrange
+      var taps = 0;
+      await pump(
+        tester,
+        EmptyState(
+          illustration: HikaIllustrations.emptyCart,
+          title: title,
+          message: message,
+          actionLabel: action,
+          onAction: () => taps++,
+        ),
+      );
+
+      // Act
+      await tester.tap(find.text(action));
+
+      // Assert
+      expect(taps, 1);
+    });
+
+    testWidgets('should hug the button label when there is room', (
+      tester,
+    ) async {
+      // Arrange
+      const empty = EmptyState(
+        illustration: HikaIllustrations.emptyCart,
+        title: title,
+        message: message,
+        actionLabel: action,
+        onAction: noop,
+      );
+
+      // Act
+      await pump(tester, empty);
+
+      // Assert
+      // Label + the button's 16 padding on each side, not the 327 it could take.
+      final button = tester.getSize(find.byType(HikaButton));
+      final label = tester.getSize(find.text(action));
+      expect(button.width, label.width + 2 * HikaSpacing.lg);
+    });
+  });
+
+  group('ErrorFullScreen', () {
+    testWidgets('should show 140 server error illustration and default texts '
+        'when ErrorFullScreen', (tester) async {
+      // Arrange + Act
+      await pump(tester, const ErrorFullScreen(onRetry: noop));
+
+      // Assert
+      final art = illustrationOf(tester);
+      expect(art.illustration, HikaIllustrations.serverError);
+      expect(art.size, HikaIllustrationSize.screen);
+      expect(find.text('حدثت مشكلة من جهتنا'), findsOneWidget);
+      expect(
+        find.text('المشكلة من جهتنا وغالبا تحل بإعادة المحاولة بعد دقيقة'),
+        findsOneWidget,
+      );
+      expect(find.text(retry), findsOneWidget);
+    });
+
+    testWidgets('should use h1 title and body message', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const ErrorFullScreen(onRetry: noop, title: title, message: message),
+      );
+
+      // Assert
+      expect(styleOf(tester, title).fontSize, styles.h1.fontSize);
+      expect(styleOf(tester, message).fontSize, styles.body.fontSize);
+      expect(styleOf(tester, message).color, colors.textSecondary);
+    });
+
+    testWidgets('should call onRetry when retry is tapped', (tester) async {
+      // Arrange
+      var taps = 0;
+      await pump(tester, ErrorFullScreen(onRetry: () => taps++));
+
+      // Act
+      await tester.tap(find.text(retry));
+
+      // Assert
+      expect(taps, 1);
+    });
+  });
+
+  group('OfflineFullScreen', () {
+    testWidgets('should show offline illustration, title and the given '
+        'message', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const OfflineFullScreen(message: offlineMessage, onRetry: noop),
+      );
+
+      // Assert
+      final art = illustrationOf(tester);
+      expect(art.illustration, HikaIllustrations.offline);
+      expect(art.size, HikaIllustrationSize.screen);
+      expect(find.text('لا يوجد اتصال بالإنترنت'), findsOneWidget);
+      expect(find.text(offlineMessage), findsOneWidget);
+    });
+
+    testWidgets('should call onRetry when retry is tapped', (tester) async {
+      // Arrange
+      var taps = 0;
+      await pump(
+        tester,
+        OfflineFullScreen(message: offlineMessage, onRetry: () => taps++),
+      );
+
+      // Act
+      await tester.tap(find.text(retry));
+
+      // Assert
+      expect(taps, 1);
+    });
+
+    testWidgets('should mark the title as a header', (tester) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pump(
+        tester,
+        const OfflineFullScreen(message: offlineMessage, onRetry: noop),
+      );
+
+      // Assert
+      expect(
+        tester.getSemantics(find.text('لا يوجد اتصال بالإنترنت')),
+        isSemantics(label: 'لا يوجد اتصال بالإنترنت', isHeader: true),
+      );
+      semantics.dispose();
+    });
+
+    testWidgets('should scroll instead of overflow at 130 % font on '
+        '360 × 640', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const OfflineFullScreen(message: offlineMessage, onRetry: noop),
+        size: const Size(360, 640),
+        textScale: 1.3,
+      );
+
+      // Assert
+      expect(tester.takeException(), isNull);
+      await tester.scrollUntilVisible(find.text(retry), 100);
+      expect(find.text(retry).hitTestable(), findsOneWidget);
+    });
+  });
+}
````
