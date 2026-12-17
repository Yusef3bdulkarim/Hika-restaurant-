import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_pressable.dart';
import 'package:hika_app/features/offers/domain/entities/offers.dart';
import 'package:hika_app/features/offers/presentation/widgets/offer_filter_chips.dart';

const _all = 'الكل';
const _codes = 'أكواد';
const _items = 'أصناف';

void main() {
  const colors = HikaColors.light;

  Future<void> pump(
    WidgetTester tester, {
    OfferFilter selected = OfferFilter.all,
    ValueChanged<OfferFilter>? onSelected,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 375,
          child: OfferFilterChips(
            selected: selected,
            onSelected: onSelected ?? (_) {},
          ),
        ),
      ),
    ),
  );

  Finder chip(String label) =>
      find.ancestor(of: find.text(label), matching: find.byType(HikaPressable));

  Finder pill(String label) =>
      find.descendant(of: chip(label), matching: find.byType(Container));

  BoxDecoration pillLook(WidgetTester tester, String label) =>
      tester.widget<Container>(pill(label)).decoration! as BoxDecoration;

  group('OfferFilterChips', () {
    testWidgets('should show the 3 filters from the start side', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester);

      // Assert: RTL, the first chip is 16 from the right, 8 between chips.
      expect(tester.getRect(chip(_all)).right, 375 - 16);
      expect(
        tester.getRect(chip(_all)).left - tester.getRect(chip(_codes)).right,
        8,
      );
      expect(
        tester.getRect(chip(_codes)).left - tester.getRect(chip(_items)).right,
        8,
      );
    });

    testWidgets('should fill only the selected chip with dark red', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, selected: OfferFilter.codes);

      // Assert
      expect(pillLook(tester, _codes).color, colors.primaryDeep);
      expect(pillLook(tester, _all).color, colors.surface);
      expect(pillLook(tester, _items).color, colors.surface);
    });

    testWidgets('should draw 36 pills in 48 touch targets in a 56 row', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(tester.getSize(pill(_all)).height, 36);
      expect(tester.getSize(chip(_all)).height, 48);
      expect(tester.getSize(find.byType(OfferFilterChips)).height, 56);
    });

    for (final (label, filter) in [
      (_all, OfferFilter.all),
      (_codes, OfferFilter.codes),
      (_items, OfferFilter.items),
    ]) {
      testWidgets('should report ${filter.name} when its chip is tapped', (
        tester,
      ) async {
        // Arrange
        final picked = <OfferFilter>[];
        await pump(tester, onSelected: picked.add);

        // Act
        await tester.tap(find.text(label));

        // Assert
        expect(picked, [filter]);
      });
    }

    testWidgets('should be read as one named radio group', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester);

      // Assert
      final group = tester.getSemantics(find.byType(OfferFilterChips));
      expect(group.label, 'تصفية العروض');
      expect(group.role, SemanticsRole.radioGroup);
      semantics.dispose();
    });

    testWidgets('should read only the selected chip as checked', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, selected: OfferFilter.items);

      // Assert
      for (final label in [_all, _codes, _items]) {
        expect(
          tester.getSemantics(chip(label)),
          isSemantics(
            label: label,
            hasCheckedState: true,
            isChecked: label == _items,
            isInMutuallyExclusiveGroup: true,
            hasTapAction: true,
          ),
        );
      }
      semantics.dispose();
    });
  });
}
