import 'package:equatable/equatable.dart';

/// The day word of a booked order, the one of the checkout tab it was picked
/// on (Z26).
sealed class OrderDay extends Equatable {
  const OrderDay();

  @override
  List<Object?> get props => const [];
}

/// Last night's working day, still going on after midnight («الليلة»).
final class OrderDayTonight extends OrderDay {
  const OrderDayTonight();
}

/// Today's working day («اليوم»).
final class OrderDayToday extends OrderDay {
  const OrderDayToday();
}

/// Tomorrow's working day («غدا»).
final class OrderDayTomorrow extends OrderDay {
  const OrderDayTomorrow();
}

/// Any other day: a day that passed or one further ahead.
final class OrderDayDate extends OrderDay {
  const OrderDayDate(this.date);

  /// The date of the working day's opening, at midnight.
  final DateTime date;

  @override
  List<Object?> get props => [date];
}

/// The day of a slot that starts at [from], seen at [now]. A time before
/// 6:00 ص belongs to the working day of the evening before it, as the time
/// sheet puts it after midnight (`dayPartOf`). After midnight, before 6:00 ص,
/// that evening's day is [OrderDayTonight]. Both times are read as given, in
/// the same time zone: convert a UTC time with `toLocal()` first.
OrderDay orderDayOf(DateTime from, DateTime now) {
  final day = _workingDate(from);
  final today = DateTime(now.year, now.month, now.day);
  final days = _daysBetween(today, day);
  if (days == 0) return const OrderDayToday();
  if (days == 1) return const OrderDayTomorrow();
  if (days == -1 && now.hour < _dayStartHour) return const OrderDayTonight();
  return OrderDayDate(day);
}

const int _dayStartHour = 6;

DateTime _workingDate(DateTime time) {
  final date = DateTime(time.year, time.month, time.day);
  return time.hour < _dayStartHour
      ? DateTime(date.year, date.month, date.day - 1)
      : date;
}

/// Calendar days from [from] to [to], by date, not by 24 h spans: a day with
/// a clock change has 23 or 25 hours.
int _daysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
