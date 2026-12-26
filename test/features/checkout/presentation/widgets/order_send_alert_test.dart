import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_spinner.dart';
import 'package:hika_app/core/widgets/inline_alert.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/order_request.dart';
import 'package:hika_app/features/checkout/domain/entities/place_order_result.dart';
import 'package:hika_app/features/checkout/domain/entities/sent_order.dart';
import 'package:hika_app/features/checkout/presentation/bloc/order_send_bloc.dart';
import 'package:hika_app/features/checkout/presentation/widgets/order_send_alert.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';

const _checking = 'جار التأكد من وصول طلبك';
const _offline = 'لا يوجد اتصال بالإنترنت';
const _unknownMessage = 'سنتأكد من وصول طلبك عند عودة الاتصال';
const _missing = 'لم يصل الطلب';
const _missingMessage = 'لم يسجل الطلب ولم يخصم أي مبلغ';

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
      codeRule: null,
      freeDelivery: null,
      balance: null,
      points: null,
      earn: null,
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
  /// Pumps the alert for [state] on a [width] wide screen.
  Future<void> pump(
    WidgetTester tester,
    OrderSendState state, {
    double width = 360,
    double textScale = 1,
  }) async {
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
                child: OrderSendAlert(state: state),
              ),
            ),
          ),
        ),
      ),
    );
  }

  InlineAlert alertOf(WidgetTester tester) =>
      tester.widget<InlineAlert>(find.byType(InlineAlert));

  group('OrderSendAlert', () {
    group('checking', () {
      testWidgets('should show «جار التأكد من وصول طلبك» with a spinner when '
          'the app asks whether the order arrived', (tester) async {
        // Act
        await pump(tester, const OrderSendChecking());

        // Assert
        expect(find.text(_checking), findsOneWidget);
        expect(find.byType(HikaSpinner), findsOneWidget);
      });

      testWidgets('should be gray when the app asks whether the order '
          'arrived', (tester) async {
        // Act
        await pump(tester, const OrderSendChecking());

        // Assert
        final box = tester.widget<Container>(
          find
              .ancestor(
                of: find.text(_checking),
                matching: find.byType(Container),
              )
              .first,
        );
        expect(
          (box.decoration! as BoxDecoration).color,
          HikaColors.light.surfaceMuted,
        );
      });
    });

    group('unknown', () {
      testWidgets('should show the gray alert with no connection and its '
          'second line when nobody knows if the order arrived', (tester) async {
        // Act
        await pump(tester, const OrderSendUnknown());

        // Assert
        final alert = alertOf(tester);
        expect(alert.tone, InlineAlertTone.neutral);
        expect(alert.title, _offline);
        expect(alert.message, _unknownMessage);
        expect(find.byType(HikaSpinner), findsNothing);
      });
    });

    group('missing', () {
      testWidgets('should show the red alert with its second line when the '
          'order is not there', (tester) async {
        // Act
        await pump(tester, const OrderSendMissing(isWatched: true));

        // Assert
        final alert = alertOf(tester);
        expect(alert.tone, InlineAlertTone.error);
        expect(alert.title, _missing);
        expect(alert.message, _missingMessage);
      });
    });

    group('announced', () {
      for (final (name, state, label) in [
        ('checking', const OrderSendChecking(), _checking),
        ('unknown', const OrderSendUnknown(), '$_offline\n$_unknownMessage'),
        (
          'missing',
          const OrderSendMissing(isWatched: true),
          '$_missing\n$_missingMessage',
        ),
      ]) {
        testWidgets('should be read when it appears when $name', (
          tester,
        ) async {
          // Arrange
          final semantics = tester.ensureSemantics();

          // Act
          await pump(tester, state);

          // Assert
          expect(
            tester.getSemantics(
              find
                  .descendant(
                    of: find.byType(OrderSendAlert),
                    matching: find.byType(Semantics),
                  )
                  .first,
            ),
            isSemantics(label: label, isLiveRegion: true),
          );
          semantics.dispose();
        });
      }
    });

    group('no alert', () {
      for (final (name, state) in <(String, OrderSendState)>[
        ('idle', const OrderSendIdle()),
        ('sending', const OrderSending()),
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
        (
          'arrived',
          const OrderSendArrived(
            sent: SentOrder(id: 'order-1', cart: Cart.empty),
            number: 1024,
            isWatched: true,
          ),
        ),
      ]) {
        testWidgets('should show nothing when $name', (tester) async {
          // Act
          await pump(tester, state);

          // Assert
          expect(find.byType(InlineAlert), findsNothing);
          expect(find.byType(HikaSpinner), findsNothing);
          expect(find.byType(Text), findsNothing);
        });
      }
    });

    for (final (name, state) in [
      ('checking', const OrderSendChecking()),
      ('unknown', const OrderSendUnknown()),
      ('missing', const OrderSendMissing(isWatched: true)),
    ]) {
      testWidgets('should not overflow at 130 percent font size on a 360 '
          'wide screen when $name', (tester) async {
        // Act
        await pump(tester, state, textScale: 1.3);

        // Assert
        expect(tester.takeException(), isNull);
      });
    }
  });
}
