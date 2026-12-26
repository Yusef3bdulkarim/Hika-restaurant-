import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_options.dart';
import 'package:hika_app/features/checkout/domain/utils/draft_rules.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';

const _open = AsapOk(minutes: 45, transfer: true);
const _openNoTransfer = AsapOk(minutes: 45, transfer: false);
const _ended = AsapEnded();
const _closed = AsapClosed(opensAt: 12 * 60);
const _closedByHand = AsapClosed(opensAt: null);
const _bothTransfers = [PaymentMethod.vodafoneCash, PaymentMethod.instapay];
const _address = AddressPlace(addressId: 'home', areaId: 'city-a');

/// A Cairo slot at [hour] o'clock on 22 Dec 2026 (UTC+2).
TimeSlot _slot(int hour, {bool transfer = true}) => TimeSlot(
  start: DateTime.utc(2026, 12, 22, hour - 2),
  from: hour * 60,
  to: hour * 60 + 60,
  transfer: transfer,
);

/// The slot of [hour] on the next day.
TimeSlot _tomorrowSlot(int hour) => TimeSlot(
  start: DateTime.utc(2026, 12, 23, hour - 2),
  from: hour * 60,
  to: hour * 60 + 60,
  transfer: true,
);

List<SlotDay> _days({
  List<TimeSlot> today = const [],
  List<TimeSlot> tomorrow = const [],
}) => [
  SlotDay(day: SlotDayKind.today, date: DateTime(2026, 12, 22), slots: today),
  SlotDay(
    day: SlotDayKind.tomorrow,
    date: DateTime(2026, 12, 23),
    slots: tomorrow,
  ),
];

/// A good open area with two slots, unless a test changes it.
CheckoutOptions _options({
  PlaceState place = PlaceState.ok,
  AsapState asap = _open,
  List<SlotDay>? days,
  List<PaymentMethod> transfers = _bothTransfers,
}) => CheckoutOptions(
  place: place,
  asap: asap,
  days: days ?? _days(today: [_slot(10), _slot(11)]),
  transfers: transfers,
);

/// Options of an area that gives no slots: by phone, none, closed, missing.
CheckoutOptions _slotless(PlaceState place, {AsapState asap = _open}) =>
    _options(place: place, asap: asap, days: _days());

/// A confirmable delivery draft, unless a test changes it.
CheckoutDraft _draft({
  CheckoutMethod method = CheckoutMethod.delivery,
  DeliveryPlace place = _address,
  TimeChoice time = const AsapChoice(),
  String? phone = '01012345678',
  PaymentMethod payment = PaymentMethod.cash,
}) => CheckoutDraft(
  method: method,
  place: place,
  time: time,
  phone: phone,
  payment: payment,
);

const _fresh = NoTime(lost: null);

CartPreview _preview(Map<String, LineStatus> lines) => CartPreview(
  lines: lines,
  subtotal: 0,
  code: null,
  freeDelivery: null,
  balance: null,
  points: null,
  deliveryFee: null,
  delivery: null,
  savings: 0,
  total: 0,
);

const _okLine = LineOk(unitPrice: 100);
const _outLine = LineSoldOut(unitPrice: 100);

