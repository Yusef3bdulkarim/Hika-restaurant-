import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_status_view.dart';
import 'package:hika_app/core/widgets/offline_bar.dart';
import 'package:hika_app/core/widgets/state_views.dart';

void main() {
  const content = Text('المحتوى');
  const skeleton = Text('هيكل');
  const empty = Text('فارغ');
  const offlineMessage = 'تحتاج القائمة إلى اتصال بالإنترنت لتحميلها';
  const offlineCachedMessage = 'هذه آخر نسخة محفوظة من القائمة';
  const retry = 'إعادة المحاولة';

  Future<void> pump(
    WidgetTester tester,
    ViewStatus status, {
    VoidCallback? onRetry,
    Widget child = content,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: HikaStatusView(
          status: status,
          builder: (_) => child,
          skeleton: skeleton,
          empty: empty,
          onRetry: onRetry ?? () {},
          offlineMessage: offlineMessage,
          offlineCachedMessage: offlineCachedMessage,
        ),
      ),
    ),
  );

  group('HikaStatusView', () {
    for (final status in [ViewStatus.initial, ViewStatus.loading]) {
      testWidgets('should show skeleton when ${status.name}', (tester) async {
        // Arrange + Act
        await pump(tester, status);

        // Assert
        expect(find.byWidget(skeleton), findsOneWidget);
        expect(find.byWidget(content), findsNothing);
      });
    }

    for (final status in [ViewStatus.success, ViewStatus.refreshing]) {
      testWidgets('should show builder content when ${status.name}', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, status);

        // Assert
        expect(find.byWidget(content), findsOneWidget);
        expect(find.byType(OfflineBar), findsNothing);
      });
    }

    testWidgets('should show offline bar above content when offlineCached', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, ViewStatus.offlineCached);

      // Assert
      final bar = tester.widget<OfflineBar>(find.byType(OfflineBar));
      expect(bar.message, offlineCachedMessage);
      expect(
        tester.getRect(find.byType(OfflineBar)).bottom,
        lessThan(tester.getRect(find.byWidget(content)).top),
      );
    });

    testWidgets('should keep 4 above, 8 under and 16 beside the offline bar '
        'when offlineCached', (tester) async {
      // Arrange + Act
      await pump(tester, ViewStatus.offlineCached);

      // Assert
      final bar = tester.getRect(find.byType(OfflineBar));
      expect(bar.top, 4);
      expect(bar.left, 16);
      expect(bar.right, 800 - 16);
      expect(tester.getRect(find.byWidget(content)).top, bar.bottom + 8);
    });

    testWidgets('should keep the content scroll when status goes from success '
        'to offlineCached', (tester) async {
      // Arrange: a long list scrolled down.
      final list = ListView(
        children: [for (var i = 0; i < 50; i++) Text('صنف $i')],
      );
      await pump(tester, ViewStatus.success, child: list);
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();
      final before = tester
          .state<ScrollableState>(find.byType(Scrollable))
          .position
          .pixels;

      // Act
      await pump(tester, ViewStatus.offlineCached, child: list);

      // Assert
      expect(before, greaterThan(0));
      expect(
        tester.state<ScrollableState>(find.byType(Scrollable)).position.pixels,
        before,
      );
    });

    testWidgets('should show empty widget when empty', (tester) async {
      // Arrange + Act
      await pump(tester, ViewStatus.empty);

      // Assert
      expect(find.byWidget(empty), findsOneWidget);
      expect(find.byWidget(content), findsNothing);
    });

    testWidgets('should show OfflineFullScreen when offlineEmpty', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, ViewStatus.offlineEmpty);

      // Assert
      final screen = tester.widget<OfflineFullScreen>(
        find.byType(OfflineFullScreen),
      );
      expect(screen.message, offlineMessage);
      expect(find.byWidget(content), findsNothing);
    });

    testWidgets('should show ErrorFullScreen when error', (tester) async {
      // Arrange + Act
      await pump(tester, ViewStatus.error);

      // Assert
      expect(find.byType(ErrorFullScreen), findsOneWidget);
      expect(find.byWidget(content), findsNothing);
    });

    for (final status in [ViewStatus.offlineEmpty, ViewStatus.error]) {
      testWidgets(
        'should call onRetry when retry is tapped on ${status.name}',
        (tester) async {
          // Arrange
          var retries = 0;
          await pump(tester, status, onRetry: () => retries++);

          // Act
          await tester.tap(find.text(retry));

          // Assert
          expect(retries, 1);
        },
      );
    }
  });
}
