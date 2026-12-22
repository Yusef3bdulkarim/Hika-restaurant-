import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_badge.dart';
import 'package:hika_app/core/widgets/hika_tabs.dart';

void main() {
  const colors = HikaColors.light;
  const menu = [
    'الوجبات',
    'بيتزا',
    'فطير',
    'فطير حلو',
    'صاروخ',
    'كريب',
    'باستا',
    'حواوشي',
    'مشروبات',
    'إضافات',
  ];
  const page = ['الحالية', 'الطلبات السابقة كلها'];
  const days = ['اليوم', 'غدا'];
  const dates = ['الخميس 22 أكتوبر', 'الجمعة 23 أكتوبر'];

  TabController controllerFor(int length) {
    final controller = TabController(length: length, vsync: const TestVSync());
    addTearDown(controller.dispose);
    return controller;
  }

  // TabBar needs a Material ancestor (screens have a Scaffold).
  Future<void> pump(WidgetTester tester, HikaTabs tabs) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      home: Scaffold(
        body: Directionality(
          textDirection: TextDirection.rtl,
          child: Center(child: SizedBox(width: 320, child: tabs)),
        ),
      ),
    ),
  );

  TextStyle styleOf(WidgetTester tester, String label) =>
      DefaultTextStyle.of(tester.element(find.text(label))).style;

  group('HikaTabs', () {
    testWidgets('should be 48 high', (tester) async {
      // Arrange
      final tabs = HikaTabs.page(labels: page, controller: controllerFor(2));

      // Act
      await pump(tester, tabs);

      // Assert
      expect(tester.getSize(find.byType(HikaTabs)).height, 48);
      expect(tabs.preferredSize.height, 48);
    });

    testWidgets('should scroll when menu', (tester) async {
      // Arrange
      await pump(
        tester,
        HikaTabs.menu(labels: menu, controller: controllerFor(menu.length)),
      );
      final before = tester.getCenter(find.text(menu.last)).dx;

      // Act: RTL, so the hidden tabs are on the left; drag right.
      await tester.drag(find.byType(HikaTabs), const Offset(300, 0));
      await tester.pumpAndSettle();

      // Assert
      expect(tester.getCenter(find.text(menu.last)).dx, greaterThan(before));
    });

    testWidgets('should give equal width when page', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaTabs.page(labels: page, controller: controllerFor(2)),
      );

      // Assert: very different label lengths, same tab width.
      // The tap area (InkWell) is the whole tab; Tab itself hugs its label.
      double width(String label) => tester
          .getSize(
            find
                .ancestor(of: find.text(label), matching: find.byType(InkWell))
                .first,
          )
          .width;
      expect(width(page.first), 160);
      expect(width(page.last), 160);
    });

    testWidgets('should use primaryDeep label when menu tab is active', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaTabs.menu(labels: menu, controller: controllerFor(menu.length)),
      );

      // Assert
      final active = styleOf(tester, menu.first);
      expect(active.color, colors.primaryDeep);
      expect(active.fontWeight, FontWeight.w600);
      final inactive = styleOf(tester, menu[1]);
      expect(inactive.color, colors.textSecondary);
      expect(inactive.fontWeight, FontWeight.w500);
    });

    testWidgets('should use textPrimary label when page tab is active', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaTabs.page(labels: page, controller: controllerFor(2)),
      );

      // Assert
      expect(styleOf(tester, page.first).color, colors.textPrimary);
      expect(styleOf(tester, page.last).color, colors.textSecondary);
    });

    testWidgets('should change controller index when a tab is tapped', (
      tester,
    ) async {
      // Arrange
      final controller = controllerFor(2);
      await pump(tester, HikaTabs.page(labels: page, controller: controller));

      // Act
      await tester.tap(find.text(page.last));
      await tester.pumpAndSettle();

      // Assert
      expect(controller.index, 1);
    });

    testWidgets('should use a 3 primary indicator with rounded top', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaTabs.page(labels: page, controller: controllerFor(2)),
      );

      // Assert
      final bar = tester.widget<TabBar>(find.byType(TabBar));
      final indicator = bar.indicator! as UnderlineTabIndicator;
      expect(indicator.borderSide, BorderSide(width: 3, color: colors.primary));
      expect(
        indicator.borderRadius,
        const BorderRadius.vertical(top: Radius.circular(3)),
      );
      expect(bar.dividerColor, colors.border);
    });

    testWidgets(
      'should show count badge after the label when count is above 0',
      (tester) async {
        // Arrange + Act
        await pump(
          tester,
          HikaTabs.page(
            labels: page,
            counts: const [1, null],
            controller: controllerFor(2),
          ),
        );

        // Assert: RTL, so "after" is on the left of the label.
        final badge = find.byType(HikaCountBadge);
        expect(badge, findsOneWidget);
        expect(
          find.descendant(of: badge, matching: find.text('1')),
          findsOneWidget,
        );
        expect(
          tester.getCenter(badge).dx,
          lessThan(tester.getCenter(find.text(page.first)).dx),
        );
      },
    );

    testWidgets('should show no badge when count is null or 0', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaTabs.page(
          labels: page,
          counts: const [0, null],
          controller: controllerFor(2),
        ),
      );

      // Assert
      expect(find.byType(HikaCountBadge), findsNothing);
    });

    testWidgets('should assert when counts length differs from labels', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaTabs.page(
          labels: page,
          counts: const [1],
          controller: controllerFor(2),
        ),
      );

      // Assert
      expect(tester.takeException(), isAssertionError);
    });

    testWidgets('should be 60 high when sublabels are given', (tester) async {
      // Arrange
      final tabs = HikaTabs.page(
        labels: days,
        sublabels: dates,
        controller: controllerFor(2),
      );

      // Act
      await pump(tester, tabs);

      // Assert
      expect(tester.getSize(find.byType(HikaTabs)).height, 60);
      expect(tabs.preferredSize.height, 60);
    });

    testWidgets('should show the sublabel under its label in textSecondary', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaTabs.page(
          labels: days,
          sublabels: dates,
          controller: controllerFor(2),
        ),
      );

      // Assert: same column, below; secondary on the active tab too.
      final label = tester.getCenter(find.text(days.first));
      final date = tester.getCenter(find.text(dates.first));
      expect(date.dx, label.dx);
      expect(date.dy, greaterThan(label.dy));
      expect(
        tester.widget<Text>(find.text(dates.first)).style!.color,
        colors.textSecondary,
      );
      expect(
        tester.widget<Text>(find.text(dates.last)).style!.color,
        colors.textSecondary,
      );
      expect(styleOf(tester, days.first).color, colors.textPrimary);
    });

    testWidgets('should read the sublabel with its tab', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(
        tester,
        HikaTabs.page(
          labels: days,
          sublabels: dates,
          controller: controllerFor(2),
        ),
      );

      // Assert: one node carries the label and the date.
      final node = tester.getSemantics(find.text(dates.first));
      expect(node.label, contains(days.first));
      expect(node.label, contains(dates.first));
      semantics.dispose();
    });

    testWidgets('should keep 60 high when a sublabel is null', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaTabs.page(
          labels: days,
          sublabels: [dates.first, null],
          controller: controllerFor(2),
        ),
      );

      // Assert
      expect(tester.getSize(find.byType(HikaTabs)).height, 60);
      expect(find.text(dates.first), findsOneWidget);
    });

    testWidgets('should show count badge and sublabel together', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaTabs.page(
          labels: days,
          counts: const [2, null],
          sublabels: dates,
          controller: controllerFor(2),
        ),
      );

      // Assert
      expect(find.byType(HikaCountBadge), findsOneWidget);
      expect(find.text(dates.first), findsOneWidget);
    });

    testWidgets('should assert when sublabels length differs from labels', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaTabs.page(
          labels: days,
          sublabels: [dates.first],
          controller: controllerFor(2),
        ),
      );

      // Assert
      expect(tester.takeException(), isAssertionError);
    });

    testWidgets('should show no splash', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaTabs.menu(labels: menu, controller: controllerFor(menu.length)),
      );

      // Assert
      final bar = tester.widget<TabBar>(find.byType(TabBar));
      expect(bar.splashFactory, NoSplash.splashFactory);
      expect(
        bar.overlayColor!.resolve({WidgetState.pressed}),
        Colors.transparent,
      );
    });
  });
}
