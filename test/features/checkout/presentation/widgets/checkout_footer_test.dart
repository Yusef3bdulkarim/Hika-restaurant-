import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_spinner.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/order_request.dart';
import 'package:hika_app/features/checkout/domain/entities/place_order_result.dart';
import 'package:hika_app/features/checkout/domain/entities/sent_order.dart';
import 'package:hika_app/features/checkout/presentation/bloc/order_send_bloc.dart';
import 'package:hika_app/features/checkout/presentation/widgets/checkout_footer.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';

const _confirm = 'تأكيد الطلب';
const _toTransfer = 'متابعة إلى التحويل';
const _backToCart = 'العودة إلى السلة';
const _sending = 'جار إرسال الطلب';
const _checking = 'جار التأكد';
const _retry = 'إعادة المحاولة';

OrderSendChanged _changed() => OrderSendChanged(
  request: OrderRequest(
    id: 'order-1',
    lines: [ItemLine(itemId: 'pizza', name: 'بيتزا', qty: 1, unitPrice: 170)],
    promoCode: null,
    useBalance: false,
    method: CheckoutMethod.delivery,
    addressId: 'home',
    time: const AsapChoice(),
    phone: '01012345678',
    payment: PaymentMethod.cash,
    seen: const SeenBill(discount: 0, deliveryFee: 25, balance: 0),
  ),
  answer: OrderChanged(
    preview: CartPreview(
      lines: const {'pizza': LineOk(unitPrice: 180)},
      subtotal: 180,
      code: null,
      freeDelivery: null,
      balance: null,
      points: null,
      deliveryFee: 25,
      delivery: null,
      savings: 0,
      total: 205,
    ),
    time: null,
    transferOff: null,
  ),
  seq: 1,
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));

  /// Pumps the footer on a [width] wide screen and counts the taps.
  Future<List<void>> pump(
    WidgetTester tester, {
    CheckoutFooterKind kind = CheckoutFooterKind.confirm,
    int? total = 403,
    bool isBusy = false,
    bool isEnabled = true,
    OrderSendState send = const OrderSendIdle(),
    double width = 360,
    double textScale = 1,
  }) async {
    final taps = <void>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Scaffold(
            body: Center(
              child: SizedBox(
                width: width,
                child: CheckoutFooter(
                  kind: kind,
                  total: total,
                  isBusy: isBusy,
                  isEnabled: isEnabled,
                  onTap: () => taps.add(null),
                  send: send,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return taps;
  }

  HikaButton buttonOf(WidgetTester tester) =>
      tester.widget<HikaButton>(find.byType(HikaButton));

  group('CheckoutFooter', () {
    testWidgets('should say «تأكيد الطلب» with the total when the order is '
        'paid in cash', (tester) async {
      await pump(tester);

      expect(find.text(_confirm), findsOneWidget);
      expect(find.text(l10n.money(403)), findsOneWidget);
    });

    testWidgets('should read the label and the total as one button', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pump(tester);

      expect(
        find.bySemanticsLabel(l10n.buttonWithPrice(_confirm, l10n.money(403))),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('should say «متابعة إلى التحويل» when the order is paid by '
        'a transfer', (tester) async {
      await pump(tester, kind: CheckoutFooterKind.toTransfer);

      expect(find.text(_toTransfer), findsOneWidget);
      expect(find.text(l10n.money(403)), findsOneWidget);
    });

    testWidgets('should say «العودة إلى السلة» with no total when every item '
        'is out', (tester) async {
      await pump(tester, kind: CheckoutFooterKind.backToCart, total: null);

      expect(find.text(_backToCart), findsOneWidget);
      expect(buttonOf(tester).price, isNull);
    });

    testWidgets('should call onTap once when the button is tapped', (
      tester,
    ) async {
      final taps = await pump(tester);

      await tester.tap(find.byType(HikaButton));

      expect(taps, hasLength(1));
    });

    testWidgets('should show the spinner and take no tap when busy', (
      tester,
    ) async {
      final taps = await pump(tester, isBusy: true);

      await tester.tap(find.byType(HikaButton));

      expect(find.byType(HikaSpinner), findsOneWidget);
      expect(taps, isEmpty);
    });

    testWidgets('should be off and take no tap when not enabled', (
      tester,
    ) async {
      final taps = await pump(tester, isEnabled: false);

      await tester.tap(find.byType(HikaButton));

      expect(buttonOf(tester).onPressed, isNull);
      expect(find.byType(HikaSpinner), findsNothing);
      expect(taps, isEmpty);
    });

    testWidgets('should not overflow at 130 percent font size on a 360 wide '
        'screen', (tester) async {
      await pump(
        tester,
        kind: CheckoutFooterKind.toTransfer,
        total: 20400,
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
    });

    group('sending', () {
      for (final (name, send, text) in [
        ('the order is on its way', const OrderSending(), _sending),
        (
          'the app asks whether the order arrived',
          const OrderSendChecking(),
          _checking,
        ),
        (
          'the order arrived and the page is about to be replaced',
          const OrderSendArrived(
            sent: SentOrder(id: 'order-1', cart: Cart.empty),
            number: 1024,
            isWatched: true,
          ),
          _sending,
        ),
      ]) {
        testWidgets('should show the spinner with «$text» and no total when '
            '$name', (tester) async {
          // Act
          await pump(tester, send: send);

          // Assert
          expect(find.byType(HikaSpinner), findsOneWidget);
          expect(find.text(text), findsWidgets);
          expect(buttonOf(tester).loadingLabel, text);
          expect(buttonOf(tester).price, isNull);
        });

        testWidgets('should take no tap when $name', (tester) async {
          // Arrange
          final taps = await pump(tester, send: send);

          // Act
          await tester.tap(find.byType(HikaButton));

          // Assert
          expect(taps, isEmpty);
        });

        testWidgets('should stay red, not off, when $name', (tester) async {
          // Act
          await pump(tester, send: send);

          // Assert
          expect(buttonOf(tester).onPressed, isNotNull);
          expect(buttonOf(tester).isLoading, isTrue);
        });

        testWidgets('should be read as «$text» once when $name', (
          tester,
        ) async {
          // Arrange
          final semantics = tester.ensureSemantics();

          // Act
          await pump(tester, send: send);

          // Assert
          expect(find.bySemanticsLabel(text), findsOneWidget);
          semantics.dispose();
        });
      }
    });

    group('retry', () {
      for (final (name, send) in <(String, OrderSendState)>[
        ('nobody knows if the order arrived', const OrderSendUnknown()),
        ('the order is not there', const OrderSendMissing(isWatched: true)),
      ]) {
        testWidgets('should say «إعادة المحاولة» with no total when $name', (
          tester,
        ) async {
          // Act
          await pump(tester, send: send);

          // Assert
          expect(find.text(_retry), findsOneWidget);
          expect(find.text(_confirm), findsNothing);
          expect(find.text(l10n.money(403)), findsNothing);
          expect(buttonOf(tester).price, isNull);
          expect(find.byType(HikaSpinner), findsNothing);
        });

        testWidgets('should call onTap once on one tap when $name', (
          tester,
        ) async {
          // Arrange
          final taps = await pump(tester, send: send);

          // Act
          await tester.tap(find.byType(HikaButton));

          // Assert
          expect(taps, hasLength(1));
        });
      }
    });

    group('no sending', () {
      for (final (name, send) in <(String, OrderSendState)>[
        ('idle', const OrderSendIdle()),
        (
          'rejected offline',
          const OrderSendRejected(reason: OrderRejection.offline, seq: 1),
        ),
        (
          'rejected failed',
          const OrderSendRejected(reason: OrderRejection.failed, seq: 1),
        ),
        ('changed', _changed()),
        ('refused', const OrderSendRefused(refusal: AddressGone(), seq: 1)),
      ]) {
        testWidgets('should say «تأكيد الطلب» with the total and take a tap '
            'when $name', (tester) async {
          // Arrange
          final taps = await pump(tester, send: send);

          // Act
          await tester.tap(find.byType(HikaButton));

          // Assert
          expect(find.text(_confirm), findsOneWidget);
          expect(find.text(l10n.money(403)), findsOneWidget);
          expect(find.byType(HikaSpinner), findsNothing);
          expect(taps, hasLength(1));
        });
      }
    });

    for (final (name, send) in <(String, OrderSendState)>[
      ('sending', const OrderSending()),
      ('checking', const OrderSendChecking()),
      ('missing', const OrderSendMissing(isWatched: true)),
    ]) {
      testWidgets('should not overflow at 130 percent font size on a 360 '
          'wide screen when $name', (tester) async {
        // Act
        await pump(tester, send: send, textScale: 1.3);

        // Assert
        expect(tester.takeException(), isNull);
      });
    }
  });
}
