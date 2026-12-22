import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_radio_card.dart';
import 'package:hika_app/core/widgets/inline_alert.dart';
import 'package:hika_app/core/widgets/skeleton.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_options.dart';
import 'package:hika_app/features/checkout/presentation/bloc/checkout_bloc.dart';
import 'package:hika_app/features/checkout/presentation/widgets/checkout_payment_part.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';

const _title = 'طريقة الدفع';
const _cash = 'الدفع نقدا';
const _courier = 'للمندوب عند الاستلام';
const _branch = 'في الفرع عند الاستلام';
const _vodafone = 'Vodafone Cash';
const _instapay = 'InstaPay';
const _hint = 'التحويل ثم رفع صورة الإيصال';
const _onlyTime = 'الدفع نقدا فقط لضيق الوقت';
const _onlyArea = 'الدفع نقدا فقط لهذه المنطقة';
const _loading = 'جار التحميل';
const _lostTime = 'لم يعد الوقت يكفي للتحويل وأصبح الدفع نقدا';
const _lostVodafone = 'لم يعد الدفع عبر Vodafone Cash متاحا وأصبح الدفع نقدا';
const _lostInstapay = 'لم يعد الدفع عبر InstaPay متاحا وأصبح الدفع نقدا';

const _bothOn = [PaymentMethod.vodafoneCash, PaymentMethod.instapay];

/// The options of an open delivery area with [transfers] switched on.
CheckoutOptions _options({List<PaymentMethod> transfers = _bothOn}) =>
    CheckoutOptions(
      place: PlaceState.ok,
      asap: const AsapOk(minutes: 45, transfer: true),
      days: const [],
      transfers: transfers,
    );

