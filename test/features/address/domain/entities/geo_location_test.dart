import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';

GeoLocation _location({double lat = 27.1, double lng = 29.2}) =>
    GeoLocation(lat: lat, lng: lng);

void main() {
  group('GeoLocation', () {
    test('should be equal when every field is the same', () {
      expect(_location(), _location());
    });

    test('should differ when the latitude differs', () {
      expect(_location(lat: 27.2), isNot(_location()));
    });

    test('should differ when the longitude differs', () {
      expect(_location(lng: 29.3), isNot(_location()));
    });
  });
}
