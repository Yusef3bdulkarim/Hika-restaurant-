import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/domain/utils/area_distance.dart';

const _location = GeoLocation(lat: 27.1, lng: 29.2);

/// The airports of Nashville and Los Angeles, and the distance published for
/// them at https://rosettacode.org/wiki/Haversine_formula (radius 6371 km).
const _nashville = GeoLocation(lat: 36.12, lng: -86.67);
const _losAngeles = GeoLocation(lat: 33.94, lng: -118.40);
const _publishedKm = 2886.444;

/// A point about [km] north of [_location]: one degree is about 111 km.
GeoLocation _north(double km) =>
    GeoLocation(lat: _location.lat + km / 111, lng: _location.lng);

DeliveryArea _area({
  String id = 'city-a',
  AreaGroup group = AreaGroup.city,
  AreaFee fee = const FixedFee(amount: 20, minutes: 30),
  bool isOpen = true,
  double kmAway = 0.5,
  double limitKm = 1,
}) => DeliveryArea(
  id: id,
  name: 'وسط البلد',
  group: group,
  fee: fee,
  minOrder: 0,
  isOpen: isOpen,
  center: _north(kmAway),
  limitKm: limitKm,
);

void main() {
  group('distanceKm', () {
    test('should be 0 when both points are the same', () {
      expect(distanceKm(_location, _location), 0);
    });

    test('should be within 1 percent when the distance is known', () {
      expect(
        distanceKm(_nashville, _losAngeles),
        closeTo(_publishedKm, _publishedKm * 0.01),
      );
    });

    test('should be the same when the points are swapped', () {
      expect(
        distanceKm(_losAngeles, _nashville),
        closeTo(distanceKm(_nashville, _losAngeles), 1e-9),
      );
    });
  });

  group('nearestArea', () {
    test('should give the closest area when there are three', () {
      final closest = _area(id: 'city-b', kmAway: 0.2);

      final result = nearestArea(_location, [
        _area(kmAway: 0.6),
        closest,
        _area(id: 'city-c', kmAway: 0.8),
      ]);

      expect(result, closest);
    });

    test('should give none when the closest area is closed', () {
      final result = nearestArea(_location, [
        _area(isOpen: false, kmAway: 0.2),
        _area(id: 'city-b', kmAway: 0.6),
      ]);

      expect(result, isNull);
    });

    test('should give none when the closest area is past its limit', () {
      final result = nearestArea(_location, [
        _area(kmAway: 1.5),
        _area(id: 'city-b', kmAway: 1.8, limitKm: 2),
      ]);

      expect(result, isNull);
    });

    test('should give the area when a wider limit covers the distance', () {
      final area = _area(kmAway: 1.5, limitKm: 2);

      expect(nearestArea(_location, [area]), area);
    });

    test('should give a village by phone when it is the closest', () {
      final village = _area(
        id: 'village-a',
        group: AreaGroup.village,
        fee: const FeeByPhone(minutes: null),
        kmAway: 0.2,
      );

      expect(nearestArea(_location, [_area(), village]), village);
    });

    test('should give none when there are no areas', () {
      expect(nearestArea(_location, const []), isNull);
    });
  });

  group('isFar', () {
    test('should be false when the location is under the limit', () {
      expect(isFar(_location, _area(kmAway: 0.9)), isFalse);
    });

    test('should be false when the location is exactly at the limit', () {
      final limitKm = distanceKm(_location, _north(1));

      expect(isFar(_location, _area(kmAway: 1, limitKm: limitKm)), isFalse);
    });

    test('should be true when the location is over the limit', () {
      expect(isFar(_location, _area(kmAway: 1.1)), isTrue);
    });
  });
}
