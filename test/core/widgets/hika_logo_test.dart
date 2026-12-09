import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_logo.dart';

void main() {
  Future<SvgPicture> pumpLogo(WidgetTester tester, HikaLogo logo) async {
    await tester.pumpWidget(MaterialApp(theme: HikaTheme.light(), home: logo));
    return tester.widget<SvgPicture>(find.byType(SvgPicture));
  }

  group('HikaLogoVariant', () {
    test('should have an asset file for every variant', () {
      for (final variant in HikaLogoVariant.values) {
        expect(File(variant.asset).existsSync(), isTrue, reason: variant.name);
      }
    });
  });

  group('HikaLogo', () {
    testWidgets('should use primary color when no color is given', (
      tester,
    ) async {
      final picture = await pumpLogo(tester, const HikaLogo(width: 120));

      expect(
        picture.colorFilter,
        ColorFilter.mode(HikaColors.light.primary, BlendMode.srcIn),
      );
    });

    testWidgets('should load rings asset when variant is rings', (
      tester,
    ) async {
      final picture = await pumpLogo(
        tester,
        const HikaLogo(width: 120, variant: HikaLogoVariant.rings),
      );

      final loader = picture.bytesLoader as SvgAssetLoader;
      expect(loader.assetName, HikaLogoVariant.rings.asset);
    });

    testWidgets('should be excluded from semantics when no label is given', (
      tester,
    ) async {
      final picture = await pumpLogo(tester, const HikaLogo(width: 120));

      expect(picture.excludeFromSemantics, isTrue);
    });
  });

  group('HikaLogoBadge', () {
    Future<void> pumpBadge(
      WidgetTester tester, [
      HikaLogoBadge badge = const HikaLogoBadge(),
    ]) => tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        home: Center(child: badge),
      ),
    );

    BoxDecoration decorationOf(WidgetTester tester) =>
        tester.widget<Container>(find.byType(Container)).decoration!
            as BoxDecoration;

    const ringColor = Color(0xFF123456);

    testWidgets('should draw a primary circle of 56 when no size is given', (
      tester,
    ) async {
      await pumpBadge(tester);

      final box = tester.widget<Container>(find.byType(Container));
      final decoration = box.decoration! as BoxDecoration;
      expect(tester.getSize(find.byType(HikaLogoBadge)), const Size(56, 56));
      expect(decoration.shape, BoxShape.circle);
      expect(decoration.color, HikaColors.light.primary);
    });

    testWidgets('should draw the full logo in onPrimary inside the circle', (
      tester,
    ) async {
      await pumpBadge(tester);

      final logo = tester.widget<HikaLogo>(find.byType(HikaLogo));
      expect(logo.variant, HikaLogoVariant.full);
      expect(logo.color, HikaColors.light.onPrimary);
      expect(logo.width, 56 * HikaLogoBadge.logoRatio);
    });

    testWidgets('should draw no ring when no ring is given', (tester) async {
      await pumpBadge(tester);

      expect(decorationOf(tester).boxShadow, isNull);
    });

    testWidgets('should draw the ring in its width and color when given', (
      tester,
    ) async {
      await pumpBadge(
        tester,
        const HikaLogoBadge(ring: (width: 6, color: ringColor)),
      );

      expect(decorationOf(tester).boxShadow, const [
        BoxShadow(color: ringColor, spreadRadius: 6),
      ]);
    });

    testWidgets('should keep its size when a ring is given', (tester) async {
      await pumpBadge(
        tester,
        const HikaLogoBadge(size: 72, ring: (width: 6, color: ringColor)),
      );

      expect(tester.getSize(find.byType(HikaLogoBadge)), const Size(72, 72));
    });
  });
}
