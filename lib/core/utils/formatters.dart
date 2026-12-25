import 'package:intl/intl.dart';

import '../l10n/generated/app_localizations.dart';

// `en` on purpose: Western digits and a comma for thousands on any device locale.
final _whole = NumberFormat('#,##0', 'en');
final _fraction = NumberFormat('#,##0.00', 'en');

/// `25000` → `25,000`, `13.5` → `13.50`. Rounded to 2 decimals first, then
/// shown with no decimals when whole (`220.004` → `220`, `-0.001` → `0`).
/// Throws [ArgumentError] for NaN or infinity: a bad amount must not reach the screen.
String formatNumber(num value) {
  if (!value.isFinite) {
    throw ArgumentError.value(value, 'value', 'must be finite');
  }
  final rounded = (value * 100).round() / 100;
  return (rounded % 1 == 0 ? _whole : _fraction).format(rounded);
}

/// 24h → 12h clock: `(21, 30)` → `9:30` (pm), `(1, 0)` → `1:00` (am).
/// Midnight is `12` with no minutes, as the design writes it («12 ص»).
({String clock, bool isAm}) formatClock(int hour, int minute) {
  if (hour < 0 || hour > 23) {
    throw ArgumentError.value(hour, 'hour', 'must be 0-23');
  }
  if (minute < 0 || minute > 59) {
    throw ArgumentError.value(minute, 'minute', 'must be 0-59');
  }
  final isAm = hour < 12;
  if (hour == 0 && minute == 0) return (clock: '12', isAm: isAm);
  final hour12 = hour % 12 == 0 ? 12 : hour % 12;
  return (clock: '$hour12:${minute.toString().padLeft(2, '0')}', isAm: isAm);
}

/// `4 min 12 s` → `04:12`, minutes and seconds. Parts of a second are
/// dropped, and a time under zero is `00:00`.
String countdown(Duration left) {
  if (left.isNegative) return '00:00';
  final minutes = left.inMinutes.toString().padLeft(2, '0');
  final seconds = (left.inSeconds % 60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}

/// Display text built from l10n strings, e.g. `l10n.money(220)`.
extension HikaFormatters on AppLocalizations {
  /// `220` → `220 ج.م` (non-breaking space). [amount] is in pounds.
  String money(num amount) => moneyAmount(formatNumber(amount));

  /// `50` → `−50 ج.م`: an amount taken off the bill, given without its sign.
  /// The left-to-right mark keeps the minus on the left of the number in
  /// Arabic text.
  String moneyOff(num amount) =>
      moneyAmount('\u200E\u2212${formatNumber(amount)}');

  /// `21:30` → `9:30 م` (non-breaking space). Uses [value]'s hour and minute
  /// as given: convert a UTC time with `toLocal()` first.
  String time(DateTime value) {
    final (:clock, :isAm) = formatClock(value.hour, value.minute);
    return isAm ? timeAm(clock) : timePm(clock);
  }

  /// `150` → `2:30 ص` (non-breaking space). [minute] counts from midnight
  /// (0-1439), as the opening hours keep their times.
  String minuteOfDay(int minute) =>
      time(DateTime(2000, 1, 1, minute ~/ 60, minute % 60));

  /// `2026-11-05` → `5 نوفمبر` (non-breaking space), no year. Uses [date]'s
  /// day and month as given.
  String dayMonth(DateTime date) => dayAndMonth(date.day, date);

  /// `2026-10-22` → `الخميس 22 أكتوبر`, as a day tab writes its date. Uses
  /// [date]'s weekday, day and month as given.
  String weekdayAndDate(DateTime date) =>
      weekdayDayAndMonth(date, date.day, date);

  /// `(1320, 1350)` → `10:00 – 10:30 م`, `(1410, 0)` → `11:30 م – 12:00 ص`.
  /// [from] and [to] count minutes from midnight (0-1439) as `TimeSlot` keeps
  /// them: a slot that ends at midnight has `to` = 0. The period is written
  /// once when both ends share it. Midnight is `12:00`, with its minutes.
  String slotRange(int from, int to) {
    final (clock: fromClock, isAm: fromAm) = _slotClock(from);
    final (clock: toClock, isAm: toAm) = _slotClock(to);
    String period(String clock, bool isAm) =>
        isAm ? timeAm(clock) : timePm(clock);
    if (fromAm == toAm) return period('$fromClock$_dash$toClock', fromAm);
    return '${period(fromClock, fromAm)}$_dash${period(toClock, toAm)}';
  }

  /// `22:00`, `22:30` → `بين 10:00 و 10:30 م`, `23:30`, `00:00` →
  /// `بين 11:30 م و 12:00 ص`: the booked time of an order. The period is
  /// written once when both ends share it. Midnight is `12:00`, with its
  /// minutes. Uses the hour and minute as given: convert a UTC time with
  /// `toLocal()` first.
  String timeBetween(DateTime from, DateTime to) {
    final (clock: fromClock, isAm: fromAm) = _slotClock(_minuteOf(from));
    final (clock: toClock, isAm: toAm) = _slotClock(_minuteOf(to));
    return placedBetween(
      fromAm == toAm ? fromClock : _withPeriod(fromClock, fromAm),
      _withPeriod(toClock, toAm),
    );
  }

  String _withPeriod(String clock, bool isAm) =>
      isAm ? timeAm(clock) : timePm(clock);
}

int _minuteOf(DateTime value) => value.hour * 60 + value.minute;

const _dash = ' \u2013 ';

/// [formatClock] with the minutes always on: midnight is `12:00`, not `12`.
({String clock, bool isAm}) _slotClock(int minute) {
  if (minute < 0 || minute > 1439) {
    throw ArgumentError.value(minute, 'minute', 'must be 0-1439');
  }
  final (:clock, :isAm) = formatClock(minute ~/ 60, minute % 60);
  return (clock: clock == '12' ? '12:00' : clock, isAm: isAm);
}

/// `01123456789` → `0112 345 6789`, read left to right in Arabic text too
/// (wrapped in a left-to-right isolate). Any other length is returned as it is.
String phoneGroups(String phone) {
  if (phone.length != 11) return phone;
  return '\u2066${phone.substring(0, 4)} ${phone.substring(4, 7)} '
      '${phone.substring(7)}\u2069';
}