void main() {
  /// Pumps the part on a [width] wide screen, in a scroll as in the page,
  /// and collects the methods [CheckoutPaymentPart.onChosen] reported.
  Future<List<PaymentMethod>> pump(
    WidgetTester tester, {
    CheckoutMethod method = CheckoutMethod.delivery,
    CheckoutOptions? options,
    CheckoutLoad times = CheckoutLoad.ready,
    PaymentMethod payment = PaymentMethod.cash,
    TransferLostReason? transferBlock,
    ({TransferLostReason reason, PaymentMethod method})? transferLost,
    double width = 360,
    double textScale = 1,
  }) async {
    final chosen = <PaymentMethod>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Material(
            child: SingleChildScrollView(
              child: Center(
                child: SizedBox(
                  width: width,
                  child: CheckoutPaymentPart(
                    method: method,
                    options: options,
                    times: times,
                    payment: payment,
                    transferBlock: transferBlock,
                    onChosen: chosen.add,
                    transferLost: transferLost,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return chosen;
  }

  /// Every text of the part, from the title down.
  List<String?> textsOf(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(find.byType(Text))) text.data,
  ];

  /// The cards, in the order they are shown.
  List<HikaRadioCard> cardsOf(WidgetTester tester) =>
      tester.widgetList<HikaRadioCard>(find.byType(HikaRadioCard)).toList();

  /// The card whose title is [title].
  Finder cardOf(String title) =>
      find.ancestor(of: find.text(title), matching: find.byType(HikaRadioCard));

  group('CheckoutPaymentPart', () {
    testWidgets('should show cash, Vodafone Cash and InstaPay in this order '
        'when both transfers are on', (tester) async {
      await pump(tester, options: _options());

      expect(textsOf(tester), [
        _title,
        _cash,
        _courier,
        _vodafone,
        _hint,
        _instapay,
        _hint,
      ]);
    });

    for (final (payment, title) in [
      (PaymentMethod.cash, _cash),
      (PaymentMethod.vodafoneCash, _vodafone),
      (PaymentMethod.instapay, _instapay),
    ]) {
      testWidgets('should mark the card of $payment alone as selected when '
          'it is the payment', (tester) async {
        await pump(tester, options: _options(), payment: payment);

        final selected = [
          for (final card in cardsOf(tester))
            if (card.selected) card.title,
        ];
        expect(selected, [title]);
      });
    }

    testWidgets('should show only the transfer methods that are on', (
      tester,
    ) async {
      await pump(
        tester,
        options: _options(transfers: const [PaymentMethod.instapay]),
      );

      expect(textsOf(tester), [_title, _cash, _courier, _instapay, _hint]);
    });

    testWidgets('should show cash alone with no reason when no transfer is '
        'on', (tester) async {
      await pump(
        tester,
        options: _options(transfers: const []),
        transferBlock: TransferLostReason.time,
      );

      expect(textsOf(tester), [_title, _cash, _courier]);
    });

    testWidgets('should write the courier line under cash when the method is '
        'delivery', (tester) async {
      await pump(tester, options: _options());

      expect(find.text(_courier), findsOneWidget);
      expect(find.text(_branch), findsNothing);
    });

    testWidgets('should write the branch line under cash when the method is '
        'pickup', (tester) async {
      await pump(tester, options: _options(), method: CheckoutMethod.pickup);

      expect(find.text(_branch), findsOneWidget);
      expect(find.text(_courier), findsNothing);
    });

    testWidgets('should turn the transfer cards off with the time reason when '
        'the block is time', (tester) async {
      await pump(
        tester,
        options: _options(),
        transferBlock: TransferLostReason.time,
      );

      final cards = cardsOf(tester);
      expect(cards.map((card) => card.onTap != null), [true, false, false]);
      expect(textsOf(tester).last, _onlyTime);
    });

    testWidgets('should turn the transfer cards off with the area reason when '
        'the block is by phone', (tester) async {
      await pump(
        tester,
        options: _options(),
        transferBlock: TransferLostReason.byPhone,
      );

      final cards = cardsOf(tester);
      expect(cards.map((card) => card.onTap != null), [true, false, false]);
      expect(textsOf(tester).last, _onlyArea);
    });

    testWidgets('should keep the transfer cards on with no reason when the '
        'block is a method that is off', (tester) async {
      await pump(
        tester,
        options: _options(),
        transferBlock: TransferLostReason.methodOff,
      );

      final cards = cardsOf(tester);
      expect(cards.map((card) => card.onTap != null), [true, true, true]);
      expect(find.text(_onlyTime), findsNothing);
      expect(find.text(_onlyArea), findsNothing);
    });

    testWidgets('should read an off card as disabled for screen readers', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();

      await pump(
        tester,
        options: _options(),
        transferBlock: TransferLostReason.time,
      );

      expect(
        tester.getSemantics(find.text(_vodafone)),
        isSemantics(isEnabled: false, hasCheckedState: true, isChecked: false),
      );
      semantics.dispose();
    });

    testWidgets('should show two gray cards after cash when the times load', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();

      await pump(tester, times: CheckoutLoad.loading);

      expect(textsOf(tester), [_title, _cash, _courier]);
      expect(find.byType(SkeletonBox), findsNWidgets(2));
      expect(
        tester.getSemantics(find.byType(HikaShimmer)),
        isSemantics(label: _loading),
      );
      semantics.dispose();
    });

    testWidgets('should show cash alone when the times failed', (tester) async {
      await pump(tester, times: CheckoutLoad.failed);

      expect(textsOf(tester), [_title, _cash, _courier]);
      expect(find.byType(SkeletonBox), findsNothing);
    });

    testWidgets('should show cash alone when the times are offline', (
      tester,
    ) async {
      await pump(tester, times: CheckoutLoad.offline);

      expect(textsOf(tester), [_title, _cash, _courier]);
      expect(find.byType(SkeletonBox), findsNothing);
    });

    for (final (title, method) in [
      (_cash, PaymentMethod.cash),
      (_vodafone, PaymentMethod.vodafoneCash),
      (_instapay, PaymentMethod.instapay),
    ]) {
      testWidgets('should report $method once when its card is tapped', (
        tester,
      ) async {
        final chosen = await pump(
          tester,
          options: _options(),
          payment: PaymentMethod.instapay,
        );

        await tester.tap(cardOf(title));
        await tester.pump();

        expect(chosen, [method]);
      });
    }

    testWidgets('should report nothing when an off card is tapped', (
      tester,
    ) async {
      final chosen = await pump(
        tester,
        options: _options(),
        transferBlock: TransferLostReason.time,
      );

      await tester.tap(cardOf(_vodafone));
      await tester.tap(cardOf(_instapay));
      await tester.pump();

      expect(chosen, isEmpty);
    });

    testWidgets('should be one named radio group for screen readers', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();

      await pump(tester, options: _options());

      final group = find.semantics.byPredicate(
        (node) => node.role == SemanticsRole.radioGroup,
      );
      expect(group, findsOne);
      expect(group.evaluate().single.label, _title);
      semantics.dispose();
    });

    testWidgets('should not overflow at 130 percent font on a 360 wide '
        'screen when the transfer cards are off', (tester) async {
      await pump(
        tester,
        options: _options(),
        transferBlock: TransferLostReason.byPhone,
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
      expect(textsOf(tester).last, _onlyArea);
    });

    group('lost transfer', () {
      /// The titles of the cards that are selected.
      List<String> selectedOf(WidgetTester tester) => [
        for (final card in cardsOf(tester))
          if (card.selected) card.title,
      ];

      testWidgets('should show the time alert over the cards with cash chosen '
          'when no time is left for the transfer', (tester) async {
        // Act
        await pump(
          tester,
          options: _options(),
          transferBlock: TransferLostReason.time,
          transferLost: (
            reason: TransferLostReason.time,
            method: PaymentMethod.vodafoneCash,
          ),
        );

        // Assert
        expect(textsOf(tester).take(3), [_title, _lostTime, _cash]);
        expect(
          tester.widget<InlineAlert>(find.byType(InlineAlert)).tone,
          InlineAlertTone.warning,
        );
        expect(selectedOf(tester), [_cash]);
      });

      for (final (method, name, text, left) in [
        (
          PaymentMethod.vodafoneCash,
          _vodafone,
          _lostVodafone,
          PaymentMethod.instapay,
        ),
        (
          PaymentMethod.instapay,
          _instapay,
          _lostInstapay,
          PaymentMethod.vodafoneCash,
        ),
      ]) {
        testWidgets('should name $name in the alert with cash chosen '
            'when the restaurant switched $name off', (tester) async {
          // Act
          await pump(
            tester,
            options: _options(transfers: [left]),
            transferLost: (
              reason: TransferLostReason.methodOff,
              method: method,
            ),
          );

          // Assert
          expect(textsOf(tester).take(3), [_title, text, _cash]);
          expect(find.text(name), findsNothing);
          expect(selectedOf(tester), [_cash]);
        });
      }

      testWidgets('should show no alert over the cards '
          'when the area is told by phone now', (tester) async {
        // Act
        await pump(
          tester,
          options: _options(),
          transferBlock: TransferLostReason.byPhone,
          transferLost: (
            reason: TransferLostReason.byPhone,
            method: PaymentMethod.vodafoneCash,
          ),
        );

        // Assert
        expect(find.byType(InlineAlert), findsNothing);
        expect(textsOf(tester).last, _onlyArea);
      });

      testWidgets('should show no alert when no transfer was lost', (
        tester,
      ) async {
        // Act
        await pump(tester, options: _options());

        // Assert
        expect(find.byType(InlineAlert), findsNothing);
      });

      testWidgets('should announce the alert when it appears', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(
          tester,
          options: _options(),
          transferBlock: TransferLostReason.time,
          transferLost: (
            reason: TransferLostReason.time,
            method: PaymentMethod.instapay,
          ),
        );

        // Assert
        expect(
          tester.getSemantics(find.text(_lostTime)),
          isSemantics(label: _lostTime, isLiveRegion: true),
        );
        semantics.dispose();
      });

      for (final (kind, transfers, block, lost) in [
        (
          'no time',
          _bothOn,
          TransferLostReason.time,
          (reason: TransferLostReason.time, method: PaymentMethod.instapay),
        ),
        (
          'Vodafone Cash off',
          const [PaymentMethod.instapay],
          null,
          (
            reason: TransferLostReason.methodOff,
            method: PaymentMethod.vodafoneCash,
          ),
        ),
      ]) {
        testWidgets('should not overflow at 130 percent font on a 360 wide '
            'screen when the transfer was lost for $kind', (tester) async {
          // Act
          await pump(
            tester,
            options: _options(transfers: transfers),
            transferBlock: block,
            transferLost: lost,
            textScale: 1.3,
          );

          // Assert
          expect(tester.takeException(), isNull);
        });
      }
    });
  });
}
