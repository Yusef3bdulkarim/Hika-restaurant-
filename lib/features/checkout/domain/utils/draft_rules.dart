import 'package:hika_app/core/utils/phone_rules.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_options.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';

/// What stops the confirm button, in the order of U13.
enum ConfirmBlock { allOut, noAddress, areaClosedOrGone, noTime, noPhone }

/// [draft] after [options] arrived: what stays chosen, what is lost and what
/// is chosen by itself (U9-U12, P1). Place, method and phone are untouched.
///
/// A time is chosen by itself only while the draft holds `NoTime(lost: null)`,
/// that is before anything was ever chosen: as soon as possible when it can
/// be had, else the first slot the server sends. After a loss the draft holds
/// `NoTime(lost: reason)` and nothing is chosen by itself again (U10, A3), so
/// the reason doubles as the «something was chosen once» mark.
CheckoutDraft settleDraft(CheckoutDraft draft, CheckoutOptions options) {
  final time = _settleTime(draft.time, options);
  return draft.copyWith(
    time: time,
    payment: _settlePayment(draft.payment, time, options),
  );
}

/// Why the transfer cards are disabled for this [time]: the by phone area
/// comes first, then a time that has no transfer. A method that is switched
/// off is not looked at here.
TransferLostReason? transferBlockOf(CheckoutOptions options, TimeChoice time) {
  if (options.place == PlaceState.byPhone) return TransferLostReason.byPhone;
  final hasTransfer = switch (time) {
    NoTime() => true,
    AsapChoice() => switch (options.asap) {
      AsapOk(:final transfer) => transfer,
      AsapEnded() || AsapClosed() => true,
    },
    SlotChoice(:final slot) => slot.transfer,
  };
  return hasTransfer ? null : TransferLostReason.time;
}

/// The first thing that stops the confirm button (U13), null when nothing
/// does. A null [preview] blocks nothing by itself. A delivery to a by phone
/// area needs no time, open or closed: the restaurant tells it on the call.
ConfirmBlock? confirmBlockOf({
  required CheckoutDraft draft,
  required CheckoutOptions options,
  required CartPreview? preview,
}) {
  if (preview != null && _isAllOut(preview)) return ConfirmBlock.allOut;
  if (draft.method == CheckoutMethod.delivery) {
    final placeBlock = _placeBlock(draft.place, options);
    if (placeBlock != null) return placeBlock;
  }
  final isTimeByPhone =
      draft.method == CheckoutMethod.delivery &&
      options.place == PlaceState.byPhone;
  if (draft.time is NoTime && !isTimeByPhone) return ConfirmBlock.noTime;
  return switch (draft.phone) {
    null || '' => ConfirmBlock.noPhone,
    final phone when !isValidPhone(phone) => ConfirmBlock.noPhone,
    _ => null,
  };
}

TimeChoice _settleTime(TimeChoice time, CheckoutOptions options) =>
    switch (time) {
      NoTime(lost: null) => _firstChoice(options),
      NoTime() => time,
      AsapChoice() => switch (options.asap) {
        AsapOk() => time,
        AsapEnded() => const NoTime(lost: TimeLostReason.asapEnded),
        AsapClosed() => const NoTime(lost: TimeLostReason.closed),
      },
      // Checked only where the area gives slots (U11).
      SlotChoice(:final slot) when options.place == PlaceState.ok =>
        switch (_slotStartingAt(slot.start, options)) {
          final found? => SlotChoice(found),
          null => const NoTime(lost: TimeLostReason.slotGone),
        },
      SlotChoice() => time,
    };

/// U9: as soon as possible when open, the first slot when closed, nothing
/// when as soon as possible ended (P1) or the server sends no slot.
TimeChoice _firstChoice(CheckoutOptions options) => switch (options.asap) {
  AsapOk() => const AsapChoice(),
  AsapEnded() => const NoTime(lost: TimeLostReason.asapEnded),
  AsapClosed() => switch (_firstSlot(options)) {
    final slot? => SlotChoice(slot),
    null => const NoTime(lost: null),
  },
};

TimeSlot? _firstSlot(CheckoutOptions options) =>
    options.days.expand((day) => day.slots).firstOrNull;

/// The slot of [options] with the same start, with its own `transfer`.
TimeSlot? _slotStartingAt(DateTime start, CheckoutOptions options) => options
    .days
    .expand((day) => day.slots)
    .where((slot) => slot.start == start)
    .firstOrNull;

/// U12: a transfer that cannot be paid any more becomes cash. Cash is never
/// turned back into a transfer.
PaymentMethod _settlePayment(
  PaymentMethod payment,
  TimeChoice time,
  CheckoutOptions options,
) {
  if (payment == PaymentMethod.cash) return payment;
  final isOff = !options.transfers.contains(payment);
  return isOff || transferBlockOf(options, time) != null
      ? PaymentMethod.cash
      : payment;
}

/// Also true for a bill with no line at all.
bool _isAllOut(CartPreview preview) => preview.lines.values.every(
  (line) => switch (line) {
    LineSoldOut() || LineMealPartOut() || LineRemoved() => true,
    LineOk() || LinePriceChanged() => false,
  },
);

ConfirmBlock? _placeBlock(DeliveryPlace place, CheckoutOptions options) {
  // An area alone is no address yet: the server needs the saved address.
  if (place is! AddressPlace) return ConfirmBlock.noAddress;
  return switch (options.place) {
    PlaceState.closed ||
    PlaceState.none ||
    PlaceState.missing => ConfirmBlock.areaClosedOrGone,
    PlaceState.ok || PlaceState.byPhone => null,
  };
}
