import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/orders/domain/entities/order.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:hika_app/features/orders/domain/entities/receipt.dart';
import 'package:hika_app/features/orders/presentation/bloc/waiting_transfer_bloc.dart';
import 'package:hika_app/features/orders/presentation/widgets/hold_timer.dart';
import 'package:hika_app/features/orders/presentation/widgets/waiting_transfer_card.dart';

class _MockWaitingTransferBloc
    extends MockBloc<WaitingTransferEvent, WaitingTransferState>
    implements WaitingTransferBloc {}

const _uid = 'uid-1';
const _orderId = 'order-1';
const _colors = HikaColors.light;

const _title = 'بانتظار صورة الإيصال';
const _uploadingTitle = 'جار رفع صورة الإيصال';
const _readyTitle = 'الصورة جاهزة للإرسال';
const _order = 'طلب 1024';
const _upload = 'رفع الإيصال';
const _continue = 'متابعة الدفع';

/// When the hold ends: 10:05 م.
final _holdUntil = DateTime(2026, 12, 24, 22, 5);

/// 30 minutes left: blue.
final _early = DateTime(2026, 12, 24, 21, 35);

/// 04:12 left: amber.
final _soon = DateTime(2026, 12, 24, 22, 0, 48);

const _picture = ReceiptPicture(path: 'receipt.png', type: ReceiptType.png);

final _line = ItemLine(itemId: 'i1', name: 'صنف', qty: 1, unitPrice: 403);

Order _orderWith({
  OrderPayment? payment,
  OrderStatus status = OrderStatus.awaitingReceipt,
}) => Order(
  id: _orderId,
  number: 1024,
  status: status,
  createdAt: DateTime(2026, 12, 24, 21, 5),
  place: const PickedUp(),
  time: null,
  lines: [_line],
  promoCode: null,
  total: 403,
  deliveryFee: null,
  points: null,
  payment:
      payment ??
      TransferPayment(
        method: PaymentMethod.vodafoneCash,
        account: const VodafoneCashAccount(number: '01012345678', name: 'هيكا'),
        holdUntil: _holdUntil,
        reviewMinutes: 10,
        isHoldExtended: false,
        uploadFile: null,
        isReceiptSent: false,
      ),
  cancelledBy: null,
);

/// The order waits, with [receipt].
WaitingTransferState _waiting([ReceiptState receipt = const ReceiptEmpty()]) =>
    WaitingTransferState(
      uid: _uid,
      orderId: _orderId,
      order: _orderWith(),
      load: TransferLoad.ready,
      receipt: receipt,
    );

