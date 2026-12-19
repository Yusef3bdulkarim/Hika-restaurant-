import 'package:equatable/equatable.dart';

/// A point on the map, in degrees.
final class GeoLocation extends Equatable {
  const GeoLocation({required this.lat, required this.lng});

  final double lat;
  final double lng;

  @override
  List<Object?> get props => [lat, lng];
}
