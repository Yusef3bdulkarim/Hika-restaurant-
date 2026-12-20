import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_spacing.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_bottom_sheet.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_search_field.dart';

void main() {
  const colors = HikaColors.light;
  const title = 'المساعدة';
  const body = 'الاتصال بالمطعم';
  const bottomLabel = 'تأكيد';
  const screen = Size(400, 800);

  late BuildContext context;

  Future<void> pump(WidgetTester tester, {bool reduceMotion = false}) async {
    tester.view.physicalSize = screen;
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
                .copyWith(disableAnimations: reduceMotion),
            child: Scaffold(
              body: Builder(
                builder: (inner) {
                  context = inner;
                  return const SizedBox.expand();
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Not awaited before closing: the future completes only when the sheet
  // closes.
  Future<Object?> show({Widget? child, Widget? bottom}) => showHikaBottomSheet(
    context,
    title: title,
    bottom: bottom,
    child: child ?? const SizedBox(height: 100, child: Text(body)),
  );

  Future<Object?> showUntitled() => showHikaBottomSheet(
    context,
    child: const SizedBox(height: 100, child: Text(body)),
  );

  String row(int n) => 'منطقة $n';

  // The areas sheet: a search field over a list of rows.
  Future<Object?> showList({required int rows, Widget? bottom}) {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    return showHikaBottomSheet(
      context,
      title: title,
      header: HikaSearchField(
        semanticLabel: 'ابحث عن منطقتك',
        controller: controller,
      ),
      fillHeight: true,
      bottom: bottom,
      child: Column(
        children: [
          for (var n = 1; n <= rows; n++)
            SizedBox(height: 56, child: Text(row(n))),
        ],
      ),
    );
  }

  final field = find.byType(HikaSearchField);

  const keyboard = 300.0;

  Future<void> setKeyboard(WidgetTester tester, double height) async {
    tester.view.viewInsets = FakeViewPadding(bottom: height);
    await tester.pumpAndSettle();
  }

  // The white box of the sheet.
  Finder sheetBox() => find.byWidgetPredicate(
    (w) =>
        w is Container &&
        w.decoration is BoxDecoration &&
        (w.decoration! as BoxDecoration).color == colors.surface,
  );

  // A body taller than the screen.
  const tallBody = Column(
    children: [Text(body), SizedBox(height: 2000), Text('آخر السطر')],
  );

  Finder handle() => find.byWidgetPredicate(
    (w) =>
        w is Container &&
        w.decoration is BoxDecoration &&
        (w.decoration! as BoxDecoration).color == colors.borderStrong,
  );

  group('showHikaBottomSheet', () {
    testWidgets('should name the route with the title', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();
      await pump(tester);

      // Act
      show().ignore();
      await tester.pumpAndSettle();

      // Assert
      expect(
        tester.getSemantics(find.text(title)),
        isSemantics(label: title, isHeader: true, namesRoute: true),
      );
      semantics.dispose();
    });

    testWidgets('should show a 36 × 4 handle in borderStrong', (tester) async {
      // Arrange
      await pump(tester);

      // Act
      show().ignore();
      await tester.pumpAndSettle();

      // Assert
      expect(tester.getSize(handle()), const Size(36, 4));
    });

    testWidgets('should show the title as a header', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();
      await pump(tester);

      // Act
      show().ignore();
      await tester.pumpAndSettle();

      // Assert
      expect(
        tester.getSemantics(find.text(title)),
        isSemantics(label: title, isHeader: true),
      );
      semantics.dispose();
    });

    testWidgets('should give the close button 48 and the label «إغلاق»', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();
      await pump(tester);

      // Act
      show().ignore();
      await tester.pumpAndSettle();

      // Assert
      final close = find.bySemanticsLabel('إغلاق');
      expect(close, findsOneWidget);
      expect(tester.getSize(close), const Size(48, 48));
      expect(
        tester.getSemantics(close),
        isSemantics(label: 'إغلاق', isButton: true, hasTapAction: true),
      );
      semantics.dispose();
    });

    testWidgets('should close when close is tapped', (tester) async {
      // Arrange
      await pump(tester);
      final result = show();
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.bySemanticsLabel('إغلاق'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(title), findsNothing);
      expect(await result, isNull);
    });

    testWidgets('should close when the scrim is tapped', (tester) async {
      // Arrange
      await pump(tester);
      show().ignore();
      await tester.pumpAndSettle();

      // Act
      await tester.tapAt(const Offset(200, 20));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(title), findsNothing);
    });

    testWidgets('should close when dragged down', (tester) async {
      // Arrange
      await pump(tester);
      show().ignore();
      await tester.pumpAndSettle();

      // Act
      await tester.drag(find.text(title), const Offset(0, 400));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(title), findsNothing);
    });

    testWidgets('should be at most 90 % of the screen high when the body is '
        'taller', (tester) async {
      // Arrange
      await pump(tester);

      // Act
      show(child: tallBody).ignore();
      await tester.pumpAndSettle();

      // Assert
      final sheet = tester.getRect(find.byType(BottomSheet));
      expect(sheet.height, screen.height * 0.9);
      expect(sheet.bottom, screen.height);
    });

    testWidgets('should scroll the body when it is taller than the sheet', (
      tester,
    ) async {
      // Arrange
      await pump(tester);
      show(child: tallBody).ignore();
      await tester.pumpAndSettle();

      // Act
      await tester.scrollUntilVisible(
        find.text('آخر السطر'),
        500,
        scrollable: find.byType(Scrollable),
      );

      // Assert
      expect(find.text('آخر السطر').hitTestable(), findsOneWidget);
      expect(find.text(title).hitTestable(), findsOneWidget);
    });

    testWidgets(
      'should keep the bottom widget visible while the body scrolls',
      (tester) async {
        // Arrange
        await pump(tester);
        show(child: tallBody, bottom: const Text(bottomLabel)).ignore();
        await tester.pumpAndSettle();
        final before = tester.getRect(find.text(bottomLabel));

        // Act
        await tester.drag(find.text(body), const Offset(0, -500));
        await tester.pumpAndSettle();

        // Assert
        expect(find.text(body).hitTestable(), findsNothing);
        expect(tester.getRect(find.text(bottomLabel)), before);
        expect(before.bottom, lessThanOrEqualTo(screen.height));
      },
    );

    testWidgets('should keep the bottom widget above the bottom safe area', (
      tester,
    ) async {
      // Arrange
      tester.view.padding = const FakeViewPadding(bottom: 34);
      addTearDown(tester.view.resetPadding);
      await pump(tester);

      // Act
      show(bottom: const Text(bottomLabel)).ignore();
      await tester.pumpAndSettle();

      // Assert
      expect(tester.getRect(find.byType(BottomSheet)).bottom, screen.height);
      expect(
        tester.getRect(find.text(bottomLabel)).bottom,
        lessThanOrEqualTo(screen.height - 34),
      );
    });

    testWidgets('should have a 72 high bar with the button in its middle when '
        'the bottom widget is one large button', (tester) async {
      // Arrange
      await pump(tester);

      // Act
      show(
        bottom: HikaButton.primary(
          label: bottomLabel,
          size: HikaButtonSize.large,
          onPressed: () {},
        ),
      ).ignore();
      await tester.pumpAndSettle();

      // Assert
      final button = tester.getRect(find.byType(HikaButton));
      final bodyBottom = tester.getRect(find.byType(Scrollable)).bottom;
      expect(screen.height - bodyBottom, HikaSpacing.fixedBottomBarHeight);
      // Under the line of 1 at the top of the bar.
      expect(button.top - bodyBottom - 1, screen.height - button.bottom);
      expect(button.height, HikaButtonSize.large.height);
    });

    testWidgets('should grow the bar when the bottom widget is a text and two '
        'buttons', (tester) async {
      // Arrange
      await pump(tester);

      // Act
      show(
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 20, child: Text(bottomLabel)),
            for (var n = 1; n <= 2; n++)
              HikaButton.secondary(
                label: '$n',
                size: HikaButtonSize.large,
                onPressed: () {},
              ),
          ],
        ),
      ).ignore();
      await tester.pumpAndSettle();

      // Assert
      final bodyBottom = tester.getRect(find.byType(Scrollable)).bottom;
      expect(screen.height - bodyBottom, 1 + 8 + 20 + 52 + 52 + 8);
      expect(tester.takeException(), isNull);
    });

    testWidgets('should take 300 ms to open', (tester) async {
      // Arrange
      await pump(tester);

      // Act
      show().ignore();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 290));
      final openingAt290 = tester.hasRunningAnimations;
      await tester.pump(const Duration(milliseconds: 20));

      // Assert
      expect(openingAt290, isTrue);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('should take 200 ms to close', (tester) async {
      // Arrange
      await pump(tester);
      show().ignore();
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.bySemanticsLabel('إغلاق'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 190));
      final closingAt190 = tester.hasRunningAnimations;
      await tester.pump(const Duration(milliseconds: 20));

      // Assert
      expect(closingAt190, isTrue);
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text(title), findsNothing);
    });

    testWidgets('should show no close button when the title is null', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();
      await pump(tester);

      // Act
      showUntitled().ignore();
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(body), findsOneWidget);
      expect(find.bySemanticsLabel('إغلاق'), findsNothing);
      semantics.dispose();
    });

    testWidgets('should put the body right under the handle when the title '
        'is null', (tester) async {
      // Arrange
      await pump(tester);

      // Act
      showUntitled().ignore();
      await tester.pumpAndSettle();

      // Assert
      expect(
        tester.getTopLeft(find.text(body)).dy,
        tester.getBottomLeft(handle()).dy,
      );
    });

    testWidgets('should close when back is pressed and the title is null', (
      tester,
    ) async {
      // Arrange
      await pump(tester);
      final result = showUntitled();
      await tester.pumpAndSettle();

      // Act
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(body), findsNothing);
      expect(await result, isNull);
    });

    testWidgets('should not animate when animations are disabled', (
      tester,
    ) async {
      // Arrange
      await pump(tester, reduceMotion: true);

      // Act
      show().ignore();
      await tester.pump();

      // Assert
      expect(find.text(title), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('should be as wide as the screen when it is wider than 640', (
      tester,
    ) async {
      // Arrange
      await pump(tester);
      tester.view.physicalSize = const Size(900, 800);

      // Act
      show().ignore();
      await tester.pumpAndSettle();

      // Assert
      expect(tester.getSize(sheetBox()).width, 900);
    });

    testWidgets('should follow the new screen height when it changes while '
        'open', (tester) async {
      // Arrange
      await pump(tester);
      show(child: tallBody).ignore();
      await tester.pumpAndSettle();

      // Act
      tester.view.physicalSize = Size(screen.height, screen.width);
      await tester.pumpAndSettle();

      // Assert
      expect(tester.getSize(sheetBox()), const Size(800, 400 * 0.9));
    });

    testWidgets('should keep the header between the title and the body while '
        'the body scrolls', (tester) async {
      // Arrange
      await pump(tester);
      showList(rows: 30).ignore();
      await tester.pumpAndSettle();
      final before = tester.getRect(field);

      // Act
      await tester.drag(find.text(row(5)), const Offset(0, -300));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(row(1)).hitTestable(), findsNothing);
      expect(tester.getRect(field), before);
      expect(
        before.top,
        greaterThanOrEqualTo(tester.getRect(find.text(title)).bottom),
      );
    });

    for (final rows in [1, 30]) {
      testWidgets('should be 90 % of the screen high when it fills the height '
          'with $rows rows', (tester) async {
        // Arrange
        await pump(tester);

        // Act
        showList(rows: rows).ignore();
        await tester.pumpAndSettle();

        // Assert
        expect(tester.getSize(sheetBox()).height, screen.height * 0.9);
      });
    }

    testWidgets('should keep the bottom widget at the bottom when it fills the '
        'height with one row', (tester) async {
      // Arrange
      await pump(tester);

      // Act
      showList(rows: 1, bottom: const Text(bottomLabel)).ignore();
      await tester.pumpAndSettle();

      // Assert
      expect(
        tester.getRect(find.text(bottomLabel)).bottom,
        greaterThan(screen.height - HikaSpacing.fixedBottomBarHeight),
      );
    });

    testWidgets('should close when it fills the height and the scrim is '
        'tapped with the keyboard open', (tester) async {
      // Arrange
      await pump(tester);
      showList(rows: 30).ignore();
      await tester.pumpAndSettle();
      await setKeyboard(tester, keyboard);

      // Act
      await tester.tapAt(const Offset(200, 79));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(title), findsNothing);
    });

    testWidgets('should close when it fills the height and the empty space '
        'under the rows is dragged down', (tester) async {
      // Arrange
      await pump(tester);
      showList(rows: 1).ignore();
      await tester.pumpAndSettle();

      // Act
      await tester.dragFrom(const Offset(200, 500), const Offset(0, 400));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(title), findsNothing);
    });

    testWidgets('should keep the title and the header in place when the '
        'keyboard opens', (tester) async {
      // Arrange
      await pump(tester);
      showList(rows: 30).ignore();
      await tester.pumpAndSettle();
      final titleBefore = tester.getRect(find.text(title));
      final fieldBefore = tester.getRect(field);

      // Act
      await setKeyboard(tester, keyboard);

      // Assert
      expect(tester.getRect(find.text(title)), titleBefore);
      expect(tester.getRect(field), fieldBefore);
    });

    testWidgets('should scroll to the last row above the keyboard when it is '
        'open', (tester) async {
      // Arrange
      await pump(tester);
      showList(rows: 30).ignore();
      await tester.pumpAndSettle();
      await setKeyboard(tester, keyboard);

      // Act
      await tester.drag(find.text(row(2)), const Offset(0, -3000));
      await tester.pumpAndSettle();

      // Assert
      expect(
        tester.getRect(find.text(row(30))).bottom,
        lessThanOrEqualTo(screen.height - keyboard),
      );
      expect(find.text(row(30)).hitTestable(), findsOneWidget);
    });

    testWidgets('should go back to its size when the keyboard closes', (
      tester,
    ) async {
      // Arrange
      await pump(tester);
      show(bottom: const Text(bottomLabel)).ignore();
      await tester.pumpAndSettle();
      final sheetBefore = tester.getRect(sheetBox());
      final bottomBefore = tester.getRect(find.text(bottomLabel));
      await setKeyboard(tester, keyboard);
      final bottomOpen = tester.getRect(find.text(bottomLabel));

      // Act
      await setKeyboard(tester, 0);

      // Assert
      expect(bottomOpen, bottomBefore.translate(0, -keyboard));
      expect(tester.getRect(sheetBox()), sheetBefore);
      expect(tester.getRect(find.text(bottomLabel)), bottomBefore);
    });

    testWidgets('should fit the title, the header and the last row when the '
        'keyboard is open at 360 × 640 with 130 % text', (tester) async {
      // Arrange
      await pump(tester);
      tester.view.physicalSize = const Size(360, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      showList(rows: 30).ignore();
      await tester.pumpAndSettle();
      await setKeyboard(tester, keyboard);

      // Act
      await tester.drag(find.text(row(1)), const Offset(0, -3000));
      await tester.pumpAndSettle();

      // Assert
      expect(tester.takeException(), isNull);
      expect(find.text(title).hitTestable(), findsOneWidget);
      expect(field.hitTestable(), findsOneWidget);
      expect(find.text(row(30)).hitTestable(), findsOneWidget);
      expect(
        tester.getRect(find.text(row(30))).bottom,
        lessThanOrEqualTo(640 - keyboard),
      );
    });
  });
}