void main() {
  final heldUntil = 'الطلب محجوز حتى 10:05${String.fromCharCode(0xA0)}م';

  /// The time the card reads; tests move it with the fake time.
  late DateTime now;
  late List<String> opened;

  setUp(() {
    now = _early;
    opened = [];
  });

  /// Pumps the card at the top of a 360 wide screen. [onParentBuild] is
  /// called each time the widget over the card builds.
  Future<_MockWaitingTransferBloc> pump(
    WidgetTester tester, {
    required WaitingTransferState state,
    Stream<WaitingTransferState> changes = const Stream.empty(),
    double textScale = 1,
    VoidCallback? onParentBuild,
  }) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final bloc = _MockWaitingTransferBloc();
    whenListen(bloc, changes, initialState: state);
    await tester.pumpWidget(
      BlocProvider<WaitingTransferBloc>.value(
        value: bloc,
        child: MaterialApp(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) {
                onParentBuild?.call();
                return Column(
                  children: [
                    WaitingTransferCard(onOpen: opened.add, clock: () => now),
                    const Text('after'),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
    return bloc;
  }

  /// The colour of the card.
  Color? background(WidgetTester tester) {
    final box = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(WaitingTransferCard),
            matching: find.byType(Container),
          )
          .first,
    );
    return (box.decoration! as BoxDecoration).color;
  }

  HikaButton button(WidgetTester tester) =>
      tester.widget<HikaButton>(find.byType(HikaButton));

  HikaIcons icon(WidgetTester tester) => tester
      .widget<HikaIcon>(
        find
            .descendant(
              of: find.byType(WaitingTransferCard),
              matching: find.byType(HikaIcon),
            )
            .first,
      )
      .icon;

  group('WaitingTransferCard', () {
    group('more than 10 minutes left', () {
      testWidgets('should ask for the picture when there is none', (
        tester,
      ) async {
        // Act
        await pump(tester, state: _waiting());

        // Assert
        expect(find.text(_title), findsOneWidget);
        expect(find.text(heldUntil), findsOneWidget);
        expect(find.text(_order), findsOneWidget);
        expect(find.text(_upload), findsOneWidget);
        expect(button(tester).variant, HikaButtonVariant.primary);
        expect(icon(tester), HikaIcons.orders);
      });

      testWidgets('should be blue with no countdown when there is no picture', (
        tester,
      ) async {
        // Act
        await pump(tester, state: _waiting());

        // Assert
        expect(background(tester), _colors.infoBg);
        expect(find.byType(HoldCountdown), findsNothing);
      });

      testWidgets('should show the first card when the upload failed', (
        tester,
      ) async {
        // Act
        await pump(tester, state: _waiting(const ReceiptFailed(_picture)));

        // Assert
        expect(find.text(_title), findsOneWidget);
        expect(find.text(_upload), findsOneWidget);
        expect(button(tester).variant, HikaButtonVariant.primary);
      });

      testWidgets('should say the picture uploads with an outlined button '
          'when it uploads', (tester) async {
        // Act
        await pump(
          tester,
          state: _waiting(const ReceiptUploading(_picture, 0.4)),
        );

        // Assert
        expect(find.text(_uploadingTitle), findsOneWidget);
        expect(find.text(_continue), findsOneWidget);
        expect(button(tester).variant, HikaButtonVariant.secondary);
        expect(icon(tester), HikaIcons.orders);
        expect(background(tester), _colors.infoBg);
      });

      testWidgets('should say the picture is ready with a filled button '
          'when it was uploaded', (tester) async {
        // Act
        await pump(
          tester,
          state: _waiting(const ReceiptUploaded(_picture, 'receipt-1.png')),
        );

        // Assert
        expect(find.text(_readyTitle), findsOneWidget);
        expect(find.text(_continue), findsOneWidget);
        expect(button(tester).variant, HikaButtonVariant.primary);
        expect(icon(tester), HikaIcons.success);
        expect(background(tester), _colors.infoBg);
      });
    });

    group('last 10 minutes', () {
      setUp(() => now = _soon);

      for (final (name, receipt, title) in [
        ('there is no picture', const ReceiptEmpty(), _title),
        ('it uploads', const ReceiptUploading(_picture, 0.4), _uploadingTitle),
        (
          'it was uploaded',
          const ReceiptUploaded(_picture, 'receipt-1.png'),
          _readyTitle,
        ),
      ]) {
        testWidgets('should be amber with the countdown when $name', (
          tester,
        ) async {
          // Act
          await pump(tester, state: _waiting(receipt));

          // Assert
          expect(background(tester), _colors.warningBg);
          expect(find.text('04:12'), findsOneWidget);
          expect(find.text(title), findsOneWidget);
          expect(icon(tester), HikaIcons.clock);
        });
      }

      testWidgets('should count down every second', (tester) async {
        // Arrange
        await pump(tester, state: _waiting());

        // Act
        now = now.add(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));

        // Assert
        expect(find.text('04:11'), findsOneWidget);
      });

      testWidgets('should not build the widget over it when it counts down', (
        tester,
      ) async {
        // Arrange
        var builds = 0;
        await pump(tester, state: _waiting(), onParentBuild: () => builds++);

        // Act
        for (var i = 0; i < 3; i++) {
          now = now.add(const Duration(seconds: 1));
          await tester.pump(const Duration(seconds: 1));
        }

        // Assert
        expect(find.text('04:09'), findsOneWidget);
        expect(builds, 1);
      });
    });

    group('no card', () {
      for (final (name, state) in [
        ('no order is followed', const WaitingTransferState(uid: _uid)),
        (
          'the order is read',
          const WaitingTransferState(uid: _uid, orderId: _orderId),
        ),
        (
          'the order was settled',
          _waiting().copyWith(end: const TransferSettled(_orderId)),
        ),
        (
          'the order was dropped',
          _waiting().copyWith(end: const TransferDropped(_orderId)),
        ),
        (
          'the hold is over',
          _waiting().copyWith(
            end: TransferHoldOver(_orderWith(), HoldOverItems.pending),
          ),
        ),
        (
          'the order is paid in cash',
          _waiting().copyWith(order: _orderWith(payment: const CashPayment())),
        ),
      ]) {
        testWidgets('should show nothing with no gap when $name', (
          tester,
        ) async {
          // Act
          await pump(tester, state: state);

          // Assert
          expect(find.byType(HikaButton), findsNothing);
          expect(tester.getSize(find.byType(WaitingTransferCard)).height, 0);
        });
      }

      testWidgets('should go away when the order ends on the screen', (
        tester,
      ) async {
        // Arrange
        final changes = StreamController<WaitingTransferState>();
        addTearDown(changes.close);
        await pump(tester, state: _waiting(), changes: changes.stream);

        // Act
        changes.add(_waiting().copyWith(end: const TransferSettled(_orderId)));
        await tester.pump();

        // Assert
        expect(find.text(_title), findsNothing);
        expect(tester.getSize(find.byType(WaitingTransferCard)).height, 0);
      });
    });

    group('button', () {
      for (final (name, receipt, label) in [
        ('there is no picture', const ReceiptEmpty(), _upload),
        ('it uploads', const ReceiptUploading(_picture, 0.4), _continue),
        (
          'it was uploaded',
          const ReceiptUploaded(_picture, 'receipt-1.png'),
          _continue,
        ),
      ]) {
        testWidgets('should open the order once when tapped and $name', (
          tester,
        ) async {
          // Arrange
          await pump(tester, state: _waiting(receipt));

          // Act
          await tester.tap(find.text(label));
          await tester.pump();

          // Assert
          expect(opened, [_orderId]);
        });
      }
    });

    group('large text', () {
      setUp(() => now = _soon);

      for (final (name, receipt) in [
        ('there is no picture', const ReceiptEmpty()),
        ('it uploads', const ReceiptUploading(_picture, 0.4)),
        ('it was uploaded', const ReceiptUploaded(_picture, 'receipt-1.png')),
      ]) {
        testWidgets('should fit at 130 % on a 360 wide screen when $name', (
          tester,
        ) async {
          // Act
          await pump(tester, state: _waiting(receipt), textScale: 1.3);

          // Assert
          expect(tester.takeException(), isNull);
          expect(find.text('04:12'), findsOneWidget);
        });
      }
    });
  });
}
