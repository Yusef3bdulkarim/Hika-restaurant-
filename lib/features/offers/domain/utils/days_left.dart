/// The last calendar day an offer runs, as a date only (midnight UTC, so
/// days can be subtracted). An offer that ends exactly at 00:00 belongs to
/// the day before. [endsAt] is in the phone's time zone.
DateTime lastDayOf(DateTime endsAt) =>
    _dateOnly(endsAt.subtract(const Duration(microseconds: 1)));

/// Calendar days from [now] to the last day: 0 = ends today. It compares
/// dates, not 24 h spans: a day with a clock change has 23 or 25 hours.
int daysLeft({required DateTime endsAt, required DateTime now}) =>
    lastDayOf(endsAt).difference(_dateOnly(now)).inDays;

DateTime _dateOnly(DateTime time) =>
    DateTime.utc(time.year, time.month, time.day);
