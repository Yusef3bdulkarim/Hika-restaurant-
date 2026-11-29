import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_spacing.dart';
import 'package:hika_app/core/theme/hika_text_styles.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_illustration.dart';
import 'package:hika_app/core/widgets/state_views.dart';

void noop() {}

void main() {
  const colors = HikaColors.light;
  final styles = HikaTheme.light().extension<HikaTextStyles>()!;
  const title = 'السلة فارغة';
  const message = 'ستظهر الأصناف هنا عند إضافتها';
  const action = 'تصفح القائمة';
  const offlineMessage =
      'تحتاج القائمة إلى اتصال بالإنترنت لتحميلها أول مرة وستكتمل الصفحة '
      'تلقائيا عند عودة الاتصال';
  const retry = 'إعادة المحاولة';

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Size size = const Size(375, 812),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (outer) => MediaQuery(
            data: MediaQuery.of(outer)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: Scaffold(body: child),
          ),
        ),
      ),
    );
  }

  TextStyle styleOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!;

  HikaIllustration illustrationOf(WidgetTester tester) =>
      tester.widget<HikaIllustration>(find.byType(HikaIllustration));

  group('EmptyState', () {
    testWidgets(
      'should show 120 illustration, h2 title and message when EmptyState',
      (tester) async {
        // Arrange
        const empty = EmptyState(
          illustration: HikaIllustrations.emptyCart,
          title: title,
          message: message,
        );

        // Act
        await pump(tester, empty);

        // Assert
        final art = illustrationOf(tester);
        expect(art.illustration, HikaIllustrations.emptyCart);
        expect(art.size, HikaIllustrationSize.inline);
        expect(styleOf(tester, title).fontSize, styles.h2.fontSize);
        expect(styleOf(tester, message).fontSize, styles.bodySmall.fontSize);
        expect(styleOf(tester, message).color, colors.textSecondary);
      },
    );

    testWidgets('should hide the button when EmptyState has no action', (
      tester,
    ) async {
      // Arrange
      const empty = EmptyState(
        illustration: HikaIllustrations.emptyCart,
        title: title,
        message: message,
      );

      // Act
      await pump(tester, empty);

      // Assert
      expect(find.byType(HikaButton), findsNothing);
    });

    testWidgets('should call onAction when the button is tapped', (
      tester,
    ) async {
      // Arrange
      var taps = 0;
      await pump(
        tester,
        EmptyState(
          illustration: HikaIllustrations.emptyCart,
          title: title,
          message: message,
          actionLabel: action,
          onAction: () => taps++,
        ),
      );

      // Act
      await tester.tap(find.text(action));

      // Assert
      expect(taps, 1);
    });

    testWidgets('should hug the button label when there is room', (
      tester,
    ) async {
      // Arrange
      const empty = EmptyState(
        illustration: HikaIllustrations.emptyCart,
        title: title,
        message: message,
        actionLabel: action,
        onAction: noop,
      );

      // Act
      await pump(tester, empty);

      // Assert
      // Label + the button's 16 padding on each side, not the 327 it could take.
      final button = tester.getSize(find.byType(HikaButton));
      final label = tester.getSize(find.text(action));
      expect(button.width, label.width + 2 * HikaSpacing.lg);
    });
  });

  group('ErrorFullScreen', () {
    testWidgets('should show 140 server error illustration and default texts '
        'when ErrorFullScreen', (tester) async {
      // Arrange + Act
      await pump(tester, const ErrorFullScreen(onRetry: noop));

      // Assert
      final art = illustrationOf(tester);
      expect(art.illustration, HikaIllustrations.serverError);
      expect(art.size, HikaIllustrationSize.screen);
      expect(find.text('حدثت مشكلة من جهتنا'), findsOneWidget);
      expect(
        find.text('المشكلة من جهتنا وغالبا تحل بإعادة المحاولة بعد دقيقة'),
        findsOneWidget,
      );
      expect(find.text(retry), findsOneWidget);
    });

    testWidgets('should use h1 title and body message', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        const ErrorFullScreen(onRetry: noop, title: title, message: message),
      );

      // Assert
      expect(styleOf(tester, title).fontSize, styles.h1.fontSize);
      expect(styleOf(tester, message).fontSize, styles.body.fontSize);
      expect(styleOf(tester, message).color, colors.textSecondary);
    });

    testWidgets('should call onRetry when retry is tapped', (tester) async {
      // Arrange
      var taps = 0;
      await pump(tester, ErrorFullScreen(onRetry: () => taps++));

      // Act
      await tester.tap(find.text(retry));

      // Assert
      expect(taps, 1);
    });
  });

  group('OfflineFullScreen', () {
    testWidgets('should show offline illustration, title and the given '
        'message', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        const OfflineFullScreen(message: offlineMessage, onRetry: noop),
      );

      // Assert
      final art = illustrationOf(tester);
      expect(art.illustration, HikaIllustrations.offline);
      expect(art.size, HikaIllustrationSize.screen);
      expect(find.text('لا يوجد اتصال بالإنترنت'), findsOneWidget);
      expect(find.text(offlineMessage), findsOneWidget);
    });

    testWidgets('should call onRetry when retry is tapped', (tester) async {
      // Arrange
      var taps = 0;
      await pump(
        tester,
        OfflineFullScreen(message: offlineMessage, onRetry: () => taps++),
      );

      // Act
      await tester.tap(find.text(retry));

      // Assert
      expect(taps, 1);
    });

    testWidgets('should mark the title as a header', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(
        tester,
        const OfflineFullScreen(message: offlineMessage, onRetry: noop),
      );

      // Assert
      expect(
        tester.getSemantics(find.text('لا يوجد اتصال بالإنترنت')),
        isSemantics(label: 'لا يوجد اتصال بالإنترنت', isHeader: true),
      );
      semantics.dispose();
    });

    testWidgets('should scroll instead of overflow at 130 % font on '
        '360 × 640', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        const OfflineFullScreen(message: offlineMessage, onRetry: noop),
        size: const Size(360, 640),
        textScale: 1.3,
      );

      // Assert
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.text(retry), 100);
      expect(find.text(retry).hitTestable(), findsOneWidget);
    });
  });
}
