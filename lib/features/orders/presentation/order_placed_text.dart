import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/utils/formatters.dart';
import '../domain/entities/order.dart';
import '../domain/entities/order_payment.dart';
import '../domain/utils/order_day.dart';

/// The time row of the confirmation card: its [label], the [day] word of a
/// booked time (null for an expected one) and the time [value].
typedef PlacedTimeRow = ({String label, String? day, String value});

/// The title under the stamp (Z25): «تم حجز طلبك» for a booked time,
/// «تم تسجيل طلبك» otherwise.
String placedTitleOf(AppLocalizations l10n, Order order) =>
    switch (order.time) {
      BookedFor() => l10n.placedTitleSlot,
      ExpectedAt() || null => l10n.placedTitle,
    };

/// The line under the title (Z25, Z30): the server's expected time, the
/// booked day and time, or «يتواصل المطعم معك» when the time is told by
/// phone. Null for a pickup with no time, which the server never stores.
/// [now] picks the day word (Z26).
String? placedLineOf(AppLocalizations l10n, Order order, DateTime now) =>
    switch ((order.place, order.time)) {
      (DeliveredTo(), ExpectedAt(:final at)) => l10n.placedAsap(
        l10n.time(at.toLocal()),
      ),
      (PickedUp(), ExpectedAt(:final at)) => l10n.placedPickup(
        l10n.time(at.toLocal()),
      ),
      (DeliveredTo(), BookedFor(:final from, :final to)) => l10n.placedSlot(
        _dayOf(l10n, from, now),
        l10n.timeBetween(from.toLocal(), to.toLocal()),
      ),
      (PickedUp(), BookedFor(:final from, :final to)) => l10n.placedSlotPickup(
        _dayOf(l10n, from, now),
        l10n.timeBetween(from.toLocal(), to.toLocal()),
      ),
      (DeliveredTo(), null) => l10n.placedByPhone,
      (PickedUp(), null) => null,
    };

/// The first row of the card, null when there is no time to show (told by
/// phone). [now] picks the day word (Z26).
PlacedTimeRow? placedTimeRowOf(
  AppLocalizations l10n,
  Order order,
  DateTime now,
) => switch ((order.place, order.time)) {
  (DeliveredTo(), ExpectedAt(:final at)) => (
    label: l10n.placedArrival,
    day: null,
    value: l10n.time(at.toLocal()),
  ),
  (PickedUp(), ExpectedAt(:final at)) => (
    label: l10n.placedPickupTime,
    day: null,
    value: l10n.time(at.toLocal()),
  ),
  (DeliveredTo(), BookedFor(:final from, :final to)) => (
    label: l10n.placedArrivalSlot,
    day: _dayOf(l10n, from, now),
    value: _range(l10n, from, to),
  ),
  (PickedUp(), BookedFor(:final from, :final to)) => (
    label: l10n.placedPickupSlot,
    day: _dayOf(l10n, from, now),
    value: _range(l10n, from, to),
  ),
  (_, null) => null,
};

/// The value of the fee row: «يحددها المطعم عند التواصل» for a delivery told
/// by phone, null otherwise (no fee row).
String? placedFeeOf(AppLocalizations l10n, Order order) =>
    order.place is DeliveredTo && order.time == null
    ? l10n.cartDeliveryFeeByPhone
    : null;

/// The value of the payment row: cash at the door or at the branch, or the
/// transfer method.
String placedPaymentOf(AppLocalizations l10n, Order order) =>
    switch (order.payment) {
      CashPayment() => switch (order.place) {
        DeliveredTo() => l10n.payCash,
        PickedUp() => l10n.placedCashBranch,
      },
      TransferPayment(method: PaymentMethod.instapay) => l10n.payInstapay,
      TransferPayment() => l10n.payVodafone,
    };

/// The points line under the card, after the delivery or after the pickup.
/// Null when the order earns no points (Z27).
String? placedPointsOf(AppLocalizations l10n, Order order) {
  final points = order.points;
  if (points == null) return null;
  final count = formatNumber(points.points);
  final value = l10n.money(points.value);
  return switch (order.place) {
    DeliveredTo() => l10n.cartPoints(points.points, count, value),
    PickedUp() => l10n.checkoutPointsPickup(points.points, count, value),
  };
}

/// The day word of the tab the slot was picked on, or its date (Z26).
String _dayOf(AppLocalizations l10n, DateTime from, DateTime now) =>
    switch (orderDayOf(from.toLocal(), now)) {
      OrderDayTonight() => l10n.slotTonight,
      OrderDayToday() => l10n.slotToday,
      OrderDayTomorrow() => l10n.slotTomorrow,
      OrderDayDate(:final date) => l10n.weekdayAndDate(date),
    };

/// `10:00 – 10:30 م`, as the time sheet writes a slot.
String _range(AppLocalizations l10n, DateTime from, DateTime to) =>
    l10n.slotRange(_minuteOf(from.toLocal()), _minuteOf(to.toLocal()));

int _minuteOf(DateTime value) => value.hour * 60 + value.minute;
