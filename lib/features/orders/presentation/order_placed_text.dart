import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/utils/formatters.dart';
import '../../notifications/presentation/widgets/push_sample_cards.dart';
import '../domain/entities/order.dart';
import '../domain/entities/order_payment.dart';
import '../domain/utils/order_day.dart';

/// The time row of the confirmation card: its [label], the [day] word of a
/// booked time (null for an expected one) and the time [value].
typedef PlacedTimeRow = ({String label, String? day, String value});

/// The title under the stamp (Z25): «تم استلام الإيصال» for a transfer
/// (X34), else «تم حجز طلبك» for a booked time and «تم تسجيل طلبك»
/// otherwise.
String placedTitleOf(AppLocalizations l10n, Order order) =>
    switch ((order.payment, order.time)) {
      (TransferPayment(), _) => l10n.placedReceipt,
      (CashPayment(), BookedFor()) => l10n.placedTitleSlot,
      (CashPayment(), ExpectedAt() || null) => l10n.placedTitle,
    };

/// The line under the title (Z25, Z30): for a transfer the minutes of its
/// review (X34), else the server's expected time, the booked day and time,
/// or that the restaurant calls when the time is told by phone. Null for a
/// cash pickup with no time, which the server never stores. [now] picks the
/// day word (Z26).
String? placedLineOf(AppLocalizations l10n, Order order, DateTime now) =>
    switch (order.payment) {
      TransferPayment(:final reviewMinutes) => l10n.placedReview(reviewMinutes),
      CashPayment() => _cashLineOf(l10n, order, now),
    };

String? _cashLineOf(AppLocalizations l10n, Order order, DateTime now) =>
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
      (DeliveredTo(), null) => _byPhoneLineOf(l10n, order.waitsForOpening),
      (PickedUp(), null) => null,
    };

/// When the restaurant calls: after its opening for an order sent while it
/// was closed, with the hour unless it was closed by hand. It follows the
/// order, not the clock: the line stays true after the opening.
String _byPhoneLineOf(AppLocalizations l10n, WaitsForOpening? waits) =>
    switch (waits) {
      null => l10n.placedByPhone,
      WaitsForOpening(opensAt: null) => l10n.placedByPhoneAfterOpening,
      WaitsForOpening(:final opensAt?) => l10n.placedByPhoneAfter(
        l10n.time(opensAt.toLocal()),
      ),
    };

/// The first row of the card, null when there is no time to show (told by
/// phone). A transfer as soon as possible has «بعد تأكيد الدفع» in place of
/// the time (X34). [now] picks the day word (Z26).
PlacedTimeRow? placedTimeRowOf(
  AppLocalizations l10n,
  Order order,
  DateTime now,
) => switch ((order.place, order.time)) {
  (DeliveredTo(), ExpectedAt(:final at)) => (
    label: l10n.placedArrival,
    day: null,
    value: _expectedOf(l10n, order, at),
  ),
  (PickedUp(), ExpectedAt(:final at)) => (
    label: l10n.placedPickupTime,
    day: null,
    value: _expectedOf(l10n, order, at),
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

/// The blue word after the method of a transfer: «قيد المراجعة». Null for
/// cash.
String? placedReviewOf(AppLocalizations l10n, Order order) =>
    switch (order.payment) {
      TransferPayment() => l10n.placedUnderReview,
      CashPayment() => null,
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

/// The words of the notifications sheet over the page (plan 09 F9): of the
/// payment while a transfer is under review, else of the delivery or the
/// pickup. Null = no sheet: the order still waits for its receipt, or there
/// is nothing left to tell (F8).
PushPromptKind? pushPromptKindOf(Order order) => switch (order.status) {
  OrderStatus.underReview => PushPromptKind.transfer,
  OrderStatus.received ||
  OrderStatus.preparing ||
  OrderStatus.onTheWay ||
  OrderStatus.ready => switch (order.place) {
    DeliveredTo() => PushPromptKind.delivery,
    PickedUp() => PushPromptKind.pickup,
  },
  OrderStatus.awaitingReceipt ||
  OrderStatus.receiptRejected ||
  OrderStatus.delivered ||
  OrderStatus.cancelled => null,
};

/// The expected time [at], or «بعد تأكيد الدفع» while a transfer waits for
/// its review.
String _expectedOf(AppLocalizations l10n, Order order, DateTime at) =>
    switch (order.payment) {
      TransferPayment() => l10n.placedAfterPayment,
      CashPayment() => l10n.time(at.toLocal()),
    };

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
