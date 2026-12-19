import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_radii.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_switch.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_balance_panel.dart';

void main() {
  const colors = HikaColors.light;
  const border = Color(0xFFBFDCCA);
  const title = 'استخدام الرصيد';
  const unused = BalanceState(available: 17, minUse: 15, applied: 0, left: 17);
  const allUsed = BalanceState(available: 17, minUse: 15, applied: 17, left: 0);
  const partUsed = BalanceState(
    available: 100,
    minUse: 15,
    applied: 60,
    left: 40,
  );
  const belowMin = BalanceState(
    available: 12,
    minUse: 15,
    applied: 0,
    left: 12,
  );

  const points260 = Points(points: 260, value: 13);

  final l10n = lookupAppLocalizations(const Locale('ar'));
  final yours17 = 'رصيدك ${l10n.money(17)}';
  final yours100 = 'رصيدك ${l10n.money(100)}';
  final yours12 = 'رصيدك ${l10n.money(12)}';
  final allText = 'سيخصم ${l10n.money(17)} من الإجمالي';
  final partText = 'سيخصم ${l10n.money(60)} ويتبقى ${l10n.money(40)}';
  final minText = 'يستخدم الرصيد بدءا من ${l10n.money(15)}';

  String earned(String words, {int value = 13}) =>
      'ستكسب $words بقيمة ${l10n.money(value)} بعد التوصيل';
  final pointsText = earned('260 نقطة');

  Future<void> pump(
    WidgetTester tester,
    BalanceState? balance, {
    Points? points,
    bool isPointsPending = false,
    bool useBalance = true,
    bool pricedWithBalance = true,
    bool showAmounts = true,
    ValueChanged<bool>? onChanged,
    // A 360 screen, less the page margins, the card padding and its border.
    double width = 294,
    double textScale = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Material(
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: width,
              child: CartBalancePanel(
                balance: balance,
                useBalance: useBalance,
                pricedWithBalance: pricedWithBalance,
                showAmounts: showAmounts,
                onChanged: onChanged ?? (_) {},
                points: points,
                isPointsPending: isPointsPending,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  /// Every text of the panel, top to bottom.
  List<String> textsOf(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(find.byType(Text))) text.data!,
  ];

  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!.color;

  HikaSwitch switchOf(WidgetTester tester) =>
      tester.widget<HikaSwitch>(find.byType(HikaSwitch));

  final bar = find.byType(FractionallySizedBox);

  group('CartBalancePanel', () {
    group('off', () {
      testWidgets('should show the balance only when the switch is off', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, unused, useBalance: false, pricedWithBalance: false);

        // Assert
        expect(textsOf(tester), [title, yours17]);
      });

      testWidgets('should turn on when tapped', (tester) async {
        // Arrange
        final changes = <bool>[];
        await pump(
          tester,
          unused,
          useBalance: false,
          pricedWithBalance: false,
          onChanged: changes.add,
        );

        // Act
        await tester.tap(find.text(title));

        // Assert
        expect(changes, [true]);
      });
    });

    group('on', () {
      testWidgets('should show only what is taken off when all of the balance '
          'is used', (tester) async {
        // Arrange + Act
        await pump(tester, allUsed);

        // Assert
        expect(textsOf(tester), [title, allText]);
      });

      testWidgets('should show the balance, what is taken off and what stays '
          'when a part is used', (tester) async {
        // Arrange + Act
        await pump(tester, partUsed);

        // Assert
        expect(textsOf(tester), [title, yours100, partText]);
      });

      testWidgets('should show the balance only when nothing is taken off', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, unused);

        // Assert
        expect(textsOf(tester), [title, yours17]);
      });

      testWidgets('should draw only what is taken off in green when a part is '
          'used', (tester) async {
        // Arrange + Act
        await pump(tester, partUsed);

        // Assert
        expect(
          (colorOf(tester, yours100), colorOf(tester, partText)),
          (colors.textSecondary, colors.positiveDeep),
        );
      });

      testWidgets('should turn off when tapped', (tester) async {
        // Arrange
        final changes = <bool>[];
        await pump(tester, allUsed, onChanged: changes.add);

        // Act
        await tester.tap(find.text(title));

        // Assert
        expect(changes, [false]);
      });

      testWidgets('should be read as one toggle with its lines when a part is '
          'used', (tester) async {
        // Arrange + Act
        await pump(tester, partUsed);

        // Assert
        expect(
          tester.getSemantics(find.text(title)),
          isSemantics(
            label: '$title\n$yours100\n$partText',
            hasToggledState: true,
            isToggled: true,
            hasTapAction: true,
          ),
        );
      });
    });

    group('priced with the other switch position', () {
      testWidgets('should show the balance only when just turned on', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, unused, pricedWithBalance: false);

        // Assert
        expect(textsOf(tester), [title, yours17]);
      });

      testWidgets('should show the balance only when just turned off', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, partUsed, useBalance: false);

        // Assert
        expect(textsOf(tester), [title, yours100]);
      });

      testWidgets('should show the new switch position when just turned on', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, unused, pricedWithBalance: false);

        // Assert
        expect(switchOf(tester).value, isTrue);
      });
    });

    group('amounts off', () {
      for (final (name, balance, yours) in [
        ('all of the balance is used', allUsed, yours17),
        ('a part is used', partUsed, yours100),
      ]) {
        testWidgets('should show the balance only when $name', (tester) async {
          // Arrange + Act
          await pump(tester, balance, showAmounts: false);

          // Assert
          expect(textsOf(tester), [title, yours]);
        });
      }

      testWidgets('should still show the least balance when below it', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, belowMin, showAmounts: false);

        // Assert
        expect(textsOf(tester), [title, yours12, minText]);
      });
    });

    group('below min', () {
      testWidgets('should show the balance and the least one when below', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, belowMin, useBalance: false);

        // Assert
        expect(textsOf(tester), [title, yours12, minText]);
      });

      testWidgets('should be off when the switch was on', (tester) async {
        // Arrange + Act
        await pump(tester, belowMin);

        // Assert
        expect(switchOf(tester).value, isFalse);
      });

      testWidgets('should not call back when tapped', (tester) async {
        // Arrange
        final changes = <bool>[];
        await pump(tester, belowMin, onChanged: changes.add);

        // Act
        await tester.tap(find.text(title));
        await tester.tap(find.byType(HikaSwitch));

        // Assert
        expect(changes, isEmpty);
      });

      testWidgets('should say why in the warning color when below', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, belowMin);

        // Assert
        expect(colorOf(tester, minText), colors.warningFg);
      });

      testWidgets('should disable the switch when below', (tester) async {
        // Arrange + Act
        await pump(tester, belowMin);

        // Assert
        expect(switchOf(tester).onChanged, isNull);
      });

      testWidgets('should not dim the title when below', (tester) async {
        // Arrange + Act
        await pump(tester, belowMin);

        // Assert
        expect(colorOf(tester, title), colors.textPrimary);
      });

      testWidgets('should be usable when the balance is exactly the least', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          const BalanceState(available: 15, minUse: 15, applied: 15, left: 0),
        );

        // Assert
        expect(switchOf(tester).onChanged, isNotNull);
      });
    });

    group('balance color', () {
      for (final (name, balance, yours, useBalance, priced, showAmounts) in [
        ('off', unused, yours17, false, false, true),
        ('just turned on', unused, yours17, true, false, true),
        ('on with nothing taken off', unused, yours17, true, true, true),
        ('on with a local bill', allUsed, yours17, true, true, false),
        ('on with a part used', partUsed, yours100, true, true, true),
        ('below the least balance', belowMin, yours12, true, true, true),
      ]) {
        testWidgets('should be grey when $name', (tester) async {
          // Arrange + Act
          await pump(
            tester,
            balance,
            useBalance: useBalance,
            pricedWithBalance: priced,
            showAmounts: showAmounts,
          );

          // Assert
          expect(colorOf(tester, yours), colors.textSecondary);
        });
      }
    });

    group('points', () {
      testWidgets('should show the points under the balance when both are '
          'there', (tester) async {
        // Arrange + Act
        await pump(tester, allUsed, points: points260);

        // Assert
        expect(textsOf(tester), [title, allText, pointsText]);
      });

      testWidgets('should draw one line between the two when both are there', (
        tester,
      ) async {
        // Arrange + Act
        // The letters of the test font are wider than the real ones.
        await pump(tester, allUsed, points: points260, width: 600);

        // Assert
        final line = tester.getRect(find.byType(Divider));
        expect(line.height, 1);
        expect(line.top, tester.getRect(find.byType(HikaSwitch)).bottom + 10);
        expect(line.bottom, tester.getRect(find.text(pointsText)).top - 10);
      });

      testWidgets('should show the points only when there is no balance', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, null, points: points260);

        // Assert
        expect(textsOf(tester), [pointsText]);
        expect(find.byType(HikaSwitch), findsNothing);
        expect(find.byType(Divider), findsNothing);
      });

      testWidgets('should show the balance only when the order earns none', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, allUsed);

        // Assert
        expect(textsOf(tester), [title, allText]);
        expect(find.byType(Divider), findsNothing);
        expect(bar, findsNothing);
      });

      testWidgets('should be small and grey when shown', (tester) async {
        // Arrange + Act
        await pump(tester, null, points: points260);

        // Assert
        final style = tester.widget<Text>(find.text(pointsText)).style!;
        expect((style.fontSize, style.color), (13, colors.textSecondary));
      });

      testWidgets('should be read apart from the switch when both are there', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, allUsed, points: points260);

        // Assert
        expect(find.bySemanticsLabel('$title\n$allText'), findsOneWidget);
        expect(find.bySemanticsLabel(pointsText), findsOneWidget);
      });

      for (final (count, words) in [
        (1, 'نقطة واحدة'),
        (2, 'نقطتين'),
        (3, '3 نقاط'),
        (10, '10 نقاط'),
        (11, '11 نقطة'),
        (20, '20 نقطة'),
        (100, '100 نقطة'),
        (260, '260 نقطة'),
        (1260, '1,260 نقطة'),
      ]) {
        testWidgets('should say «$words» when the order earns $count', (
          tester,
        ) async {
          // Arrange + Act
          await pump(tester, null, points: Points(points: count, value: 7));

          // Assert
          expect(textsOf(tester), [earned(words, value: 7)]);
        });
      }
    });

    group('pending points', () {
      testWidgets('should show a bar in place of the points when they are '
          'priced', (tester) async {
        // Arrange + Act
        await pump(tester, allUsed, isPointsPending: true);

        // Assert
        expect(textsOf(tester), [title, allText]);
        expect(bar, findsOneWidget);
        expect(
          tester.getTopLeft(bar).dy,
          greaterThan(tester.getTopLeft(find.byType(Divider)).dy),
        );
      });

      testWidgets('should show the bar only when there is no balance', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, null, isPointsPending: true);

        // Assert
        expect(bar, findsOneWidget);
        expect(find.byType(Text), findsNothing);
        expect(find.byType(Divider), findsNothing);
      });

      testWidgets('should keep its height when the points come', (
        tester,
      ) async {
        // Arrange
        // The letters of the test font are wider than the real ones.
        await pump(tester, allUsed, isPointsPending: true, width: 600);
        final before = tester.getSize(find.byType(CartBalancePanel)).height;

        // Act
        await pump(tester, allUsed, points: points260, width: 600);

        // Assert
        expect(tester.getSize(find.byType(CartBalancePanel)).height, before);
      });
    });

    group('layout', () {
      for (final (name, balance, height) in const [
        ('74 high when it has one line under the title', allUsed, 74.0),
        ('90 high when it has two lines under the title', partUsed, 90.0),
      ]) {
        testWidgets('should be $name', (tester) async {
          // Arrange + Act
          // The letters of the test font are wider than the real ones.
          await pump(tester, balance, width: 600);

          // Assert
          expect(tester.getSize(find.byType(CartBalancePanel)).height, height);
        });
      }

      testWidgets('should keep 14 from both edges when shown', (tester) async {
        // Arrange + Act
        await pump(tester, allUsed);

        // Assert
        final panel = tester.getRect(find.byType(CartBalancePanel));
        // And a 1 border.
        expect(tester.getRect(find.text(title)).right, panel.right - 15);
        expect(tester.getRect(find.byType(HikaSwitch)).left, panel.left + 15);
      });

      testWidgets('should be green with a soft border when shown', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, allUsed, points: points260);

        // Assert
        final box = tester.widget<Container>(
          find
              .descendant(
                of: find.byType(CartBalancePanel),
                matching: find.byType(Container),
              )
              .first,
        );
        expect(
          box.decoration,
          BoxDecoration(
            color: colors.positiveTint,
            border: Border.all(color: border),
            borderRadius: BorderRadius.circular(HikaRadii.md),
          ),
        );
        expect(tester.widget<Divider>(find.byType(Divider)).color, border);
      });

      for (final (name, balance) in const [
        (
          'all of the balance is used',
          BalanceState(available: 12445, minUse: 15, applied: 12445, left: 0),
        ),
        (
          'a part is used',
          BalanceState(
            available: 25000,
            minUse: 15,
            applied: 12445,
            left: 12555,
          ),
        ),
        ('below min', belowMin),
      ]) {
        testWidgets('should not overflow at 130 % font and 360 wide when '
            '$name', (tester) async {
          // Arrange + Act
          await pump(
            tester,
            balance,
            points: const Points(points: 12460, value: 623),
            textScale: 1.3,
          );

          // Assert
          expect(tester.takeException(), isNull);
        });
      }
    });
  });
}
