import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/features/app_config/domain/entities/branch.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/orders/domain/entities/order.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:hika_app/features/orders/presentation/widgets/order_placed_card.dart';

const _branch = Branch(
  name: 'فرع هيكا',
  address: 'عنوان الفرع',
  mapsUrl: 'https://maps.app.goo.gl/x',
);
const _longBranch = Branch(
  name: 'فرع هيكا الرئيسي بجوار محطة القطار القديمة',
  address:
      'شارع المحطة أمام مسجد النور بجوار الصيدلية الكبيرة في آخر الشارع '
      'خلف الجمعية الزراعية',
  mapsUrl: 'https://maps.app.goo.gl/x',
);

/// Tuesday 22 December 2026, 9:00 م.
final _now = DateTime(2026, 12, 22, 21);
const _points = Points(points: 260, value: 13);

// Labels of the rows.
const _arrival = 'وقت الوصول المتوقع';
const _pickupTime = 'وقت الاستلام المتوقع';
const _arrivalSlot = 'موعد الوصول';
const _pickupSlot = 'موعد الاستلام';
const _address = 'العنوان';
const _branchLabel = 'الفرع';
const _items = 'الأصناف';
const _fee = 'رسوم التوصيل';
const _total = 'الإجمالي';
const _payment = 'طريقة الدفع';
const _allLabels = [
  _arrival,
  _pickupTime,
  _arrivalSlot,
  _pickupSlot,
  _address,
  _branchLabel,
  _items,
  _fee,
  _total,
  _payment,
];
const _map = 'فتح في الخرائط';

Order _order({
  required OrderPlace place,
  required OrderTime? time,
  int total = 403,
  int lineCount = 3,
  Points? points = _points,
  OrderPayment payment = const CashPayment(),
}) => Order(
  id: 'o1',
  number: 1024,
  status: OrderStatus.received,
  createdAt: DateTime(2026, 12, 22, 21),
  place: place,
  time: time,
  lines: [
    for (var i = 0; i < lineCount; i++)
      ItemLine(itemId: 'i$i', name: 'صنف $i', qty: 1, unitPrice: 100),
  ],
  promoCode: null,
  total: total,
  deliveryFee: time == null || place is PickedUp ? null : 20,
  points: points,
  payment: payment,
  cancelledBy: null,
);

/// Design `cash`.
final _cash = _order(
  place: const DeliveredTo(
    areaName: 'منطقة ج',
    description: 'بجوار مسجد النور',
  ),
  time: ExpectedAt(at: DateTime(2026, 12, 22, 21, 40)),
);

/// Design `scheduled`.
final _scheduled = _order(
  place: const DeliveredTo(
    areaName: 'منطقة ج',
    description: 'بجوار مسجد النور',
  ),
  time: BookedFor(
    from: DateTime(2026, 12, 23, 22),
    to: DateTime(2026, 12, 23, 22, 30),
  ),
);

/// Design `outrange`.
final _outRange = _order(
  place: const DeliveredTo(
    areaName: 'قرية د',
    description: 'خلف الجمعية الزراعية',
  ),
  time: null,
  total: 378,
);

/// Design `pickup`.
final _pickup = _order(
  place: const PickedUp(),
  time: ExpectedAt(at: DateTime(2026, 12, 22, 21, 20)),
  total: 378,
);

final _vodafone = TransferPayment(
  method: PaymentMethod.vodafoneCash,
  account: const VodafoneCashAccount(number: '01012345678', name: 'هيكا'),
  holdUntil: DateTime(2026, 12, 22, 21, 30),
  reviewMinutes: 10,
  isHoldExtended: false,
  uploadFile: 'r1.jpg',
  isReceiptSent: true,
);

const _afterPayment = 'بعد تأكيد الدفع';
const _underReview = 'قيد المراجعة';

/// Design `transfer`.
final _transfer = _order(
  place: const DeliveredTo(
    areaName: 'منطقة ج',
    description: 'بجوار مسجد النور',
  ),
  time: ExpectedAt(at: DateTime(2026, 12, 22, 21, 40)),
  payment: _vodafone,
);

/// A transfer for pickup, as soon as possible.
final _transferPickup = _order(
  place: const PickedUp(),
  time: ExpectedAt(at: DateTime(2026, 12, 22, 21, 20)),
  total: 378,
  payment: _vodafone,
);

