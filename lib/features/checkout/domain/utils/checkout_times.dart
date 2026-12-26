import '../../../../core/utils/cairo_time.dart';
import '../../../address/domain/entities/delivery_area.dart';
import '../../../app_config/domain/entities/app_config.dart';
import '../../../app_config/domain/entities/opening_hours.dart';
import '../entities/checkout_draft.dart';
import '../entities/checkout_options.dart';

/// One working day, from its opening to its closing, so 2:00 on Friday still
/// belongs to Thursday. [date] is the Cairo date of the opening, and no orders
/// from [ordersStopAt] on.
typedef _WorkingDay = ({
  SlotDayKind kind,
  DateTime date,
  DateTime opensAt,
  DateTime closesAt,
  DateTime ordersStopAt,
});

const _slot = Duration(minutes: 30);

/// What can be chosen at [now], worked out on the phone in Cairo time, the
/// same as the server gives (`functions/src/checkout/times.ts` and
/// `checkout-options.ts`, `functions/src/core/opening-hours.ts`).
///
/// [delivery] is ignored for pickup. It is null with no area chosen; its
/// `area` is null when that area is no longer there. The dates of the days are
/// midnight in UTC, to be shown as given.
///
/// Null when [config] has no opening hours, or no pickup minutes for a pickup
/// (B13).
CheckoutOptions? checkoutOptionsOf({
  required AppConfig config,
  required CheckoutMethod method,
  required ({String areaId, DeliveryArea? area})? delivery,
  required DateTime now,
}) {
  final hours = config.openingHours;
  if (hours == null) return null;
  final (place, minutes) = switch (method) {
    CheckoutMethod.pickup => (PlaceState.ok, config.pickupMinutes),
    CheckoutMethod.delivery => _deliveryPlace(delivery),
  };
  if (place == PlaceState.ok && minutes == null) return null;

  final at = _startOfMinute(now);
  final (first, second) = _workingDays(hours, at);
  return CheckoutOptions(
    place: place,
    asap: config.closedNow
        ? const AsapClosed(opensAt: null)
        : _asapOf(hours, first, minutes, at),
    days: [
      if (minutes != null) ...[
        // Closed by hand: nobody knows when that ends, so only the second day.
        _slotDay(
          first,
          config.closedNow ? const [] : _slots(first, minutes, at),
        ),
        _slotDay(second, _slots(second, minutes, at)),
      ],
    ],
  );
}

/// The first match wins: none, missing, closed, by phone, ok. Only an ok place
/// gives minutes.
(PlaceState, int?) _deliveryPlace(
  ({String areaId, DeliveryArea? area})? delivery,
) {
  if (delivery == null) return (PlaceState.none, null);
  final area = delivery.area;
  if (area == null) return (PlaceState.missing, null);
  if (!area.isOpen) return (PlaceState.closed, null);
  return switch (area.fee) {
    FeeByPhone() => (PlaceState.byPhone, null),
    FixedFee(:final minutes) => (PlaceState.ok, minutes),
  };
}

/// Closed before the opening and from the last order on. Still open but the
/// [minutes] pass the closing: ended. No [minutes] never pass it.
AsapState _asapOf(
  OpeningHours hours,
  _WorkingDay day,
  int? minutes,
  DateTime at,
) {
  if (at.isBefore(day.opensAt) || !at.isBefore(day.ordersStopAt)) {
    return AsapClosed(opensAt: hours.opens);
  }
  if (minutes != null &&
      at.add(Duration(minutes: minutes)).isAfter(day.closesAt)) {
    return const AsapEnded();
  }
  return AsapOk(minutes: minutes);
}

/// The working day that is open at [at] or opens next, and the one after it:
/// tonight and today after midnight while last night's day is still open, else
/// today and tomorrow. Closed by hand does not change them.
(_WorkingDay, _WorkingDay) _workingDays(OpeningHours hours, DateTime at) {
  final today = cairoClock(at).date;
  final lastNight = _workingDay(hours, addDays(today, -1), SlotDayKind.tonight);
  if (at.isBefore(lastNight.closesAt)) {
    return (lastNight, _workingDay(hours, today, SlotDayKind.today));
  }
  return (
    _workingDay(hours, today, SlotDayKind.today),
    _workingDay(hours, addDays(today, 1), SlotDayKind.tomorrow),
  );
}

_WorkingDay _workingDay(OpeningHours hours, DateTime date, SlotDayKind kind) {
  // Counted from the opening, so a time after midnight falls on the next date.
  DateTime instantOf(int minute) => cairoInstant(
    date,
    hours.opens + (minute - hours.opens) % Duration.minutesPerDay,
  );
  return (
    kind: kind,
    date: date,
    opensAt: instantOf(hours.opens),
    closesAt: instantOf(hours.closes),
    ordersStopAt: instantOf(hours.lastOrder ?? hours.closes),
  );
}

SlotDay _slotDay(_WorkingDay day, List<TimeSlot> slots) =>
    SlotDay(day: day.kind, date: day.date, slots: slots);

/// Half hour slots from the opening, or [at] when it is later, + [minutes], up
/// to the closing. Each lasts 30 real minutes, so on the nights the clock
/// changes the labels follow the clock and the starts stay 30 minutes apart.
List<TimeSlot> _slots(_WorkingDay day, int minutes, DateTime at) {
  final from = at.isAfter(day.opensAt) ? at : day.opensAt;
  final slots = <TimeSlot>[];
  var start = _upToHalfHour(from.add(Duration(minutes: minutes)));
  var end = start.add(_slot);
  while (!end.isAfter(day.closesAt)) {
    slots.add(
      TimeSlot(
        start: start,
        from: cairoClock(start).minute,
        to: cairoClock(end).minute,
      ),
    );
    start = end;
    end = start.add(_slot);
  }
  return slots;
}

/// Up to the next half hour of the Cairo clock; an exact half hour stays. The
/// clock changes only on the hour, so the added minutes never cross a change.
DateTime _upToHalfHour(DateTime instant) => instant.add(
  Duration(minutes: -cairoClock(instant).minute % _slot.inMinutes),
);

/// [now] in UTC without its seconds: they are ignored, and the start of a slot
/// is the same instant whenever it is worked out.
DateTime _startOfMinute(DateTime now) {
  final utc = now.toUtc();
  return DateTime.utc(utc.year, utc.month, utc.day, utc.hour, utc.minute);
}
