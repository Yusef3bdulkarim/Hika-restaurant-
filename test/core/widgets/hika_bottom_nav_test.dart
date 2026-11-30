import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_text_styles.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_badge.dart';
import 'package:hika_app/core/widgets/hika_bottom_nav.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';

void noTab(HikaNavTab _) {}

void main() {
  const colors = HikaColors.light;
  const styles = HikaTextStyles.standard;
  const labels = ['الرئيسية', 'القائمة', 'السلة', 'طلباتي', 'حسابي'];

  /// Pumps [nav] at the bottom of the screen, with a bottom safe area of
  /// [bottomInset].
  Future<void> pump(
    WidgetTester tester,
    HikaBottomNav nav, {
    double bottomInset = 0,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(padding: EdgeInsets.only(bottom: bottomInset)),
          child: Align(alignment: Alignment.bottomCenter, child: nav),
        ),
      ),
    ),
  );

  HikaIcon icon(WidgetTester tester, HikaNavTab tab) => tester.widget<HikaIcon>(
    find.byWidgetPredicate((w) => w is HikaIcon && w.icon == tab.icon),
  );

  Finder pillOf(HikaNavTab tab) => find.ancestor(
    of: find.byWidgetPredicate((w) => w is HikaIcon && w.icon == tab.icon),
    matching: find.byType(Container),
  );

  Color? pillColor(WidgetTester tester, HikaNavTab tab) =>
      (tester.widget<Container>(pillOf(tab)).decoration! as BoxDecoration)
          .color;

  Finder badge() => find.byType(HikaCountBadge);

  Finder dot() => find.byWidgetPredicate(
    (w) =>
        w is Container &&
        w.decoration is BoxDecoration &&
        (w.decoration! as BoxDecoration).shape == BoxShape.circle,
  );

  Color dotRing(WidgetTester tester) =>
      ((tester.widget<Container>(dot()).decoration! as BoxDecoration).border!
              as Border)
          .top
          .color;

  TextStyle? labelStyle(WidgetTester tester, String label) =>
      tester.widget<Text>(find.text(label)).style;

  group('HikaBottomNav', () {
    testWidgets('should be 64 high plus the bottom safe area', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        const HikaBottomNav(currentTab: HikaNavTab.home, onTap: noTab),
        bottomInset: 34,
      );

      // Assert
      expect(tester.getSize(find.byType(HikaBottomNav)).height, 64 + 34);
    });

    testWidgets('should show 5 tabs in order', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        const HikaBottomNav(currentTab: HikaNavTab.home, onTap: noTab),
      );

      // Assert: RTL, so the first tab is the rightmost.
      final xs = [for (final l in labels) tester.getCenter(find.text(l)).dx];
      expect(xs, [...xs]..sort((a, b) => b.compareTo(a)));
      expect(xs.toSet(), hasLength(5));
    });

    testWidgets(
      'should fill the active pill with primaryTint and use the fill icon',
      (tester) async {
        // Arrange + Act
        await pump(
          tester,
          const HikaBottomNav(currentTab: HikaNavTab.menu, onTap: noTab),
        );

        // Assert
        expect(pillColor(tester, HikaNavTab.menu), colors.primaryTint);
        expect(icon(tester, HikaNavTab.menu).filled, isTrue);
        expect(pillColor(tester, HikaNavTab.cart), isNull);
        expect(icon(tester, HikaNavTab.cart).filled, isFalse);
      },
    );

    testWidgets('should use captionSemibold primary for the active label', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        const HikaBottomNav(currentTab: HikaNavTab.menu, onTap: noTab),
      );

      // Assert
      expect(
        labelStyle(tester, 'القائمة'),
        styles.captionSemibold.copyWith(color: colors.primary),
      );
      expect(
        labelStyle(tester, 'السلة'),
        styles.captionStrong.copyWith(color: colors.textSecondary),
      );
    });

    testWidgets('should show no active tab when currentTab is null', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, const HikaBottomNav(currentTab: null, onTap: noTab));

      // Assert
      for (final tab in HikaNavTab.values) {
        expect(pillColor(tester, tab), isNull);
        expect(icon(tester, tab).filled, isFalse);
      }
      for (final label in labels) {
        expect(
          labelStyle(tester, label),
          styles.captionStrong.copyWith(color: colors.textSecondary),
        );
      }
    });

    testWidgets('should call onTap with the tapped tab', (tester) async {
      // Arrange
      final tapped = <HikaNavTab>[];
      await pump(
        tester,
        HikaBottomNav(currentTab: HikaNavTab.home, onTap: tapped.add),
      );

      // Act
      await tester.tap(find.text('طلباتي'));

      // Assert
      expect(tapped, [HikaNavTab.orders]);
    });

    testWidgets('should mark the active tab as selected in semantics', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(
        tester,
        const HikaBottomNav(currentTab: HikaNavTab.menu, onTap: noTab),
      );

      // Assert
      expect(
        tester.getSemantics(find.text('القائمة')),
        isSemantics(
          label: 'القائمة',
          isButton: true,
          hasSelectedState: true,
          isSelected: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.text('حسابي')),
        isSemantics(label: 'حسابي', isButton: true, isSelected: false),
      );
      semantics.dispose();
    });

    testWidgets('should show the cart count when cartCount is above 0', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        const HikaBottomNav(
          currentTab: HikaNavTab.home,
          onTap: noTab,
          cartCount: 3,
        ),
      );

      // Assert
      expect(tester.widget<HikaCountBadge>(badge()).count, 3);
    });

    testWidgets('should hide the count when cartCount is 0', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        const HikaBottomNav(currentTab: HikaNavTab.home, onTap: noTab),
      );

      // Assert
      expect(badge(), findsNothing);
    });

    testWidgets('should show 99+ when count is above 99', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        const HikaBottomNav(
          currentTab: HikaNavTab.home,
          onTap: noTab,
          cartCount: 120,
        ),
      );

      // Assert
      expect(find.text('99+'), findsOneWidget);
    });

    testWidgets('should put the count 4 above the pill and 6 from its end', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        const HikaBottomNav(
          currentTab: HikaNavTab.home,
          onTap: noTab,
          cartCount: 3,
        ),
      );

      // Assert: RTL, so the end is the left edge.
      final pill = tester.getRect(pillOf(HikaNavTab.cart));
      final count = tester.getRect(badge());
      expect((count.top, count.left), (pill.top - 4, pill.left + 6));
    });

    testWidgets('should put 99+ on the pill end when count is above 99', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        const HikaBottomNav(
          currentTab: HikaNavTab.home,
          onTap: noTab,
          cartCount: 120,
        ),
      );

      // Assert: the wider pill moves 6 to the left edge (RTL end).
      final pill = tester.getRect(pillOf(HikaNavTab.cart));
      expect(tester.getRect(badge()).left, pill.left);
    });

    testWidgets('should ring the count with surface', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        const HikaBottomNav(
          currentTab: HikaNavTab.cart,
          onTap: noTab,
          cartCount: 3,
        ),
      );

      // Assert
      expect(tester.widget<HikaCountBadge>(badge()).ringColor, colors.surface);
    });

    testWidgets('should show the orders dot when hasActiveOrder is true', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        const HikaBottomNav(
          currentTab: HikaNavTab.home,
          onTap: noTab,
          hasActiveOrder: true,
        ),
      );

      // Assert
      expect(
        find.descendant(of: pillOf(HikaNavTab.orders), matching: dot()),
        findsOneWidget,
      );
    });

    testWidgets('should hide the orders dot when hasActiveOrder is false', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        const HikaBottomNav(currentTab: HikaNavTab.home, onTap: noTab),
      );

      // Assert
      expect(dot(), findsNothing);
    });

    testWidgets('should ring the dot with primaryTint when orders is active', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        const HikaBottomNav(
          currentTab: HikaNavTab.orders,
          onTap: noTab,
          hasActiveOrder: true,
        ),
      );

      // Assert
      expect(dotRing(tester), colors.primaryTint);
    });

    testWidgets('should ring the dot with surface when orders is not active', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        const HikaBottomNav(
          currentTab: HikaNavTab.home,
          onTap: noTab,
          hasActiveOrder: true,
        ),
      );

      // Assert
      expect(dotRing(tester), colors.surface);
    });

    testWidgets('should read the cart count in the cart tab label', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(
        tester,
        const HikaBottomNav(
          currentTab: HikaNavTab.home,
          onTap: noTab,
          cartCount: 3,
        ),
      );

      // Assert: the count is read once, in the label.
      expect(
        tester.getSemantics(find.text('السلة')),
        isSemantics(label: 'السلة 3 قطعة', isButton: true),
      );
      semantics.dispose();
    });

    testWidgets('should read an empty cart in the cart tab label when 0', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(
        tester,
        const HikaBottomNav(currentTab: HikaNavTab.home, onTap: noTab),
      );

      // Assert
      expect(
        tester.getSemantics(find.text('السلة')),
        isSemantics(label: 'السلة فارغة', isButton: true),
      );
      semantics.dispose();
    });

    testWidgets('should read the active order in the orders tab label', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(
        tester,
        const HikaBottomNav(
          currentTab: HikaNavTab.orders,
          onTap: noTab,
          hasActiveOrder: true,
        ),
      );

      // Assert
      expect(
        tester.getSemantics(find.text('طلباتي')),
        isSemantics(
          label: 'طلباتي فيه طلب جار',
          isButton: true,
          isSelected: true,
        ),
      );
      semantics.dispose();
    });

    test('should throw an assertion error when cartCount is negative', () {
      // Arrange + Act + Assert
      expect(
        () => HikaBottomNav(currentTab: null, onTap: noTab, cartCount: -1),
        throwsAssertionError,
      );
    });
  });
}
