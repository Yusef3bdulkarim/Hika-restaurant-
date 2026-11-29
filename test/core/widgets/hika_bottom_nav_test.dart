import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_text_styles.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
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

  Color? pillColor(WidgetTester tester, HikaNavTab tab) =>
      (tester
                  .widget<Container>(
                    find.ancestor(
                      of: find.byWidgetPredicate(
                        (w) => w is HikaIcon && w.icon == tab.icon,
                      ),
                      matching: find.byType(Container),
                    ),
                  )
                  .decoration!
              as BoxDecoration)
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
        const HikaBottomNav(currentTab: HikaNavTab.cart, onTap: noTab),
      );

      // Assert
      expect(
        tester.getSemantics(find.text('السلة')),
        isSemantics(
          label: 'السلة',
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
  });
}
