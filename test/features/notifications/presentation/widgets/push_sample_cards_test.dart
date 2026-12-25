import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/features/notifications/presentation/widgets/push_sample_cards.dart';

const _confirmed = 'تم تأكيد طلبك';
const _cooking = 'المطعم بدأ تحضير الطلب';
const _onWay = 'طلبك في الطريق';
const _onWayLine = 'المندوب خرج بالطلب الآن';
const _ready = 'طلبك جاهز';
const _readyLine = 'يمكن استلامه من الفرع الآن';
const _received = 'تم استلام الإيصال';
const _review = 'المطعم يراجع الدفع';
const _paid = 'تم تأكيد الدفع';

/// The slide of the sheet the cards wait for.
const _slide = Duration(milliseconds: 300);
const _panelHeight = 220.0;

/// The rest places and the drop, from the design.
const _backTop = 38.0;
const _frontTop = 104.0;
const _drop = 28.0;
const _backOpacity = 0.78;

const _half = Duration(milliseconds: 250);

/// Under one frame: past the end of the slide or of a motion.
const _tick = Duration(milliseconds: 1);

String _time(String clock) => '$clock${String.fromCharCode(0xA0)}م';

void main() {
  late BuildContext context;

  /// Opens the cards in a sheet and stops on its first frame.
  Future<void> open(
    WidgetTester tester, {
    PushPromptKind kind = PushPromptKind.delivery,
    bool reduceMotion = false,
  }) async {
    if (reduceMotion) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
    }
    await tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (inner) {
              context = inner;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        sheetAnimationStyle: reduceMotion
            ? AnimationStyle.noAnimation
            : const AnimationStyle(duration: _slide, reverseDuration: _slide),
        builder: (_) => SizedBox(
          height: _panelHeight,
          child: PushSampleCards(kind: kind),
        ),
      ),
    );
    await tester.pump();
  }

  /// Runs the slide: the sheet is open and the cards start on this frame.
  Future<void> finishSlide(WidgetTester tester) async {
    await tester.pump(_slide + _tick);
    // The first frame of the cards, still at 0.
    await tester.pump();
  }

  /// The row that holds [text]: its card, without its padding of 12.
  double topOf(WidgetTester tester, String text) {
    final card = find
        .ancestor(of: find.text(text), matching: find.byType(Container))
        .first;
    return tester.getTopLeft(card).dy -
        tester.getTopLeft(find.byType(PushSampleCards)).dy;
  }

  double opacityOf(WidgetTester tester, String text) => tester
      .widget<FadeTransition>(
        find
            .ancestor(
              of: find.text(text),
              matching: find.descendant(
                of: find.byType(PushSampleCards),
                matching: find.byType(FadeTransition),
              ),
            )
            .first,
      )
      .opacity
      .value;

  group('PushSampleCards', () {
    for (final (kind, back, front) in [
      (
        PushPromptKind.delivery,
        (HikaIcons.success, _confirmed, _cooking, '9:02'),
        (HikaIcons.delivery, _onWay, _onWayLine, '9:28'),
      ),
      (
        PushPromptKind.pickup,
        (HikaIcons.success, _confirmed, _cooking, '9:02'),
        (HikaIcons.orderBag, _ready, _readyLine, '9:20'),
      ),
      (
        PushPromptKind.transfer,
        (HikaIcons.receipt, _received, _review, '9:07'),
        (HikaIcons.success, _paid, _cooking, '9:12'),
      ),
    ]) {
      testWidgets('should show the words, icons and times of ${kind.name} when '
          'the kind is ${kind.name}', (tester) async {
        // Arrange & Act
        await open(tester, kind: kind);

        // Assert
        final texts = [
          for (final text in tester.widgetList<Text>(find.byType(Text)))
            text.data,
        ];
        expect(texts, [
          back.$2,
          _time(back.$4),
          back.$3,
          front.$2,
          _time(front.$4),
          front.$3,
        ]);
        final icons = tester.widgetList<HikaIcon>(find.byType(HikaIcon));
        expect(
          [for (final icon in icons) (icon.icon, icon.filled)],
          [(back.$1, true), (front.$1, true)],
        );
        await tester.pumpAndSettle();
      });
    }

    testWidgets('should show no card when the sheet still slides', (
      tester,
    ) async {
      // Arrange
      await open(tester);

      // Act
      await tester.pump(_slide - _tick);

      // Assert
      expect(opacityOf(tester, _confirmed), 0);
      expect(opacityOf(tester, _onWay), 0);
      await tester.pumpAndSettle();
    });

    testWidgets('should start above its place when the sheet has just opened', (
      tester,
    ) async {
      // Arrange
      await open(tester);

      // Act
      await finishSlide(tester);

      // Assert
      expect(topOf(tester, _confirmed), _backTop - _drop);
      expect(topOf(tester, _onWay), _frontTop - _drop);
      await tester.pumpAndSettle();
    });

    testWidgets('should move only the back card when the sheet has been open '
        'for less than 250 ms', (tester) async {
      // Arrange
      await open(tester);
      await finishSlide(tester);

      // Act
      await tester.pump(_half ~/ 2);

      // Assert
      expect(
        topOf(tester, _confirmed),
        allOf(greaterThan(_backTop - _drop), lessThan(_backTop)),
      );
      expect(
        opacityOf(tester, _confirmed),
        allOf(greaterThan(0), lessThan(_backOpacity)),
      );
      expect(opacityOf(tester, _onWay), 0);
      await tester.pumpAndSettle();
    });

    testWidgets('should have the back card at rest and no front card when the '
        'sheet has been open for 250 ms', (tester) async {
      // Arrange
      await open(tester);
      await finishSlide(tester);

      // Act
      await tester.pump(_half);

      // Assert
      expect(topOf(tester, _confirmed), _backTop);
      expect(opacityOf(tester, _confirmed), _backOpacity);
      expect(opacityOf(tester, _onWay), 0);
      await tester.pumpAndSettle();
    });

    testWidgets('should have both cards at rest when the sheet has been open '
        'for 500 ms', (tester) async {
      // Arrange
      await open(tester);
      await finishSlide(tester);

      // Act
      await tester.pump(_half * 2);

      // Assert
      expect(topOf(tester, _confirmed), _backTop);
      expect(opacityOf(tester, _confirmed), _backOpacity);
      expect(topOf(tester, _onWay), _frontTop);
      expect(opacityOf(tester, _onWay), 1);
      await tester.pumpAndSettle();
    });

    testWidgets('should show both cards at rest on the first frame when motion '
        'is reduced', (tester) async {
      // Arrange & Act
      await open(tester, reduceMotion: true);

      // Assert
      expect(topOf(tester, _confirmed), _backTop);
      expect(opacityOf(tester, _confirmed), _backOpacity);
      expect(topOf(tester, _onWay), _frontTop);
      expect(opacityOf(tester, _onWay), 1);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('should be silent for screen readers when it is at rest', (
      tester,
    ) async {
      // Arrange
      final handle = tester.ensureSemantics();

      // Act
      await open(tester);
      await tester.pumpAndSettle();

      // Assert
      for (final text in [_confirmed, _cooking, _onWay, _onWayLine]) {
        expect(find.bySemanticsLabel(RegExp(text)), findsNothing);
      }
      handle.dispose();
    });

    for (final (moment, wait) in [
      ('the sheet still slides', _slide ~/ 2),
      ('the back card moves', _slide + _half ~/ 2),
      ('the front card moves', _slide + _half + _half ~/ 2),
    ]) {
      testWidgets(
        'should leave nothing running when it is closed while $moment',
        (tester) async {
          // Arrange
          await open(tester);
          for (var ms = 0; ms < wait.inMilliseconds; ms += 25) {
            await tester.pump(const Duration(milliseconds: 25));
          }

          // Act
          Navigator.of(context).pop();
          await tester.pump();
          await tester.pump(_slide + _tick);
          await tester.pump();

          // Assert
          expect(find.byType(PushSampleCards), findsNothing);
          expect(tester.hasRunningAnimations, isFalse);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
