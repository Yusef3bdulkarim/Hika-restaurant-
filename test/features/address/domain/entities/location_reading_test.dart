import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/domain/entities/location_reading.dart';

LocationFound _found({double lat = 27.1}) =>
    LocationFound(GeoLocation(lat: lat, lng: 29.2));

void main() {
  group('LocationFound', () {
    test('should be equal when the location is the same', () {
      expect(_found(), _found());
    });

    test('should differ when the location differs', () {
      expect(_found(lat: 27.2), isNot(_found()));
    });
  });

  group('LocationReading', () {
    // Built at run time, so equal readings are not the same instance.
    final builders = <String, LocationReading Function()>{
      'LocationApproximate': LocationApproximate.new,
      'LocationServiceOff': LocationServiceOff.new,
      'LocationDenied': LocationDenied.new,
      'LocationDeniedForever': LocationDeniedForever.new,
    };

    for (final MapEntry(key: name, value: build) in builders.entries) {
      test('should be equal when both are $name', () {
        expect(build(), build());
      });
    }

    test('should differ when the types differ', () {
      final readings = {_found(), for (final build in builders.values) build()};

      expect(readings, hasLength(5));
    });
  });
}
