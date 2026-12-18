import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/features/home/domain/entities/home_banner.dart';
import 'package:hika_app/features/home/domain/entities/home_content.dart';
import 'package:hika_app/features/home/presentation/widgets/home_banner_card.dart';
import 'package:hika_app/features/home/presentation/widgets/home_banners.dart';

ShownBanner _banner(String id, {bool tall = false}) => ShownBanner(
  id: id,
  title: 'بانر $id',
  target: ItemBannerTarget(id),
  price: tall ? (price: 120, oldPrice: 150, startsFrom: true) : null,
);

void main() {
  const colors = HikaColors.light;
  final l10n = lookupAppLocalizations(const Locale('ar'));
  final three = [_banner('a'), _banner('b'), _banner('c')];

  Future<void> pump(
    WidgetTester tester,
    List<ShownBanner> banners, {
    ValueChanged<ShownBanner>? onOpen,
    double textScale = 1,
    bool reducedMotion = false,
  }) {
    tester.view
      ..physicalSize = const Size(375, 812)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    return tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(375, 812),
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reducedMotion,
          ),
          child: Align(
            alignment: Alignment.topCenter,
            child: HomeBanners(banners: banners, onOpen: onOpen ?? (_) {}),
          ),
        ),
      ),
    );
  }

  Finder card(String id) => find.byKey(ValueKey(id));
  final row = find.byType(SingleChildScrollView);
  final dots = find.byType(AnimatedContainer);

  /// The index of the wide red dot (fails unless there is exactly one).
  int currentDot(WidgetTester tester) {
    final colored = [
      for (final dot in tester.widgetList<AnimatedContainer>(dots))
        (dot.decoration! as BoxDecoration).color,
    ];
    expect(colored.where((c) => c == colors.primary), hasLength(1));
    return colored.indexOf(colors.primary);
  }

  /// Slow: the finger stops before it lifts, so there is no fling.
  Future<void> dragSlowly(WidgetTester tester, double dx) async {
    final finger = await tester.startGesture(tester.getCenter(row));
    for (var i = 0; i < 10; i++) {
      await finger.moveBy(Offset(dx / 10, 0));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(seconds: 1));
    await finger.up();
    await tester.pumpAndSettle();
  }

  group('HomeBanners', () {
    group('layout', () {
      testWidgets('should start at the right with the next card visible', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, three);

        // Assert
        final first = tester.getRect(card('a'));
        expect((first.right, first.width), (375 - 16, 320));
        expect(tester.getRect(card('b')).right, 27);
      });

      testWidgets('should fill the width with no dots when there is one', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, [_banner('a')]);

        // Assert
        final only = tester.getRect(card('a'));
        expect((only.left, only.right), (16, 375 - 16));
        expect(dots, findsNothing);
        expect(row, findsNothing);
      });

      testWidgets('should give every card the height of the tallest', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, [
          _banner('a'),
          _banner('b', tall: true),
        ], textScale: 1.3);

        // Assert
        expect(tester.takeException(), isNull);
        final height = tester.getSize(card('b')).height;
        expect(height, greaterThan(HomeBannerCard.minHeight));
        expect(tester.getSize(card('a')).height, height);
      });
    });

    group('swipe', () {
      testWidgets('should stop on the next card when swiped to the right', (
        tester,
      ) async {
        // Arrange
        await pump(tester, three);

        // Act: RTL, so the next card comes from the left.
        await tester.fling(row, const Offset(80, 0), 800);
        await tester.pumpAndSettle();

        // Assert
        expect(tester.getRect(card('b')).right, closeTo(375 - 16, 0.5));
        expect(currentDot(tester), 1);
      });

      testWidgets('should move one card at a time when the fling is hard', (
        tester,
      ) async {
        // Arrange
        await pump(tester, three);

        // Act
        await tester.fling(row, const Offset(100, 0), 8000);
        await tester.pumpAndSettle();

        // Assert
        expect(currentDot(tester), 1);
      });

      testWidgets('should come back when a slow drag stays under half a card', (
        tester,
      ) async {
        // Arrange
        await pump(tester, three);

        // Act
        await dragSlowly(tester, 120);

        // Assert
        expect(tester.getRect(card('a')).right, closeTo(375 - 16, 0.5));
        expect(currentDot(tester), 0);
      });

      testWidgets('should go on when a slow drag passes half a card', (
        tester,
      ) async {
        // Arrange
        await pump(tester, three);

        // Act
        await dragSlowly(tester, 230);

        // Assert
        expect(tester.getRect(card('b')).right, closeTo(375 - 16, 0.5));
      });

      testWidgets('should end on the last card, then go back one', (
        tester,
      ) async {
        // Arrange
        await pump(tester, three);
        for (var i = 0; i < 2; i++) {
          await tester.fling(row, const Offset(80, 0), 800);
          await tester.pumpAndSettle();
        }
        final last = (tester.getRect(card('c')).left, currentDot(tester));

        // Act
        await tester.fling(row, const Offset(-80, 0), 800);
        await tester.pumpAndSettle();

        // Assert
        expect(last, (16, 2));
        expect(currentDot(tester), 1);
      });

      testWidgets(
        'should not pass the end of the row when it settles on the last card',
        (tester) async {
          // Arrange
          await pump(tester, three);
          await tester.fling(row, const Offset(80, 0), 800);
          await tester.pumpAndSettle();

          // Act
          final finger = await tester.startGesture(tester.getCenter(row));
          for (var i = 0; i < 10; i++) {
            await finger.moveBy(const Offset(23, 0));
            await tester.pump(const Duration(milliseconds: 50));
          }
          await tester.pump(const Duration(seconds: 1));
          await finger.up();
          var furthest = 0.0;
          for (var i = 0; i < 120; i++) {
            await tester.pump(const Duration(milliseconds: 16));
            furthest = math.max(furthest, tester.getRect(card('c')).left);
          }

          // Assert
          expect(furthest, closeTo(16, 0.5));
        },
        // iOS lets a row bounce past its end, Android does not.
        variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      );

      testWidgets('should stop on the next card when the screen was turned', (
        tester,
      ) async {
        // Arrange
        await pump(tester, three);
        tester.view.physicalSize = const Size(812, 375);
        await tester.pumpAndSettle();

        // Act
        await tester.fling(row, const Offset(80, 0), 800);
        await tester.pumpAndSettle();

        // Assert
        expect(tester.getRect(card('b')).right, closeTo(812 - 16, 0.5));
        expect(currentDot(tester), 1);
      });

      testWidgets('should not move on its own', (tester) async {
        // Arrange
        await pump(tester, three);

        // Act
        await tester.pump(const Duration(minutes: 1));

        // Assert
        expect(tester.getRect(card('a')).right, 375 - 16);
      });
    });

    group('dots', () {
      testWidgets('should show one per banner with the first one current', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, three);

        // Assert
        expect(dots, findsNWidgets(3));
        expect(currentDot(tester), 0);
        expect(
          [for (var i = 0; i < 3; i++) tester.getSize(dots.at(i)).width],
          [18, 6, 6],
        );
      });

      testWidgets('should mark the last banner when the current one is gone', (
        tester,
      ) async {
        // Arrange
        await pump(tester, three);
        for (var i = 0; i < 2; i++) {
          await tester.fling(row, const Offset(80, 0), 800);
          await tester.pumpAndSettle();
        }

        // Act
        await pump(tester, three.take(2).toList());

        // Assert
        expect(currentDot(tester), 1);
      });

      testWidgets('should change at once when motion is reduced', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, three, reducedMotion: true);

        // Assert
        expect(
          tester.widget<AnimatedContainer>(dots.first).duration,
          Duration.zero,
        );
      });
    });

    group('open', () {
      testWidgets('should open the tapped banner', (tester) async {
        // Arrange
        final opened = <ShownBanner>[];
        await pump(tester, three, onOpen: opened.add);
        await tester.fling(row, const Offset(80, 0), 800);
        await tester.pumpAndSettle();

        // Act
        await tester.tap(card('b'));

        // Assert
        expect(opened, [three[1]]);
      });

      testWidgets('should open the only banner', (tester) async {
        // Arrange
        final opened = <ShownBanner>[];
        await pump(tester, [three[0]], onOpen: opened.add);

        // Act
        await tester.tap(card('a'));

        // Assert
        expect(opened, [three[0]]);
      });
    });

    group('semantics', () {
      testWidgets('should read the place of each banner in the row', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, [three[0], _banner('b', tall: true), three[2]]);

        // Assert
        expect(find.bySemanticsLabel('بانر a 1 من 3'), findsOneWidget);
        expect(
          find.bySemanticsLabel(
            [
              'بانر b 2 من 3',
              'يبدأ من ${l10n.money(120)}',
              'بدلا من ${l10n.money(150)}',
            ].join('\n'),
          ),
          findsOneWidget,
        );
        semantics.dispose();
      });

      testWidgets('should read the name alone when there is one', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, [three[0]]);

        // Assert
        expect(find.bySemanticsLabel('بانر a'), findsOneWidget);
        semantics.dispose();
      });
    });
  });
}
