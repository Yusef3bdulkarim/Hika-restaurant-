import '../../domain/entities/geo_location.dart';

/// A `{lat, lng}` map. Throws [FormatException] when a degree is out of range,
/// [TypeError] when one is missing or not a number.
GeoLocation geoLocationFromJson(Map<String, dynamic> json) {
  return GeoLocation(
    lat: _degrees(json, 'lat', max: 90),
    lng: _degrees(json, 'lng', max: 180),
  );
}

Map<String, dynamic> geoLocationToJson(GeoLocation location) => {
  'lat': location.lat,
  'lng': location.lng,
};

double _degrees(Map<String, dynamic> json, String key, {required int max}) {
  // Firestore gives an int for a whole number.
  final value = (json[key] as num).toDouble();
  // NaN fails the comparison, so it is refused too.
  if (!(value.abs() <= max)) throw FormatException('Bad $key', value);
  return value;
}
