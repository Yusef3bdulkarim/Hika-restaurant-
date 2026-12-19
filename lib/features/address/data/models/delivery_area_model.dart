import '../../../../core/utils/json_readers.dart';
import '../../domain/entities/delivery_area.dart';
import 'geo_location_model.dart';

const _defaultLimitKm = 1.0;

/// A `delivery_areas` doc, read with the same rules as the server
/// (`functions/src/core/delivery-area.ts`). Throws [FormatException] or
/// [TypeError] on any bad or missing required field.
DeliveryArea deliveryAreaFromJson(String id, Map<String, dynamic> json) {
  return DeliveryArea(
    id: id,
    name: readNonEmptyString(json, 'name'),
    group: _group(json),
    fee: _fee(json),
    minOrder: _intFrom(0, json, 'minOrder'),
    isOpen: json['open'] as bool,
    center: geoLocationFromJson(
      Map<String, dynamic>.from(json['center'] as Map),
    ),
    limitKm: _limitKm(json),
  );
}

AreaGroup _group(Map<String, dynamic> json) {
  return switch (json['group'] as String) {
    'city' => AreaGroup.city,
    'village' => AreaGroup.village,
    final group => throw FormatException('Unknown area group', group),
  };
}

/// Only an explicit null means by phone: a missing key is a bad doc, so a
/// typing mistake in the key never turns a price into by phone.
AreaFee _fee(Map<String, dynamic> json) {
  if (json.containsKey('fee') && json['fee'] == null) {
    return FeeByPhone(
      minutes: json['minutes'] == null ? null : _intFrom(1, json, 'minutes'),
    );
  }
  return FixedFee(
    amount: _intFrom(1, json, 'fee'),
    minutes: _intFrom(1, json, 'minutes'),
  );
}

double _limitKm(Map<String, dynamic> json) {
  final limitKm = (json['limitKm'] as num?)?.toDouble() ?? _defaultLimitKm;
  if (!limitKm.isFinite || limitKm <= 0) {
    throw FormatException('Bad limitKm', limitKm);
  }
  return limitKm;
}

/// A whole number, [min] or more.
int _intFrom(int min, Map<String, dynamic> json, String key) {
  final value = readInt(json, key);
  if (value < min) throw FormatException('Below $min: $key', value);
  return value;
}