void main() {
  final nbsp = String.fromCharCode(0xA0);

  /// Pumps the card on a 360 wide screen, in a scroll as in the page, and
  /// returns how many times the map was asked for.
  Future<List<int>> pump(
    WidgetTester tester,
    Order order, {
    Branch? branch = _branch,
    double textScale = 1,
  }) async {
    final opened = <int>[];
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
                  width: 360,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: OrderPlacedCard(
                      order: order,
                      branch: branch,
                      now: _now,
                      onOpenMap: () => opened.add(1),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return opened;
  }

  /// Every label of [labels] once, from top to bottom; no other row.
  void expectRows(WidgetTester tester, List<String> labels) {
    for (final label in _allLabels) {
      expect(
        find.text(label),
        labels.contains(label) ? findsOneWidget : findsNothing,
        reason: label,
      );
    }
    final tops = [
      for (final label in labels) tester.getTopLeft(find.text(label)).dy,
    ];
    expect(tops, [...tops]..sort());
  }

  /// The label of the screen reader node that holds [text].
  String nodeOf(WidgetTester tester, String text) =>
      tester.getSemantics(find.text(text)).label;

  group('OrderPlacedCard', () {
    testWidgets('should show the rows of the design when cash is asap', (
      tester,
    ) async {
      await pump(tester, _cash);

      expectRows(tester, [_arrival, _address, _items, _total, _payment]);
      expect(find.text('9:40$nbspم'), findsOneWidget);
      expect(find.text('منطقة ج'), findsOneWidget);
      expect(find.text('بجوار مسجد النور'), findsOneWidget);
      expect(find.text('3 أصناف'), findsOneWidget);
      expect(find.text('403$nbspج.م'), findsOneWidget);
      expect(find.text('الدفع نقدا'), findsOneWidget);
    });

    testWidgets('should show the day and the slot when the order is booked', (
      tester,
    ) async {
      await pump(tester, _scheduled);

      expectRows(tester, [_arrivalSlot, _address, _items, _total, _payment]);
      expect(find.text('غدا'), findsOneWidget);
      expect(find.text('10:00 \u2013 10:30$nbspم'), findsOneWidget);
    });

    testWidgets('should show the fee row and no time row when by phone', (
      tester,
    ) async {
      await pump(tester, _outRange);

      expectRows(tester, [_address, _items, _fee, _total, _payment]);
      expect(find.text('قرية د'), findsOneWidget);
      expect(find.text('خلف الجمعية الزراعية'), findsOneWidget);
      expect(find.text('يحددها المطعم عند التواصل'), findsOneWidget);
      expect(find.text('378$nbspج.م'), findsOneWidget);
    });

    testWidgets('should show the branch rows of the design when pickup', (
      tester,
    ) async {
      await pump(tester, _pickup);

      expectRows(tester, [_pickupTime, _branchLabel, _items, _total, _payment]);
      expect(find.text('9:20$nbspم'), findsOneWidget);
      expect(find.text('فرع هيكا'), findsOneWidget);
      expect(find.text('عنوان الفرع'), findsOneWidget);
      expect(find.text(_map), findsOneWidget);
      expect(find.text('نقدا في الفرع'), findsOneWidget);
    });

    testWidgets('should show the pickup slot when the pickup is booked', (
      tester,
    ) async {
      final order = _order(
        place: const PickedUp(),
        time: BookedFor(
          from: DateTime(2026, 12, 23, 22),
          to: DateTime(2026, 12, 23, 22, 30),
        ),
      );

      await pump(tester, order);

      expectRows(tester, [_pickupSlot, _branchLabel, _items, _total, _payment]);
      expect(find.text('غدا'), findsOneWidget);
      expect(find.text('10:00 \u2013 10:30$nbspم'), findsOneWidget);
    });

    testWidgets('should ask for the map once when the map link is tapped', (
      tester,
    ) async {
      final opened = await pump(tester, _pickup);

      await tester.tap(find.text(_map));

      expect(opened, [1]);
    });

    testWidgets('should show the default name and no map when no branch', (
      tester,
    ) async {
      await pump(tester, _pickup, branch: null);

      expect(find.text('فرع هيكا'), findsOneWidget);
      expect(find.text('عنوان الفرع'), findsNothing);
      expect(find.text(_map), findsNothing);
    });

    for (final (count, text) in [
      (1, 'صنف واحد'),
      (2, 'صنفان'),
      (3, '3 أصناف'),
      (11, '11 صنفا'),
    ]) {
      testWidgets('should say $text when the order has $count lines', (
        tester,
      ) async {
        final order = _order(
          place: const PickedUp(),
          time: ExpectedAt(at: DateTime(2026, 12, 22, 21, 20)),
          lineCount: count,
        );

        await pump(tester, order);

        expect(find.text(text), findsOneWidget);
      });
    }

    testWidgets('should say after the delivery when a delivery earns points', (
      tester,
    ) async {
      await pump(tester, _cash);

      expect(
        find.text('ستكسب 260 نقطة بقيمة 13$nbspج.م بعد التوصيل'),
        findsOneWidget,
      );
    });

    testWidgets('should say after the pickup when a pickup earns points', (
      tester,
    ) async {
      await pump(tester, _pickup);

      expect(
        find.text('ستكسب 260 نقطة بقيمة 13$nbspج.م بعد الاستلام'),
        findsOneWidget,
      );
    });

    testWidgets('should show no points line when the order earns none', (
      tester,
    ) async {
      final order = _order(
        place: const PickedUp(),
        time: ExpectedAt(at: DateTime(2026, 12, 22, 21, 20)),
        points: null,
      );

      await pump(tester, order);

      expect(find.textContaining('ستكسب'), findsNothing);
    });

    testWidgets('should read each row as one node when a reader is on', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester, _scheduled);

      expect(nodeOf(tester, _arrivalSlot), contains('غدا'));
      expect(nodeOf(tester, 'غدا'), contains(_arrivalSlot));
      expect(nodeOf(tester, _address), contains('بجوار مسجد النور'));
      expect(nodeOf(tester, _items), contains('3 أصناف'));
      expect(nodeOf(tester, _total), contains('403$nbspج.م'));
      expect(nodeOf(tester, _payment), contains('الدفع نقدا'));
      handle.dispose();
    });

    testWidgets('should read the map link apart when the branch is read', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester, _pickup);

      expect(nodeOf(tester, _branchLabel), contains('عنوان الفرع'));
      expect(nodeOf(tester, _branchLabel), isNot(contains(_map)));
      expect(
        tester.getSemantics(find.text(_map)),
        matchesSemantics(
          label: _map,
          isButton: true,
          hasTapAction: true,
          hasEnabledState: true,
          isEnabled: true,
        ),
      );
      handle.dispose();
    });

    for (final (name, order) in [
      ('cash', _cash),
      ('scheduled', _scheduled),
      ('outrange', _outRange),
      ('pickup', _pickup),
      ('transfer', _transfer),
    ]) {
      testWidgets('should not overflow when $name is at 130 % on 360 wide', (
        tester,
      ) async {
        await pump(tester, order, branch: _longBranch, textScale: 1.3);

        expect(tester.takeException(), isNull);
      });
    }

    group('transfer', () {
      testWidgets(
        'should show the rows of the design when a delivery is asap',
        (tester) async {
          await pump(tester, _transfer);

          expectRows(tester, [_arrival, _address, _items, _total, _payment]);
          expect(find.text(_afterPayment), findsOneWidget);
          expect(find.text('9:40$nbspم'), findsNothing);
          expect(find.text('منطقة ج'), findsOneWidget);
          expect(find.text('3 أصناف'), findsOneWidget);
          expect(find.text('403$nbspج.م'), findsOneWidget);
          expect(find.text('Vodafone Cash'), findsOneWidget);
        },
      );

      testWidgets('should show after the payment when a pickup is asap', (
        tester,
      ) async {
        await pump(tester, _transferPickup);

        expectRows(tester, [
          _pickupTime,
          _branchLabel,
          _items,
          _total,
          _payment,
        ]);
        expect(find.text(_afterPayment), findsOneWidget);
        expect(find.text('9:20$nbspم'), findsNothing);
      });

      testWidgets(
        'should show the day and the slot when a delivery is booked',
        (tester) async {
          final order = _order(
            place: const DeliveredTo(
              areaName: 'منطقة ج',
              description: 'بجوار مسجد النور',
            ),
            time: BookedFor(
              from: DateTime(2026, 12, 23, 22),
              to: DateTime(2026, 12, 23, 22, 30),
            ),
            payment: _vodafone,
          );

          await pump(tester, order);

          expectRows(tester, [
            _arrivalSlot,
            _address,
            _items,
            _total,
            _payment,
          ]);
          expect(find.text('غدا'), findsOneWidget);
          expect(find.text('10:00 \u2013 10:30$nbspم'), findsOneWidget);
          expect(find.text(_afterPayment), findsNothing);
        },
      );

      testWidgets('should show the pickup slot when a pickup is booked', (
        tester,
      ) async {
        final order = _order(
          place: const PickedUp(),
          time: BookedFor(
            from: DateTime(2026, 12, 23, 22),
            to: DateTime(2026, 12, 23, 22, 30),
          ),
          payment: _vodafone,
        );

        await pump(tester, order);

        expectRows(tester, [
          _pickupSlot,
          _branchLabel,
          _items,
          _total,
          _payment,
        ]);
        expect(find.text('غدا'), findsOneWidget);
        expect(find.text('10:00 \u2013 10:30$nbspم'), findsOneWidget);
      });

      testWidgets('should show under review in blue as its own text', (
        tester,
      ) async {
        await pump(tester, _transfer);

        final review = tester.widget<Text>(find.text(_underReview));
        expect(review.style?.color, HikaColors.light.infoFg);
        final method = tester.widget<Text>(find.text('Vodafone Cash'));
        expect(method.style?.color, HikaColors.light.textPrimary);
      });

      testWidgets('should read the method and under review in the payment '
          'node', (tester) async {
        final handle = tester.ensureSemantics();
        await pump(tester, _transfer);

        expect(nodeOf(tester, _payment), contains('Vodafone Cash'));
        expect(nodeOf(tester, _payment), contains(_underReview));
        handle.dispose();
      });

      testWidgets(
        'should show no under review when the order is paid in cash',
        (tester) async {
          await pump(tester, _cash);

          expect(find.text(_underReview), findsNothing);
        },
      );
    });
  });
}
