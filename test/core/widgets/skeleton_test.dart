import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_radii.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/skeleton.dart';

void main() {
  const colors = HikaColors.light;

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    bool reduceMotion = false,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (outer) => MediaQuery(
          data: MediaQuery.of(outer).copyWith(disableAnimations: reduceMotion),
          child: Scaffold(
            body: Align(alignment: Alignment.topCenter, child: child),
          ),
        ),
      ),
    ),
  );

  BoxDecoration decorationOf(WidgetTester tester) =>
      tester
              .widget<DecoratedBox>(
                find.descendant(
                  of: find.byType(SkeletonBox),
                  matching: find.byType(DecoratedBox),
                ),
              )
              .decoration
          as BoxDecoration;

  // The shine controller, read from the builder that repaints the shine.
  AnimationController shine(WidgetTester tester) =>
      tester
              .widget<AnimatedBuilder>(
                find.descendant(
                  of: find.byType(HikaShimmer),
                  matching: find.byType(AnimatedBuilder),
                ),
              )
              .animation
          as AnimationController;

  const block = HikaShimmer(
    child: Column(
      children: [
        SkeletonBox(height: 14, width: 120),
        SkeletonBox.circle(size: 64),
      ],
    ),
  );

  group('SkeletonBox', () {
    testWidgets('should paint surfaceMuted with the given size and radius', (
      tester,
    ) async {
      // Arrange
      const box = SkeletonBox(width: 96, height: 96, radius: HikaRadii.md);

      // Act
      await pump(tester, box);

      // Assert
      expect(tester.getSize(find.byType(SkeletonBox)), const Size(96, 96));
      final decoration = decorationOf(tester);
      expect(decoration.color, colors.surfaceMuted);
      expect(decoration.borderRadius, BorderRadius.circular(HikaRadii.md));
    });

    testWidgets('should use the sm radius when none is given', (tester) async {
      // Arrange
      const box = SkeletonBox(width: 120, height: 14);

      // Act
      await pump(tester, box);

      // Assert
      expect(
        decorationOf(tester).borderRadius,
        BorderRadius.circular(HikaRadii.sm),
      );
    });

    testWidgets('should fill the width when width is null', (tester) async {
      // Arrange
      // A start-aligned column gives loose width, like a text block.
      const box = SizedBox(
        width: 200,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [SkeletonBox(height: 14)],
        ),
      );

      // Act
      await pump(tester, box);

      // Assert
      expect(tester.getSize(find.byType(SkeletonBox)), const Size(200, 14));
    });

    testWidgets('should be a circle when SkeletonBox.circle', (tester) async {
      // Arrange
      const box = SkeletonBox.circle(size: 64);

      // Act
      await pump(tester, box);

      // Assert
      expect(tester.getSize(find.byType(SkeletonBox)), const Size(64, 64));
      final decoration = decorationOf(tester);
      expect(decoration.shape, BoxShape.circle);
      expect(decoration.color, colors.surfaceMuted);
    });
  });

  group('HikaShimmer', () {
    testWidgets('should repeat the shine every 1.2 s', (tester) async {
      // Arrange
      await pump(tester, block);
      final controller = shine(tester);

      // Act
      await tester.pump(const Duration(milliseconds: 600));
      final half = controller.value;
      await tester.pump(const Duration(milliseconds: 600));

      // Assert
      expect(half, closeTo(0.5, 0.01));
      expect(controller.value, closeTo(0, 0.01));
      expect(controller.isAnimating, isTrue);
    });

    testWidgets('should not animate when animations are disabled', (
      tester,
    ) async {
      // Arrange
      await pump(tester, block, reduceMotion: true);

      // Act
      await tester.pump(const Duration(milliseconds: 600));

      // Assert
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.byType(ShaderMask), findsNothing);
    });

    testWidgets('should stop the shine when animations get disabled', (
      tester,
    ) async {
      // Arrange
      await pump(tester, block);

      // Act
      await pump(tester, block, reduceMotion: true);

      // Assert
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.byType(ShaderMask), findsNothing);
    });

    testWidgets('should resume the shine when animations get enabled again', (
      tester,
    ) async {
      // Arrange
      await pump(tester, block, reduceMotion: true);

      // Act
      await pump(tester, block);

      // Assert
      expect(shine(tester).isAnimating, isTrue);
      expect(find.byType(ShaderMask), findsOneWidget);
    });

    testWidgets('should read as one «جار التحميل» node and hide children', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();
      const shimmer = HikaShimmer(child: Text('اسم الصنف'));

      // Act
      await pump(tester, shimmer);

      // Assert
      expect(find.bySemanticsLabel('جار التحميل'), findsOneWidget);
      expect(find.bySemanticsLabel('اسم الصنف'), findsNothing);
      semantics.dispose();
    });

    testWidgets('should dispose its controller when removed', (tester) async {
      // Arrange
      await pump(tester, block);

      // Act
      await pump(tester, const SizedBox());

      // Assert: an undisposed running controller throws on unmount.
      expect(tester.takeException(), isNull);
      expect(find.byType(HikaShimmer), findsNothing);
    });
  });
}