void main() {
  group('settleDraft', () {
    group('first opening', () {
      test('should choose as soon as possible when it is open', () {
        final settled = settleDraft(_draft(time: _fresh), _options());

        expect(settled.time, const AsapChoice());
      });

      test('should choose the first slot when it is closed', () {
        final settled = settleDraft(
          _draft(time: _fresh),
          _options(asap: _closed),
        );

        expect(settled.time, SlotChoice(_slot(10)));
      });

      test(
        'should choose the first slot the server sends when closed by hand',
        () {
          final options = _options(
            asap: _closedByHand,
            days: _days(tomorrow: [_tomorrowSlot(12), _tomorrowSlot(13)]),
          );

          final settled = settleDraft(_draft(time: _fresh), options);

          expect(settled.time, SlotChoice(_tomorrowSlot(12)));
        },
      );

      test('should choose nothing when as soon as possible has ended', () {
        final settled = settleDraft(
          _draft(time: _fresh),
          _options(asap: _ended),
        );

        expect(settled.time, const NoTime(lost: TimeLostReason.asapEnded));
      });

      test(
        'should choose nothing when there is no address and it is closed',
        () {
          final draft = _draft(place: const NoPlace(), time: _fresh);

          final settled = settleDraft(
            draft,
            _slotless(PlaceState.none, asap: _closed),
          );

          expect(settled.time, _fresh);
        },
      );

      test(
        'should choose the first slot when an address comes while closed',
        () {
          final draft = _draft(place: const NoPlace(), time: _fresh);
          final noAddress = settleDraft(
            draft,
            _slotless(PlaceState.none, asap: _closed),
          );

          final settled = settleDraft(
            noAddress.copyWith(place: _address),
            _options(asap: _closed),
          );

          expect(settled.time, SlotChoice(_slot(10)));
        },
      );

      test('should choose nothing when a by phone area is closed', () {
        final settled = settleDraft(
          _draft(time: _fresh),
          _slotless(PlaceState.byPhone, asap: _closed),
        );

        expect(settled.time, _fresh);
      });
    });

    group('as soon as possible chosen', () {
      test('should keep it when it is still open', () {
        final settled = settleDraft(_draft(), _options());

        expect(settled.time, const AsapChoice());
      });

      test('should lose it with its reason when it has ended', () {
        final settled = settleDraft(_draft(), _options(asap: _ended));

        expect(settled.time, const NoTime(lost: TimeLostReason.asapEnded));
      });

      test('should lose it with its reason when it is closed', () {
        final settled = settleDraft(_draft(), _options(asap: _closed));

        expect(settled.time, const NoTime(lost: TimeLostReason.closed));
      });
    });

    group('slot chosen', () {
      test(
        'should keep the slot with its new transfer when it is still there',
        () {
          final draft = _draft(time: SlotChoice(_slot(10)));
          final options = _options(
            days: _days(today: [_slot(10, transfer: false), _slot(11)]),
          );

          final settled = settleDraft(draft, options);

          expect(settled.time, SlotChoice(_slot(10, transfer: false)));
        },
      );

      test('should lose the slot with its reason when it is gone', () {
        final draft = _draft(time: SlotChoice(_slot(10)));

        final settled = settleDraft(
          draft,
          _options(days: _days(today: [_slot(11)])),
        );

        expect(settled.time, const NoTime(lost: TimeLostReason.slotGone));
      });

      test('should keep the slot when the area is closed', () {
        final draft = _draft(time: SlotChoice(_slot(10)));

        final settled = settleDraft(
          draft,
          _slotless(PlaceState.closed, asap: _closed),
        );

        expect(settled.time, SlotChoice(_slot(10)));
      });

      test('should keep the slot when the area is by phone', () {
        final draft = _draft(time: SlotChoice(_slot(10)));

        final settled = settleDraft(draft, _slotless(PlaceState.byPhone));

        expect(settled.time, SlotChoice(_slot(10)));
      });

      test(
        'should keep the slot when a good area after a closed one has it',
        () {
          final draft = _draft(time: SlotChoice(_slot(10)));
          final throughClosed = settleDraft(
            draft,
            _slotless(PlaceState.closed, asap: _closed),
          );

          final settled = settleDraft(throughClosed, _options());

          expect(settled.time, SlotChoice(_slot(10)));
        },
      );

      test(
        'should lose the slot when a good area after a by phone one lacks it',
        () {
          final draft = _draft(time: SlotChoice(_slot(10)));
          final throughByPhone = settleDraft(
            draft,
            _slotless(PlaceState.byPhone),
          );

          final settled = settleDraft(
            throughByPhone,
            _options(days: _days(today: [_slot(11)])),
          );

          expect(settled.time, const NoTime(lost: TimeLostReason.slotGone));
        },
      );
    });

    group('after a loss', () {
      test('should choose nothing when as soon as possible opens again', () {
        final draft = _draft(time: const NoTime(lost: TimeLostReason.slotGone));

        final settled = settleDraft(draft, _options());

        expect(settled.time, const NoTime(lost: TimeLostReason.slotGone));
      });

      test('should choose nothing when slots arrive while closed', () {
        final draft = _draft(
          time: const NoTime(lost: TimeLostReason.asapEnded),
        );

        final settled = settleDraft(draft, _options(asap: _closed));

        expect(settled.time, const NoTime(lost: TimeLostReason.asapEnded));
      });

      test('should keep what the customer chose after a loss', () {
        final lost = _draft(time: const NoTime(lost: TimeLostReason.slotGone));
        final chosen = lost.copyWith(time: SlotChoice(_slot(11)));

        final settled = settleDraft(chosen, _options());

        expect(settled.time, SlotChoice(_slot(11)));
      });
    });

    group('payment', () {
      test('should choose cash when the chosen slot lost its transfer', () {
        final draft = _draft(
          time: SlotChoice(_slot(10)),
          payment: PaymentMethod.vodafoneCash,
        );
        final options = _options(
          days: _days(today: [_slot(10, transfer: false), _slot(11)]),
        );

        final settled = settleDraft(draft, options);

        expect(settled.payment, PaymentMethod.cash);
      });

      test('should choose cash when as soon as possible lost its transfer', () {
        final draft = _draft(payment: PaymentMethod.instapay);

        final settled = settleDraft(draft, _options(asap: _openNoTransfer));

        expect(settled.payment, PaymentMethod.cash);
      });

      test('should choose cash when the area is by phone', () {
        final draft = _draft(payment: PaymentMethod.instapay);

        final settled = settleDraft(draft, _slotless(PlaceState.byPhone));

        expect(settled.payment, PaymentMethod.cash);
      });

      test('should choose cash when the method is switched off', () {
        final draft = _draft(payment: PaymentMethod.vodafoneCash);

        final settled = settleDraft(
          draft,
          _options(transfers: const [PaymentMethod.instapay]),
        );

        expect(settled.payment, PaymentMethod.cash);
      });

      test(
        'should choose cash when the time was lost and the method is off',
        () {
          final draft = _draft(
            time: const NoTime(lost: TimeLostReason.closed),
            payment: PaymentMethod.vodafoneCash,
          );

          final settled = settleDraft(
            draft,
            _options(transfers: const [PaymentMethod.instapay]),
          );

          expect(settled.payment, PaymentMethod.cash);
        },
      );

      test('should keep cash when the transfer comes back', () {
        final draft = _draft(payment: PaymentMethod.vodafoneCash);
        final lost = settleDraft(draft, _options(asap: _openNoTransfer));

        final settled = settleDraft(lost, _options());

        expect(settled.payment, PaymentMethod.cash);
      });

      test('should keep the transfer when it can still be paid', () {
        final draft = _draft(
          time: SlotChoice(_slot(10)),
          payment: PaymentMethod.vodafoneCash,
        );

        final settled = settleDraft(draft, _options());

        expect(settled.payment, PaymentMethod.vodafoneCash);
      });

      test(
        'should keep the transfer when nothing is chosen in a good area',
        () {
          final draft = _draft(
            time: const NoTime(lost: TimeLostReason.slotGone),
            payment: PaymentMethod.instapay,
          );

          final settled = settleDraft(draft, _options());

          expect(settled.payment, PaymentMethod.instapay);
        },
      );
    });

    test('should leave place, method and phone untouched', () {
      final draft = _draft(
        method: CheckoutMethod.pickup,
        place: const AreaPlace('city-b'),
        phone: '01098765432',
      );

      final settled = settleDraft(draft, _options(asap: _closed));

      expect(settled.method, CheckoutMethod.pickup);
      expect(settled.place, const AreaPlace('city-b'));
      expect(settled.phone, '01098765432');
    });
  });

  group('transferBlockOf', () {
    test('should return byPhone when the area is by phone', () {
      final block = transferBlockOf(
        _slotless(PlaceState.byPhone),
        const AsapChoice(),
      );

      expect(block, TransferLostReason.byPhone);
    });

    test('should return byPhone before time when both apply', () {
      final block = transferBlockOf(
        _slotless(PlaceState.byPhone, asap: _openNoTransfer),
        const AsapChoice(),
      );

      expect(block, TransferLostReason.byPhone);
    });

    test('should return time when as soon as possible has no transfer', () {
      final block = transferBlockOf(
        _options(asap: _openNoTransfer),
        const AsapChoice(),
      );

      expect(block, TransferLostReason.time);
    });

    test('should return time when the chosen slot has no transfer', () {
      final block = transferBlockOf(
        _options(),
        SlotChoice(_slot(10, transfer: false)),
      );

      expect(block, TransferLostReason.time);
    });

    test('should return null when as soon as possible has a transfer', () {
      expect(transferBlockOf(_options(), const AsapChoice()), isNull);
    });

    test('should return null when the chosen slot has a transfer', () {
      expect(transferBlockOf(_options(), SlotChoice(_slot(10))), isNull);
    });

    test('should return null when no time is chosen', () {
      expect(transferBlockOf(_options(), _fresh), isNull);
    });

    test('should return null when only the method is switched off', () {
      final block = transferBlockOf(
        _options(transfers: const []),
        const AsapChoice(),
      );

      expect(block, isNull);
    });
  });

  group('confirmBlockOf', () {
    ConfirmBlock? blockOf({
      CheckoutDraft? draft,
      CheckoutOptions? options,
      CartPreview? preview,
    }) => confirmBlockOf(
      draft: draft ?? _draft(),
      options: options ?? _options(),
      preview: preview,
    );

    test('should return null when everything is good', () {
      final block = blockOf(preview: _preview({'a': _okLine}));

      expect(block, isNull);
    });

    test('should return null when there is no bill yet', () {
      expect(blockOf(), isNull);
    });

    test('should return allOut when every line is out', () {
      final preview = _preview({
        'a': _outLine,
        'b': const LineMealPartOut(unitPrice: 100, outItemId: 'item'),
        'c': const LineRemoved(),
      });

      expect(blockOf(preview: preview), ConfirmBlock.allOut);
    });

    test('should return allOut when the bill has no line', () {
      expect(blockOf(preview: _preview({})), ConfirmBlock.allOut);
    });

    test('should not return allOut when one line can be ordered', () {
      final preview = _preview({
        'a': _outLine,
        'b': const LinePriceChanged(unitPrice: 110, oldUnitPrice: 100),
      });

      expect(blockOf(preview: preview), isNull);
    });

    test('should return noAddress when a delivery has no place', () {
      final block = blockOf(
        draft: _draft(place: const NoPlace()),
        options: _slotless(PlaceState.none),
      );

      expect(block, ConfirmBlock.noAddress);
    });

    test('should return noAddress when a delivery has an area alone', () {
      final block = blockOf(
        draft: _draft(place: const AreaPlace('city-a')),
        options: _slotless(PlaceState.ok),
      );

      expect(block, ConfirmBlock.noAddress);
    });

    for (final place in [
      PlaceState.closed,
      PlaceState.none,
      PlaceState.missing,
    ]) {
      test('should return areaClosedOrGone when the area is ${place.name}', () {
        final block = blockOf(options: _slotless(place));

        expect(block, ConfirmBlock.areaClosedOrGone);
      });
    }

    test('should return null when a by phone area is open', () {
      expect(blockOf(options: _slotless(PlaceState.byPhone)), isNull);
    });

    for (final (state, asap) in [
      ('open', _open),
      ('after its last order', _ended),
      ('closed by its hours', _closed),
      ('closed by hand', _closedByHand),
    ]) {
      test(
        'should return null when a by phone area is $state with nothing chosen',
        () {
          final block = blockOf(
            draft: _draft(time: _fresh),
            options: _slotless(PlaceState.byPhone, asap: asap),
          );

          expect(block, isNull);
        },
      );

      test('should return null when a by phone area is $state with a lost '
          'time', () {
        final block = blockOf(
          draft: _draft(time: const NoTime(lost: TimeLostReason.closed)),
          options: _slotless(PlaceState.byPhone, asap: asap),
        );

        expect(block, isNull);
      });
    }

    test('should return noAddress when a closed by phone area has no saved '
        'address', () {
      final block = blockOf(
        draft: _draft(place: const AreaPlace('city-a'), time: _fresh),
        options: _slotless(PlaceState.byPhone, asap: _closed),
      );

      expect(block, ConfirmBlock.noAddress);
    });

    test('should return noPhone when a closed by phone area has no time and '
        'no phone', () {
      final block = blockOf(
        draft: _draft(time: _fresh, phone: null),
        options: _slotless(PlaceState.byPhone, asap: _closed),
      );

      expect(block, ConfirmBlock.noPhone);
    });

    test('should return noTime when a time lost on a closed by phone area '
        'comes back to a fixed fee area', () {
      final onByPhone = settleDraft(
        _draft(),
        _slotless(PlaceState.byPhone, asap: _closed),
      );
      final fixedFee = _options(asap: _closed);

      final block = blockOf(
        draft: settleDraft(onByPhone, fixedFee),
        options: fixedFee,
      );

      expect(block, ConfirmBlock.noTime);
    });

    test('should return noTime when no time is chosen', () {
      final block = blockOf(
        draft: _draft(time: const NoTime(lost: TimeLostReason.asapEnded)),
      );

      expect(block, ConfirmBlock.noTime);
    });

    test('should return noPhone when there is no phone', () {
      expect(blockOf(draft: _draft(phone: null)), ConfirmBlock.noPhone);
    });

    test('should return noPhone when the phone is empty', () {
      expect(blockOf(draft: _draft(phone: '')), ConfirmBlock.noPhone);
    });

    test('should return noPhone when the phone has letters', () {
      expect(
        blockOf(draft: _draft(phone: '0101234abcd')),
        ConfirmBlock.noPhone,
      );
    });

    test('should return null when the phone is valid after cleaning', () {
      expect(blockOf(draft: _draft(phone: '٠١٠ ١٢٣٤ ٥٦٧٨')), isNull);
    });

    test('should return allOut before noAddress when both apply', () {
      final block = blockOf(
        draft: _draft(place: const NoPlace()),
        options: _slotless(PlaceState.none),
        preview: _preview({'a': _outLine}),
      );

      expect(block, ConfirmBlock.allOut);
    });

    test('should return areaClosedOrGone before noTime when both apply', () {
      final block = blockOf(
        draft: _draft(time: const NoTime(lost: TimeLostReason.closed)),
        options: _slotless(PlaceState.closed, asap: _closed),
      );

      expect(block, ConfirmBlock.areaClosedOrGone);
    });

    test('should return noTime before noPhone when both apply', () {
      final block = blockOf(draft: _draft(time: _fresh, phone: null));

      expect(block, ConfirmBlock.noTime);
    });

    test('should return null when a pickup has no place', () {
      final block = blockOf(
        draft: _draft(method: CheckoutMethod.pickup, place: const NoPlace()),
      );

      expect(block, isNull);
    });

    test('should return noTime when a pickup has no time', () {
      final block = blockOf(
        draft: _draft(
          method: CheckoutMethod.pickup,
          place: const NoPlace(),
          time: _fresh,
        ),
      );

      expect(block, ConfirmBlock.noTime);
    });
  });
}
