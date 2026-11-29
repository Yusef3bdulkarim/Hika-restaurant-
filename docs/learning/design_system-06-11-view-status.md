# design_system-06-11 — ViewStatus + HikaStatusView

## Problem
- Every data screen in E2+ needs the same switch: loading → skeleton, data → content, empty, offline, error. One shared status and one widget do it so screens do not repeat it

## Assumptions
- `HikaStatusView` never reads the data; the screen's `builder` does (plan decision 1)
- All params are required (`empty`, both offline messages): no silent default texts; every data screen must say what is empty and what needs the connection
- `refreshing` shows the content only; the screen wraps its list in `HikaRefresh` itself
- Offline bar margin 4 / 8 / 16 from `HO-C-Feedback` lives in `HikaStatusView`, not in the bar

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `enum ViewStatus` + nullable data (user's pick, plan decision 1) | `sealed ViewState<T>`; defer to the first Bloc | Data survives status changes (`copyWith(status:)`), one widget switches on it | The type allows `success` with null data → `hasContent` + Bloc tests guard it |
| `hasContent` as an exhaustive `switch` | `const {..}.contains(this)` | A new enum value breaks the build until it is placed | A bit longer |
| `WidgetBuilder builder` for content | `Widget child` | Content is built only when shown (no list built behind a skeleton) | A closure instead of a widget |
| Gallery picker = choice chips in a `Wrap` | `HikaSegmented` (plan) | 8 values do not fit a segmented control at 360 | Differs from the plan wording |
| Gallery test jumps the page (`position.jumpTo`) | `scrollUntilVisible` (drag) | A drag on a nested list (pull to refresh, status view) moved that list, not the page → the test never reached the last section | The test no longer drags like a user; it only checks build + overflow |
| `CLAUDE.md` A1: states are sealed, or one `final class` with a `ViewStatus` for data screens | Keep "sealed only" | Approved rule note; login / checkout keep sealed states | Two allowed shapes to choose from |

## Thinking steps
1. Map each of the 8 values to one widget from 06-08 / 06-09 / 06-10
2. Keep the widget dumb: no data, only status + builders
3. `offlineCached` = bar over content in a `Column` with `Expanded` (content keeps its own scroll)
4. Gallery: a live picker to see every status on one frame
5. Fix the gallery test helper when nested scrollables blocked it; prove with mutations it still fails on a missing section and on an overflow

## Files
- `lib/core/presentation/view_status.dart` — the enum + `hasContent`
- `lib/core/widgets/hika_status_view.dart` — status → widget
- `lib/core/dev/design_gallery/feedback_sections.dart` — `StatusViewSection` (chips + 560 frame)
- `lib/core/dev/design_gallery/design_gallery_page.dart` — section added
- `test/core/dev/design_gallery/design_gallery_page_test.dart` — `Status view` title, jump instead of drag
- `test/core/presentation/view_status_test.dart`, `test/core/widgets/hika_status_view_test.dart`
- `CLAUDE.md` — A1 rule wording

## Principles & patterns
- **Exhaustive `switch` on an enum** — `hasContent` and the widget — overkill never in Dart 3; it is the cheap safety net
- **Builder (lazy child)** — content built only when shown — overkill for a small static child
- **Single source of truth for UI states** — one status per screen — overkill for flows with steps (login, checkout): sealed states fit better

## Tests
- `should be true when success / refreshing / offlineCached` · `should be false when` the other 5 — `hasContent` per value
- `should show skeleton when initial / loading`
- `should show builder content when success / refreshing` (no offline bar)
- `should show offline bar above content when offlineCached` — bar message + order
- `should keep 4 above, 8 under and 16 beside the offline bar when offlineCached`
- `should show empty widget when empty`
- `should show OfflineFullScreen when offlineEmpty` (with `offlineMessage`) · `should show ErrorFullScreen when error`
- `should call onRetry when retry is tapped on offlineEmpty / error`
- Mutations killed: skeleton ↔ empty swap, margin 4 → 8, wrong offline message, retry not wired, `offlineCached` out of `hasContent`, missing gallery section, error block `Row` overflow
- Not tested: animations between statuses (none planned)

## Quiz
1. Why does `HikaStatusView` take a `WidgetBuilder` and not the data?
2. What can go wrong with `enum + nullable data` that a sealed state prevents, and how do we guard it?
3. Why does `offlineCached` need `Expanded` around the content?
4. Why did `scrollUntilVisible` get stuck in the gallery test, and why does `jumpTo` not?
5. When would you pick sealed states over a `ViewStatus` for a Bloc?

## Diff
````diff
diff --git a/lib/core/dev/design_gallery/design_gallery_page.dart b/lib/core/dev/design_gallery/design_gallery_page.dart
index 4604846..4eb1d6c 100644
--- a/lib/core/dev/design_gallery/design_gallery_page.dart
+++ b/lib/core/dev/design_gallery/design_gallery_page.dart
@@ -43,6 +43,7 @@ class DesignGalleryPage extends StatelessWidget {
           OverlaysSection(),
           SkeletonSection(),
           StatesSection(),
+          StatusViewSection(),
         ],
       ),
     );
