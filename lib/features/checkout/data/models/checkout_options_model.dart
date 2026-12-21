import '../../../../core/utils/json_readers.dart';
import '../../../orders/domain/entities/order_payment.dart';
import '../../domain/entities/checkout_draft.dart';
import '../../domain/entities/checkout_options.dart';

/// The `checkoutOptions` request. The server refuses an `areaId` on a pickup
/// and wants the key on a delivery even when there is no area yet, so a
/// pickup sends only its type and a delivery always sends the key.
Map<String, dynamic> optionsRequestToJson({
  required CheckoutMethod method,
  String? areaId,
}) => switch (method) {
  CheckoutMethod.pickup => {'type': 'pickup'},
  CheckoutMethod.delivery => {'type': 'delivery', 'areaId': areaId},
};

/// The options in a `checkoutOptions` answer. Every field must be there, null
/// only where the contract allows it (`minutes`, `opensAt`). An unknown place,
/// state, day or method, a minute of the day outside 0-1439, a bad date or
/// a `start` that is not a UTC instant throws [FormatException]; any other
/// missing or wrongly typed field throws [TypeError].
///
/// `start` is kept in UTC as the server gave it: the slots are shown from
/// `from` and `to`, which come ready in Cairo minutes (U18), and `start` only
/// goes back to `placeOrder` unchanged.
CheckoutOptions checkoutOptionsFromJson(Object? json) {
  final map = asJsonMap(json);
  return CheckoutOptions(
    place: _named(PlaceState.values, map['place'], 'place'),
    asap: _asap(asJsonMap(map['asap'])),
    days: [
      for (final day in map['days'] as List<Object?>) _day(asJsonMap(day)),
    ],
    transfers: [
      for (final method in map['transfers'] as List<Object?>)
        _named(_transferMethods, method, 'transfer method'),
    ],
  );
}

const _transferMethods = [PaymentMethod.vodafoneCash, PaymentMethod.instapay];

AsapState _asap(Map<String, dynamic> json) => switch (json['state'] as String) {
  'ok' => AsapOk(
    minutes: readNullableInt(json, 'minutes'),
    transfer: json['transfer'] as bool,
  ),
  'ended' => const AsapEnded(),
  'closed' => AsapClosed(opensAt: _nullableMinute(json, 'opensAt')),
  final state => throw FormatException('Unknown asap state', state),
};

SlotDay _day(Map<String, dynamic> json) => SlotDay(
  day: _named(SlotDayKind.values, json['day'], 'day'),
  date: _date(json['date'] as String),
  slots: [
    for (final slot in json['slots'] as List<Object?>) _slot(asJsonMap(slot)),
  ],
);

TimeSlot _slot(Map<String, dynamic> json) => TimeSlot(
  start: _utcInstant(json['start'] as String),
  from: _minute(json, 'from'),
  to: _minute(json, 'to'),
  transfer: json['transfer'] as bool,
);

/// A `YYYY-MM-DD` date as a [DateTime] of the phone's time zone at midnight.
/// Anything else, a month or a day that is not on the calendar included,
/// throws [FormatException].
DateTime _date(String value) {
  final match = _dateFormat.firstMatch(value);
  if (match == null) throw FormatException('Not a YYYY-MM-DD date', value);
  final year = int.parse(match[1]!);
  final month = int.parse(match[2]!);
  final day = int.parse(match[3]!);
  final date = DateTime(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    throw FormatException('Not a date on the calendar', value);
  }
  return date;
}

final _dateFormat = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// An ISO 8601 instant in UTC, kept in UTC. One without a time zone or in
/// another time zone throws [FormatException].
DateTime _utcInstant(String value) {
  final instant = DateTime.parse(value);
  if (!instant.isUtc) throw FormatException('Not a UTC instant', value);
  return instant;
}

/// A minute of the day, 0-1439.
int _minute(Map<String, dynamic> json, String key) =>
    _checkMinute(readInt(json, key), key);

/// A minute of the day that can be null but must be there.
int? _nullableMinute(Map<String, dynamic> json, String key) =>
    switch (readNullableInt(json, key)) {
      null => null,
      final minute => _checkMinute(minute, key),
    };

int _checkMinute(int minute, String key) {
  if (minute < 0 || minute >= _minutesPerDay) {
    throw FormatException('Not a minute of the day: $key', minute);
  }
  return minute;
}

const int _minutesPerDay = 24 * 60;

/// The value of [values] whose name is [json], else [FormatException].
T _named<T extends Enum>(List<T> values, Object? json, String what) {
  for (final value in values) {
    if (value.name == json) return value;
  }
  throw FormatException('Unknown $what', json);
}
