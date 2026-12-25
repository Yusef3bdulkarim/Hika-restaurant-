import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_motion.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_logo.dart';
import 'package:hika_app/core/widgets/hika_stamp.dart';

void main() {
  const colors = HikaColors.light;
  const amountText = '+17 ج.م';

  /// Pumps [stamp] and one more frame, so the moment starts at 0 ms.
  Future<void> pumpMoment(
    WidgetTester tester,
    HikaStamp stamp, {
    bool disableAnimations = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: Center(child: stamp),
        ),
      ),
    );
    await tester.pump();
  }

  /// Pumps [stamp] at rest, after its moment.
  Future<void> pump(WidgetTester tester, HikaStamp stamp) async {
    await pumpMoment(tester, stamp);
    await tester.pumpAndSettle();
  }

  /// Records every haptic the stamp asks for.
  List<String> recordHaptics(WidgetTester tester) {
    final haptics = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        haptics.add(call.arguments as String);
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    return haptics;
  }

  Matrix4 transform(WidgetTester tester) => tester
      .widget<Transform>(
        find.descendant(
          of: find.byType(HikaStamp),
          matching: find.byType(Transform),
        ),
      )
      .transform;

  double fade(WidgetTester tester) => tester
      .widget<FadeTransition>(
        find.descendant(
          of: find.byType(HikaStamp),
          matching: find.byType(FadeTransition),
        ),
      )
      .opacity
      .value;

  /// [scale] and [degrees] as the stamp's matrix, to float precision.
  Matcher stampedAt(double scale, double degrees) {
    final expected = Matrix4.rotationZ(degrees * math.pi / 180)
      ..multiply(Matrix4.diagonal3Values(scale, scale, 1));
    return isA<Matrix4>().having(
      (m) => m.storage,
      'storage',
      pairwiseCompare<double, double>(
        expected.storage,
        (a, b) => (a - b).abs() < 1e-9,
        'close to',
      ),
    );
  }

  const medium = 'HapticFeedbackType.mediumImpact';

  HikaLogo logo(WidgetTester tester, HikaLogoVariant variant) =>
      tester.widget<HikaLogo>(
        find.byWidgetPredicate((w) => w is HikaLogo && w.variant == variant),
      );

  Color? textColor(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style?.color;

  group('HikaStamp', () {
    testWidgets('should be 168, turned −8 degrees and at 0.94 opacity', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, const HikaStamp.order(number: 1042));

      // Assert
      expect(tester.getSize(find.byType(HikaStamp)), const Size(168, 168));
      final turn = tester.widget<Transform>(
        find.descendant(
          of: find.byType(HikaStamp),
          matching: find.byType(Transform),
        ),
      );
      expect(turn.transform, Matrix4.rotationZ(-8 * math.pi / 180));
      expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 0.94);
    });

    testWidgets(
      'should draw primary rings with the word, number and label when order',
      (tester) async {
        // Arrange + Act
        await pump(tester, const HikaStamp.order(number: 1042));

        // Assert
        expect(logo(tester, HikaLogoVariant.rings).color, colors.primary);
        expect(logo(tester, HikaLogoVariant.word).color, colors.primary);
        expect(textColor(tester, '1042'), colors.primary);
        expect(textColor(tester, 'رقم الطلب'), colors.primary);
      },
    );

    testWidgets('should show the number left to right', (tester) async {
      // Arrange + Act
      await pump(tester, const HikaStamp.order(number: 1042));

      // Assert
      expect(
        tester.widget<Text>(find.text('1042')).textDirection,
        TextDirection.ltr,
      );
    });

    testWidgets(
      'should draw positive rings with check and money in positiveDeep '
      'when delivered',
      (tester) async {
        // Arrange + Act
        await pump(tester, const HikaStamp.delivered(amount: 17));

        // Assert
        expect(logo(tester, HikaLogoVariant.rings).color, colors.positive);
        final check = tester.widget<HikaIcon>(find.byType(HikaIcon));
        expect(
          (check.icon, check.size, check.color),
          (HikaIcons.check, 36, colors.positiveDeep),
        );
        expect(textColor(tester, amountText), colors.positiveDeep);
        expect(textColor(tester, 'أضيف إلى رصيدك'), colors.positiveDeep);
      },
    );

    testWidgets('should read one label with the number', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, const HikaStamp.order(number: 1042));

      // Assert
      expect(find.bySemanticsLabel('رقم الطلب 1042'), findsOneWidget);
      expect(find.bySemanticsLabel('1042'), findsNothing);
      semantics.dispose();
    });

    testWidgets('should read one label with the amount', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, const HikaStamp.delivered(amount: 17));

      // Assert
      expect(find.bySemanticsLabel('أضيف إلى رصيدك 17 ج.م'), findsOneWidget);
      expect(find.bySemanticsLabel(amountText), findsNothing);
      semantics.dispose();
    });

    group('moment', () {
      testWidgets('should start at 130 percent and −14 degrees and be hidden', (
        tester,
      ) async {
        // Arrange + Act
        await pumpMoment(tester, const HikaStamp.order(number: 1042));

        // Assert
        expect(transform(tester), stampedAt(1.3, -14));
        expect(fade(tester), 0);
      });

      testWidgets(
        'should end at 100 percent and −8 degrees after 400 + 450 ms',
        (tester) async {
          // Arrange
          await pumpMoment(tester, const HikaStamp.order(number: 1042));

          // Act
          await tester.pump(HikaStamp.delay);
          await tester.pump(HikaMotion.moment);

          // Assert
          expect(transform(tester), stampedAt(1, -8));
          expect(fade(tester), 1);
        },
      );

      testWidgets('should fire one haptic at the hit', (tester) async {
        // Arrange
        final haptics = recordHaptics(tester);
        await pumpMoment(tester, const HikaStamp.order(number: 1042));

        // Act + Assert: the hit = 400 delay + 2 of 3 steps of 450 = 700 ms
        await tester.pump(const Duration(milliseconds: 699));
        expect(haptics, isEmpty);
        await tester.pump(const Duration(milliseconds: 2));
        expect(haptics, [medium]);
        await tester.pump(HikaMotion.moment);
        expect(haptics, [medium]);
      });

      testWidgets('should only fade over base when animations are disabled', (
        tester,
      ) async {
        // Arrange
        await pumpMoment(
          tester,
          const HikaStamp.order(number: 1042),
          disableAnimations: true,
        );
        expect(transform(tester), stampedAt(1, -8));
        expect(fade(tester), 0);

        // Act
        await tester.pump(HikaStamp.delay + HikaMotion.base ~/ 2);

        // Assert
        expect(transform(tester), stampedAt(1, -8));
        expect(fade(tester), closeTo(0.5, 0.01));
        await tester.pump(HikaMotion.base ~/ 2);
        expect(fade(tester), 1);
      });

      testWidgets('should still fire the haptic when animations are disabled', (
        tester,
      ) async {
        // Arrange
        final haptics = recordHaptics(tester);

        // Act
        await pumpMoment(
          tester,
          const HikaStamp.order(number: 1042),
          disableAnimations: true,
        );
        await tester.pump(HikaStamp.delay + HikaMotion.base);

        // Assert
        expect(haptics, [medium]);
      });

      testWidgets('should show the end state at once when animate is false', (
        tester,
      ) async {
        // Arrange
        final haptics = recordHaptics(tester);

        // Act
        await pumpMoment(
          tester,
          const HikaStamp.delivered(amount: 17, animate: false),
        );

        // Assert
        expect(transform(tester), stampedAt(1, -8));
        expect(fade(tester), 1);
        expect(tester.hasRunningAnimations, isFalse);
        expect(haptics, isEmpty);
      });

      testWidgets('should dispose the controller', (tester) async {
        // Arrange
        await pumpMoment(tester, const HikaStamp.order(number: 1042));
        await tester.pump(HikaStamp.delay);

        // Act: leave mid moment
        await tester.pumpWidget(const SizedBox());

        // Assert: an undisposed running ticker throws on dispose
        expect(tester.takeException(), isNull);
      });
    });

    group('placed', () {
      const placed = HikaStamp.placed(number: 1024);

      testWidgets('should be 120, turned −8 degrees and at 0.94 opacity', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, placed);

        // Assert
        expect(tester.getSize(find.byType(HikaStamp)), const Size(120, 120));
        expect(transform(tester), stampedAt(1, -8));
        expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 0.94);
      });

      testWidgets(
        'should draw primary rings, the word at 46 and the number with no '
        'small text',
        (tester) async {
          // Arrange + Act
          await pump(tester, placed);

          // Assert
          final rings = logo(tester, HikaLogoVariant.rings);
          final word = logo(tester, HikaLogoVariant.word);
          expect((rings.width, rings.color), (120, colors.primary));
          expect((word.width, word.color), (46, colors.primary));
          final number = tester.widget<Text>(find.text('#1024')).style;
          expect((number?.fontSize, number?.color), (23, colors.primary));
          expect(find.text('رقم الطلب'), findsNothing);
        },
      );

      testWidgets('should draw everything in infoFg when waiting', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, const HikaStamp.placed(number: 1024, waiting: true));

        // Assert
        expect(logo(tester, HikaLogoVariant.rings).color, colors.infoFg);
        expect(logo(tester, HikaLogoVariant.word).color, colors.infoFg);
        expect(textColor(tester, '#1024'), colors.infoFg);
        expect(tester.getSize(find.byType(HikaStamp)), const Size(120, 120));
      });

      testWidgets('should fire one haptic at the hit when waiting', (
        tester,
      ) async {
        // Arrange
        final haptics = recordHaptics(tester);
        await pumpMoment(
          tester,
          const HikaStamp.placed(number: 1024, waiting: true),
        );

        // Act
        await tester.pump(HikaStamp.delay + HikaMotion.moment);

        // Assert
        expect(haptics, [medium]);
      });

      testWidgets('should show the number left to right', (tester) async {
        // Arrange + Act
        await pump(tester, placed);

        // Assert
        expect(
          tester.widget<Text>(find.text('#1024')).textDirection,
          TextDirection.ltr,
        );
      });

      testWidgets('should read one label with the number', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, placed);

        // Assert
        expect(find.bySemanticsLabel('رقم الطلب 1024'), findsOneWidget);
        expect(find.bySemanticsLabel('#1024'), findsNothing);
        semantics.dispose();
      });

      testWidgets('should start at 130 percent and −14 degrees and be hidden', (
        tester,
      ) async {
        // Arrange + Act
        await pumpMoment(tester, placed);

        // Assert
        expect(transform(tester), stampedAt(1.3, -14));
        expect(fade(tester), 0);
      });

      testWidgets(
        'should end at 100 percent and −8 degrees after 400 + 450 ms',
        (tester) async {
          // Arrange
          await pumpMoment(tester, placed);

          // Act
          await tester.pump(HikaStamp.delay + HikaMotion.moment);

          // Assert
          expect(transform(tester), stampedAt(1, -8));
          expect(fade(tester), 1);
        },
      );

      testWidgets('should fire one haptic at the hit', (tester) async {
        // Arrange
        final haptics = recordHaptics(tester);
        await pumpMoment(tester, placed);

        // Act + Assert: the hit = 400 delay + 2 of 3 steps of 450 = 700 ms
        await tester.pump(const Duration(milliseconds: 699));
        expect(haptics, isEmpty);
        await tester.pump(const Duration(milliseconds: 2));
        expect(haptics, [medium]);
        await tester.pump(HikaMotion.moment);
        expect(haptics, [medium]);
      });

      testWidgets('should call onDone once at 850 ms', (tester) async {
        // Arrange
        var done = 0;
        await pumpMoment(
          tester,
          HikaStamp.placed(number: 1024, onDone: () => done++),
        );

        // Act + Assert
        await tester.pump(const Duration(milliseconds: 849));
        expect(done, 0);
        await tester.pump(const Duration(milliseconds: 1));
        expect(done, 1);
        await tester.pump(HikaMotion.moment);
        expect(done, 1);
      });

      testWidgets(
        'should call onDone once at 600 ms when animations are disabled',
        (tester) async {
          // Arrange
          var done = 0;
          await pumpMoment(
            tester,
            HikaStamp.placed(number: 1024, onDone: () => done++),
            disableAnimations: true,
          );

          // Act + Assert
          await tester.pump(const Duration(milliseconds: 599));
          expect(done, 0);
          await tester.pump(const Duration(milliseconds: 1));
          expect(done, 1);
          await tester.pump(HikaMotion.moment);
          expect(done, 1);
        },
      );

      testWidgets(
        'should call onDone once at 600 ms when the phone disables animations',
        (tester) async {
          // Arrange
          tester.platformDispatcher.accessibilityFeaturesTestValue =
              const FakeAccessibilityFeatures(disableAnimations: true);
          addTearDown(tester.platformDispatcher.clearAllTestValues);
          var done = 0;
          await pumpMoment(
            tester,
            HikaStamp.placed(number: 1024, onDone: () => done++),
            disableAnimations: true,
          );

          // Act + Assert
          await tester.pump(const Duration(milliseconds: 599));
          expect(done, 0);
          await tester.pump(const Duration(milliseconds: 1));
          expect(done, 1);
        },
      );

      testWidgets('should call onDone once at once when animate is false', (
        tester,
      ) async {
        // Arrange
        var done = 0;
        final haptics = recordHaptics(tester);

        // Act
        await pumpMoment(
          tester,
          HikaStamp.placed(number: 1024, animate: false, onDone: () => done++),
        );

        // Assert
        expect(done, 1);
        expect(fade(tester), 1);
        await tester.pump(HikaStamp.delay + HikaMotion.moment);
        expect(done, 1);
        expect(haptics, isEmpty);
      });

      testWidgets('should not call onDone when the stamp is gone', (
        tester,
      ) async {
        // Arrange
        var done = 0;
        await pumpMoment(
          tester,
          HikaStamp.placed(number: 1024, onDone: () => done++),
        );
        await tester.pump(HikaStamp.delay);

        // Act: leave mid moment
        await tester.pumpWidget(const SizedBox());
        await tester.pump(HikaMotion.moment);

        // Assert
        expect(done, 0);
        expect(tester.takeException(), isNull);
      });
    });
  });
}
