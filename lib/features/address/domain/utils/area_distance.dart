import 'dart:math';

import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';

/// The mean radius of the earth.
const _earthRadiusKm = 6371.0;

/// The straight line between [a] and [b], not the road (haversine).
double distanceKm(GeoLocation a, GeoLocation b) {
  final sinLat = sin(_radians(b.lat - a.lat) / 2);
  final sinLng = sin(_radians(b.lng - a.lng) / 2);
  final h =
      sinLat * sinLat +
      cos(_radians(a.lat)) * cos(_radians(b.lat)) * sinLng * sinLng;
  return 2 * _earthRadiusKm * asin(sqrt(h));
}

/// The area of [areas] whose center is closest to [location], null when that
/// one is closed or [location] is far from it. The second closest is never
/// given instead (H4).
DeliveryArea? nearestArea(GeoLocation location, List<DeliveryArea> areas) {
  DeliveryArea? nearest;
  var shortest = double.infinity;
  for (final area in areas) {
    final distance = distanceKm(location, area.center);
    if (distance < shortest) {
      nearest = area;
      shortest = distance;
    }
  }
  if (nearest == null || !nearest.isOpen || isFar(location, nearest)) {
    return null;
  }
  return nearest;
}

/// Whether [location] is past the limit of [area]. Exactly at the limit is not
/// far (H5).
bool isFar(GeoLocation location, DeliveryArea area) =>
    distanceKm(location, area.center) > area.limitKm;

double _radians(double degrees) => degrees * pi / 180;