diff --git a/lib/core/dev/design_gallery/feedback_sections.dart b/lib/core/dev/design_gallery/feedback_sections.dart
index 170d1a6..a719d59 100644
--- a/lib/core/dev/design_gallery/feedback_sections.dart
+++ b/lib/core/dev/design_gallery/feedback_sections.dart
@@ -1,16 +1,19 @@
 import 'package:flutter/material.dart';
 
+import '../../presentation/view_status.dart';
 import '../../theme/hika_radii.dart';
 import '../../theme/hika_spacing.dart';
 import '../../theme/theme_context.dart';
 import '../../widgets/hika_badge.dart';
 import '../../widgets/hika_bottom_sheet.dart';
 import '../../widgets/hika_button.dart';
+import '../../widgets/hika_choice_chip.dart';
 import '../../widgets/hika_dialog.dart';
 import '../../widgets/hika_icon.dart';
 import '../../widgets/hika_illustration.dart';
 import '../../widgets/hika_refresh.dart';
 import '../../widgets/hika_snackbar.dart';
+import '../../widgets/hika_status_view.dart';
 import '../../widgets/inline_alert.dart';
 import '../../widgets/inline_error_block.dart';
 import '../../widgets/offline_bar.dart';
@@ -346,6 +349,82 @@ class _RefreshDemo extends StatelessWidget {
   }
 }
 
