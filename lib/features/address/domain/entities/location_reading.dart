import 'package:equatable/equatable.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';

/// What the phone answers when the app asks where it is.
sealed class LocationReading extends Equatable {
  const LocationReading();
}

final class LocationFound extends LocationReading {
  const LocationFound(this.location);

  final GeoLocation location;

  @override
  List<Object?> get props => [location];
}

/// The customer allows only an approximate location, too rough to deliver to.
final class LocationApproximate extends LocationReading {
  const LocationApproximate();

  @override
  List<Object?> get props => [];
}

/// The location service of the whole phone is off.
final class LocationServiceOff extends LocationReading {
  const LocationServiceOff();

  @override
  List<Object?> get props => [];
}

/// Not allowed, but the app can ask again.
final class LocationDenied extends LocationReading {
  const LocationDenied();

  @override
  List<Object?> get props => [];
}

/// Not allowed, and only the phone settings can change it.
final class LocationDeniedForever extends LocationReading {
  const LocationDeniedForever();

  @override
  List<Object?> get props => [];
}

/// A page of the phone settings: the permissions of the [app], or the location
/// [service] of the phone.
enum LocationSettingsPage { app, service }
