import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/address/data/models/geo_location_model.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';

void main() {
  group('geoLocationFromJson', () {
    test('should read both degrees when they are fractions', () {
      final result = geoLocationFromJson({'lat': 30.5, 'lng': 31.2});

      expect(result, const GeoLocation(lat: 30.5, lng: 31.2));
    });

    test('should read both degrees when they are whole numbers', () {
      final result = geoLocationFromJson({'lat': 27, 'lng': 29});

      expect(result, const GeoLocation(lat: 27, lng: 29));
    });

    for (final (lat, lng) in [(90, 180), (-90, -180)]) {
      test('should accept the location when it is at the limit $lat $lng', () {
        final result = geoLocationFromJson({'lat': lat, 'lng': lng});

        expect(result, GeoLocation(lat: lat.toDouble(), lng: lng.toDouble()));
      });
    }

    final outOfRange = <(String, Map<String, dynamic>)>[
      ('lat is above 90', {'lat': 90.1, 'lng': 31.2}),
      ('lat is below -90', {'lat': -90.1, 'lng': 31.2}),
      ('lng is above 180', {'lat': 30.5, 'lng': 180.1}),
      ('lng is below -180', {'lat': 30.5, 'lng': -180.1}),
      ('lat is NaN', {'lat': double.nan, 'lng': 31.2}),
      ('lng is infinite', {'lat': 30.5, 'lng': double.infinity}),
    ];
    for (final (reason, json) in outOfRange) {
      test('should throw FormatException when $reason', () {
        expect(() => geoLocationFromJson(json), throwsFormatException);
      });
    }

    final wrongType = <(String, Map<String, dynamic>)>[
      ('lat is missing', {'lng': 31.2}),
      ('lng is missing', {'lat': 30.5}),
      ('lat is null', {'lat': null, 'lng': 31.2}),
      ('lat is a string', {'lat': '30.5', 'lng': 31.2}),
    ];
    for (final (reason, json) in wrongType) {
      test('should throw TypeError when $reason', () {
        expect(() => geoLocationFromJson(json), throwsA(isA<TypeError>()));
      });
    }
  });

  group('geoLocationToJson', () {
    test('should write both degrees when given a location', () {
      final result = geoLocationToJson(const GeoLocation(lat: 30.5, lng: 31.2));

      expect(result, {'lat': 30.5, 'lng': 31.2});
    });
  });
}