+/// `HikaStatusView` in a screen-like frame; the chips pick the status.
+class StatusViewSection extends StatefulWidget {
+  const StatusViewSection({super.key});
+
+  @override
+  State<StatusViewSection> createState() => _StatusViewSectionState();
+}
+
+class _StatusViewSectionState extends State<StatusViewSection> {
+  var _status = ViewStatus.success;
+
+  static void _noop() {}
+
+  @override
+  Widget build(BuildContext context) {
+    return GallerySection(
+      title: 'Status view',
+      child: Column(
+        crossAxisAlignment: CrossAxisAlignment.stretch,
+        spacing: HikaSpacing.lg,
+        children: [
+          Wrap(
+            spacing: HikaSpacing.sm,
+            runSpacing: HikaSpacing.sm,
+            children: [
+              for (final status in ViewStatus.values)
+                HikaChoiceChip(
+                  label: status.name,
+                  selected: status == _status,
+                  onTap: () => setState(() => _status = status),
+                ),
+            ],
+          ),
+          _StateFrame(
+            height: 560,
+            child: HikaStatusView(
+              status: _status,
+              builder: (_) => ListView(
+                padding: const EdgeInsets.all(HikaSpacing.lg),
+                children: const [
+                  Text('بيتزا مارجريتا'),
+                  Text('فطير مشلتت'),
+                  Text('بيتزا خضار'),
+                ],
+              ),
+              skeleton: const Padding(
+                padding: EdgeInsets.all(HikaSpacing.lg),
+                child: HikaShimmer(
+                  child: Column(
+                    crossAxisAlignment: CrossAxisAlignment.start,
+                    spacing: HikaSpacing.sm,
+                    children: [
+                      SkeletonBox(width: 140, height: 14),
+                      SkeletonBox(height: 12),
+                      SkeletonBox(width: 64, height: 14),
+                    ],
+                  ),
+                ),
+              ),
+              empty: const EmptyState(
+                illustration: HikaIllustrations.emptyCart,
+                title: 'السلة فارغة',
+                message: 'ستظهر الأصناف هنا عند إضافتها',
+              ),
+              onRetry: _noop,
+              offlineMessage: 'تحتاج القائمة إلى اتصال بالإنترنت لتحميلها',
+              offlineCachedMessage:
+                  'لا يوجد اتصال بالإنترنت هذه آخر نسخة محفوظة من القائمة',
+            ),
+          ),
+        ],
+      ),
+    );
+  }
+}
+
 /// A screen-like frame: the states need a bounded height.
 class _StateFrame extends StatelessWidget {
   const _StateFrame({required this.height, required this.child});
diff --git a/lib/core/presentation/view_status.dart b/lib/core/presentation/view_status.dart
new file mode 100644
index 0000000..0bbe898
--- /dev/null
+++ b/lib/core/presentation/view_status.dart
@@ -0,0 +1,27 @@
+/// Where a data screen (list / details) is, shared by every feature. The Bloc
+/// state holds one [ViewStatus] next to nullable data; `HikaStatusView`
+/// picks the state widget for it.
+enum ViewStatus {
+  initial,
+  loading,
+  success,
+
+  /// Reloading with the old data still on screen.
+  refreshing,
+
+  /// Loaded, nothing to show.
+  empty,
+
+  /// No internet, the saved data is shown.
+  offlineCached,
+
+  /// No internet and nothing saved.
+  offlineEmpty,
+  error;
+
+  /// True when the screen shows its data, so the Bloc state must hold it.
+  bool get hasContent => switch (this) {
+    success || refreshing || offlineCached => true,
+    initial || loading || empty || offlineEmpty || error => false,
+  };
+}
diff --git a/lib/core/widgets/hika_status_view.dart b/lib/core/widgets/hika_status_view.dart
new file mode 100644
index 0000000..23d08a7
--- /dev/null
+++ b/lib/core/widgets/hika_status_view.dart
@@ -0,0 +1,67 @@
+import 'package:flutter/material.dart';
+
+import '../presentation/view_status.dart';
+import '../theme/hika_spacing.dart';
+import 'offline_bar.dart';
+import 'state_views.dart';
+
+/// Shows the right widget for a [ViewStatus]: [skeleton] while loading,
+/// [builder] when there is content (under an [OfflineBar] when offline),
+/// [empty], or the offline / error full screens with [onRetry].
+///
+/// It never reads the data: [builder] does. Needs a bounded height, like the
+/// full screens it shows.
+class HikaStatusView extends StatelessWidget {
+  const HikaStatusView({
+    required this.status,
+    required this.builder,
+    required this.skeleton,
+    required this.empty,
+    required this.onRetry,
+    required this.offlineMessage,
+    required this.offlineCachedMessage,
+    super.key,
+  });
+
+  final ViewStatus status;
+  final WidgetBuilder builder;
+  final Widget skeleton;
+  final Widget empty;
+  final VoidCallback onRetry;
+
+  /// Says what needs the connection (no internet, nothing saved).
+  final String offlineMessage;
+
+  /// Says the content is the saved copy (no internet).
+  final String offlineCachedMessage;
+
+  @override
+  Widget build(BuildContext context) {
+    return switch (status) {
+      ViewStatus.initial || ViewStatus.loading => skeleton,
+      ViewStatus.success || ViewStatus.refreshing => builder(context),
+      ViewStatus.offlineCached => Column(
+        crossAxisAlignment: CrossAxisAlignment.stretch,
+        children: [
+          // Design margin: 4 above, 8 under, screen margin on the sides.
+          Padding(
+            padding: const EdgeInsets.fromLTRB(
+              HikaSpacing.screenMargin,
+              HikaSpacing.xs,
+              HikaSpacing.screenMargin,
+              HikaSpacing.sm,
+            ),
+            child: OfflineBar(message: offlineCachedMessage),
+          ),
+          Expanded(child: builder(context)),
+        ],
+      ),
+      ViewStatus.empty => empty,
+      ViewStatus.offlineEmpty => OfflineFullScreen(
+        message: offlineMessage,
+        onRetry: onRetry,
+      ),
+      ViewStatus.error => ErrorFullScreen(onRetry: onRetry),
+    };
+  }
+}
diff --git a/test/core/dev/design_gallery/design_gallery_page_test.dart b/test/core/dev/design_gallery/design_gallery_page_test.dart
index ead02c9..63e8aca 100644
--- a/test/core/dev/design_gallery/design_gallery_page_test.dart
+++ b/test/core/dev/design_gallery/design_gallery_page_test.dart
@@ -29,6 +29,7 @@ void main() {
       'Overlays',
       'Skeleton',
       'States',
+      'Status view',
     ];
 
     // Smallest and largest supported widths, at the largest supported font scale.
@@ -65,18 +66,21 @@ void main() {
           // Assert: the list is lazy, so scroll to each section in turn.
           // A missing section fails the find; an overflow is reported as an exception.
           // Text fields have their own Scrollable, so name the page list's one.
+          // Jump instead of dragging: a drag that lands on a nested list
+          // (pull to refresh, status view) moves that list, not the page.
           final page = find
               .descendant(
                 of: find.byType(ListView),
                 matching: find.byType(Scrollable),
               )
               .first;
+          final position = tester.state<ScrollableState>(page).position;
           for (final title in sections) {
-            await tester.scrollUntilVisible(
-              find.text(title),
-              300,
-              scrollable: page,
-            );
+            while (find.text(title).evaluate().isEmpty &&
+                position.pixels < position.maxScrollExtent) {
+              position.jumpTo(position.pixels + 300);
+              await tester.pump();
+            }
             expect(find.text(title), findsOneWidget);
             expect(tester.takeException(), isNull, reason: title);
           }
diff --git a/test/core/presentation/view_status_test.dart b/test/core/presentation/view_status_test.dart
new file mode 100644
index 0000000..0ec4834
--- /dev/null
+++ b/test/core/presentation/view_status_test.dart
@@ -0,0 +1,30 @@
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/presentation/view_status.dart';
+
+void main() {
+  group('ViewStatus', () {
+    group('hasContent', () {
+      const withContent = {
+        ViewStatus.success,
+        ViewStatus.refreshing,
+        ViewStatus.offlineCached,
+      };
+
+      for (final status in withContent) {
+        test('should be true when ${status.name}', () {
+          // Arrange + Act + Assert
+          expect(status.hasContent, isTrue);
+        });
+      }
+
+      for (final status in ViewStatus.values.where(
+        (s) => !withContent.contains(s),
+      )) {
+        test('should be false when ${status.name}', () {
+          // Arrange + Act + Assert
+          expect(status.hasContent, isFalse);
+        });
+      }
+    });
+  });
+}
diff --git a/test/core/widgets/hika_status_view_test.dart b/test/core/widgets/hika_status_view_test.dart
new file mode 100644
index 0000000..e2f5f55
--- /dev/null
+++ b/test/core/widgets/hika_status_view_test.dart
@@ -0,0 +1,144 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/presentation/view_status.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_status_view.dart';
+import 'package:hika_app/core/widgets/offline_bar.dart';
+import 'package:hika_app/core/widgets/state_views.dart';
+
+void main() {
+  const content = Text('المحتوى');
+  const skeleton = Text('هيكل');
+  const empty = Text('فارغ');
+  const offlineMessage = 'تحتاج القائمة إلى اتصال بالإنترنت لتحميلها';
+  const offlineCachedMessage = 'هذه آخر نسخة محفوظة من القائمة';
+  const retry = 'إعادة المحاولة';
+
+  Future<void> pump(
+    WidgetTester tester,
+    ViewStatus status, {
+    VoidCallback? onRetry,
+  }) => tester.pumpWidget(
+    MaterialApp(
+      theme: HikaTheme.light(),
+      locale: const Locale('ar'),
+      localizationsDelegates: AppLocalizations.localizationsDelegates,
+      supportedLocales: AppLocalizations.supportedLocales,
+      home: Scaffold(
+        body: HikaStatusView(
+          status: status,
+          builder: (_) => content,
+          skeleton: skeleton,
+          empty: empty,
+          onRetry: onRetry ?? () {},
+          offlineMessage: offlineMessage,
+          offlineCachedMessage: offlineCachedMessage,
+        ),
+      ),
+    ),
+  );
+
+  group('HikaStatusView', () {
+    for (final status in [ViewStatus.initial, ViewStatus.loading]) {
+      testWidgets('should show skeleton when ${status.name}', (tester) async {
+        // Arrange + Act
+        await pump(tester, status);
+
+        // Assert
+        expect(find.byWidget(skeleton), findsOneWidget);
+        expect(find.byWidget(content), findsNothing);
+      });
+    }
+
+    for (final status in [ViewStatus.success, ViewStatus.refreshing]) {
+      testWidgets('should show builder content when ${status.name}', (
+        tester,
+      ) async {
+        // Arrange + Act
+        await pump(tester, status);
+
+        // Assert
+        expect(find.byWidget(content), findsOneWidget);
+        expect(find.byType(OfflineBar), findsNothing);
+      });
+    }
+
+    testWidgets('should show offline bar above content when offlineCached', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, ViewStatus.offlineCached);
+
+      // Assert
+      final bar = tester.widget<OfflineBar>(find.byType(OfflineBar));
+      expect(bar.message, offlineCachedMessage);
+      expect(
+        tester.getRect(find.byType(OfflineBar)).bottom,
+        lessThan(tester.getRect(find.byWidget(content)).top),
+      );
+    });
+
+    testWidgets('should keep 4 above, 8 under and 16 beside the offline bar '
+        'when offlineCached', (tester) async {
+      // Arrange + Act
+      await pump(tester, ViewStatus.offlineCached);
+
+      // Assert
+      final bar = tester.getRect(find.byType(OfflineBar));
+      expect(bar.top, 4);
+      expect(bar.left, 16);
+      expect(bar.right, 800 - 16);
+      expect(tester.getRect(find.byWidget(content)).top, bar.bottom + 8);
+    });
+
+    testWidgets('should show empty widget when empty', (tester) async {
+      // Arrange + Act
+      await pump(tester, ViewStatus.empty);
+
+      // Assert
+      expect(find.byWidget(empty), findsOneWidget);
+      expect(find.byWidget(content), findsNothing);
+    });
+
+    testWidgets('should show OfflineFullScreen when offlineEmpty', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, ViewStatus.offlineEmpty);
+
+      // Assert
+      final screen = tester.widget<OfflineFullScreen>(
+        find.byType(OfflineFullScreen),
+      );
+      expect(screen.message, offlineMessage);
+      expect(find.byWidget(content), findsNothing);
+    });
+
+    testWidgets('should show ErrorFullScreen when error', (tester) async {
+      // Arrange + Act
+      await pump(tester, ViewStatus.error);
+
+      // Assert
+      expect(find.byType(ErrorFullScreen), findsOneWidget);
+      expect(find.byWidget(content), findsNothing);
+    });
+
+    for (final status in [ViewStatus.offlineEmpty, ViewStatus.error]) {
+      testWidgets(
+        'should call onRetry when retry is tapped on ${status.name}',
+        (tester) async {
+          // Arrange
+          var retries = 0;
+          await pump(tester, status, onRetry: () => retries++);
+
+          // Act
+          await tester.tap(find.text(retry));
+
+          // Assert
+          expect(retries, 1);
+        },
+      );
+    }
+  });
+}
````
