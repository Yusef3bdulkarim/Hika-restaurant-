// The app's twin of the server's Cairo time (functions/src/core/cairo-time.ts,
// plan checkout_payment/11 P7): from an instant to the Cairo clock and back,
// never from the time zone of the phone. The server reads the summer time from
// the time zone data, here it is the law of 2023 written down, so a change of
// the law needs an app update.

/// What the Cairo clock shows: the date, as its midnight in UTC, and the minute
/// of that day (0-1439).
typedef CairoClock = ({DateTime date, int minute});

const _winterOffset = Duration(hours: 2);
const _summerOffset = Duration(hours: 3);

/// The Cairo clock at [instant], a UTC or a local [DateTime]. Seconds are
/// dropped.
CairoClock cairoClock(DateTime instant) {
  final utc = instant.toUtc();
  final wall = utc.add(_isSummer(utc) ? _summerOffset : _winterOffset);
  return (
    date: DateTime.utc(wall.year, wall.month, wall.day),
    minute: wall.hour * 60 + wall.minute,
  );
}

/// The UTC instant the Cairo clock shows [minute] on [date], whose year, month
/// and day are used as given. A minute of 1440 or more falls on the next date.
/// A time the clock skips (the spring night) moves forward by the skipped hour,
/// and a time it shows twice (the autumn night) is its first showing. Throws
/// [RangeError] when [minute] is negative.
DateTime cairoInstant(DateTime date, int minute) {
  RangeError.checkNotNegative(minute, 'minute');
  final wall = DateTime.utc(date.year, date.month, date.day, 0, minute);
  // Summer first: it is the earlier of the two showings. A skipped time is not
  // summer yet, so it keeps the winter offset from before the skip.
  final inSummer = wall.subtract(_summerOffset);
  return _isSummer(inSummer) ? inSummer : wall.subtract(_winterOffset);
}

/// The date [days] after [date] (before it when negative), as its midnight in
/// UTC.
DateTime addDays(DateTime date, int days) =>
    DateTime.utc(date.year, date.month, date.day + days);

/// From the last Friday of April at 00:00, when the clock jumps to 01:00, to
/// the last Thursday of October at 24:00, when it goes back to 23:00.
bool _isSummer(DateTime utc) {
  final starts = _lastWeekday(
    utc.year,
    DateTime.april,
    DateTime.friday,
  ).subtract(_winterOffset);
  final ends = _lastWeekday(
    utc.year,
    DateTime.october,
    DateTime.thursday,
  ).add(const Duration(days: 1)).subtract(_summerOffset);
  return !utc.isBefore(starts) && utc.isBefore(ends);
}

DateTime _lastWeekday(int year, int month, int weekday) {
  final last = DateTime.utc(year, month + 1, 0);
  return addDays(last, -((last.weekday - weekday) % DateTime.daysPerWeek));
}
