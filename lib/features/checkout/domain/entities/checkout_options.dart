import 'package:equatable/equatable.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';

/// What the server says about the chosen place. Pickup is always [ok].
enum PlaceState {
  /// A delivery area with a price and slots.
  ok,

  /// An area whose fee and time are told by phone.
  byPhone,

  /// No address or area chosen yet.
  none,

  /// The area is closed for now.
  closed,

  /// The address or area is not there any more.
  missing,
}

/// Whether «as soon as possible» can be ordered now.
sealed class AsapState extends Equatable {
  const AsapState();
}

/// Open: the order arrives in about [minutes].
final class AsapOk extends AsapState {
  const AsapOk({required this.minutes, required this.transfer});

  /// Null when the place gives no minutes (by phone, none, closed, missing).
  final int? minutes;

  /// Whether a transfer can still be paid for this choice.
  final bool transfer;

  @override
  List<Object?> get props => [minutes, transfer];
}

/// Still open, but the minutes do not fit before the closing any more.
final class AsapEnded extends AsapState {
  const AsapEnded();

  @override
  List<Object?> get props => [];
}

/// Closed now.
final class AsapClosed extends AsapState {
  const AsapClosed({required this.opensAt});

  /// The minute of the day it opens, null when closed by hand.
  final int? opensAt;

  @override
  List<Object?> get props => [opensAt];
}

/// Which working day a tab shows.
enum SlotDayKind { tonight, today, tomorrow }

/// One bookable slot. [from] and [to] are Cairo minutes of the day, ready to
/// show; [start] is the UTC instant `placeOrder` gets back.
final class TimeSlot extends Equatable {
  const TimeSlot({
    required this.start,
    required this.from,
    required this.to,
    required this.transfer,
  });

  final DateTime start;
  final int from;

  /// 0 for a slot that ends at midnight.
  final int to;

  /// Whether a transfer can still be paid for this slot.
  final bool transfer;

  @override
  List<Object?> get props => [start, from, to, transfer];
}

/// The slots of one working day, from its opening to its closing.
final class SlotDay extends Equatable {
  SlotDay({
    required this.day,
    required this.date,
    required List<TimeSlot> slots,
  }) : slots = List.unmodifiable(slots);

  final SlotDayKind day;

  /// The date of the day's opening.
  final DateTime date;

  /// Empty when the day has no slots left.
  final List<TimeSlot> slots;

  @override
  List<Object?> get props => [day, date, slots];
}

/// The title a slot is listed under in the time sheet.
enum DayPart { noon, evening, afterMidnight }

/// Where [slot] goes in the time sheet, by its Cairo start minute: before
/// 6:00 ص after midnight, before 5:00 م noon (so a pickup slot of 11:30 ص is
/// noon too), else evening.
DayPart dayPartOf(TimeSlot slot) {
  if (slot.from < _sixAm) return DayPart.afterMidnight;
  if (slot.from < _fivePm) return DayPart.noon;
  return DayPart.evening;
}

const int _sixAm = 6 * 60;
const int _fivePm = 17 * 60;

/// What can be chosen for an order right now.
final class CheckoutOptions extends Equatable {
  CheckoutOptions({
    required this.place,
    required this.asap,
    required List<SlotDay> days,
    required List<PaymentMethod> transfers,
  }) : days = List.unmodifiable(days),
       transfers = List.unmodifiable(transfers);

  final PlaceState place;
  final AsapState asap;

  /// Two days when [place] is [PlaceState.ok], else empty.
  final List<SlotDay> days;

  /// The transfer methods that are on, in the server's order.
  final List<PaymentMethod> transfers;

  @override
  List<Object?> get props => [place, asap, days, transfers];
}
