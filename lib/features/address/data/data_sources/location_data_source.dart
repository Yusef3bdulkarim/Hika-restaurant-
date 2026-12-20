import 'dart:async';

import 'package:flutter/services.dart';
import 'package:geolocator_android/geolocator_android.dart'
    show AndroidSettings;
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';

import '../../domain/entities/geo_location.dart';
import '../../domain/entities/location_reading.dart';

/// Reads the phone's location. Every answer the customer can act on is a
/// [LocationReading]. Any other exception passes through untouched: the
/// repository maps it.
class LocationDataSource {
  const LocationDataSource(
    this._geolocator, {
    required this.platform,
    this.clock = DateTime.now,
  });

  final GeolocatorPlatform _geolocator;
  final TargetPlatform platform;
  final DateTime Function() clock;

  static const _maxAccuracyMeters = 100;
  static const _maxAge = Duration(minutes: 1);
  static const _limit = Duration(seconds: 15);

  /// Leaves time for the «turn on» window that Android shows.
  static const _serviceOffLimit = Duration(seconds: 60);

  static const _askLimit = Duration(minutes: 2);

  /// With [ask] the system permission alert and Android's «turn on» window can
  /// show. Throws `TimeoutException` when no good point comes in time.
  Future<LocationReading> locate({required bool ask}) async {
    final isServiceOn = await _isServiceOn();
    // Android goes on when it can ask: the package offers to turn it on.
    if (!isServiceOn && (!ask || platform == TargetPlatform.iOS)) {
      return const LocationServiceOff();
    }

    final refusal = await _refusal(ask: ask);
    if (refusal != null) return refusal;

    try {
      final accuracy = await _geolocator.getLocationAccuracy();
      if (accuracy == LocationAccuracyStatus.reduced) {
        return const LocationApproximate();
      }
      return LocationFound(
        await _firstGoodPoint(isServiceOn ? _limit : _serviceOffLimit),
      );
    } on PermissionDeniedException {
      return const LocationDenied();
    } on PlatformException catch (e) {
      // `getLocationAccuracy` does not turn this code into the exception above.
      if (e.code == 'PERMISSION_DENIED') return const LocationDenied();
      rethrow;
    } on LocationServiceDisabledException {
      // Also thrown when the customer refuses Google's «better accuracy»
      // window, with the service on.
      if (await _isServiceOn()) rethrow;
      return const LocationServiceOff();
    } on PositionUpdateException {
      // iOS throws this one whatever was taken away while reading.
      if (!await _isServiceOn()) return const LocationServiceOff();
      final refusalNow = await _refusal(ask: false);
      if (refusalNow == null) rethrow;
      return refusalNow;
    }
  }

  /// Opens [page] of the phone settings. `false` when it did not open.
  Future<bool> openSettings(LocationSettingsPage page) => switch (page) {
    LocationSettingsPage.app => _geolocator.openAppSettings(),
    LocationSettingsPage.service => _geolocator.openLocationSettings(),
  };

  /// Android throws, in place of `false`, when it cannot tell.
  Future<bool> _isServiceOn() async {
    try {
      return await _geolocator.isLocationServiceEnabled();
    } on Exception {
      return false;
    }
  }

  /// Null when the app is allowed to read the location.
  Future<LocationReading?> _refusal({required bool ask}) async {
    var permission = await _geolocator.checkPermission();
    if (ask && permission == LocationPermission.denied) {
      // Android never answers when its alert is cut off.
      permission = await _geolocator.requestPermission().timeout(
        _askLimit,
        onTimeout: _geolocator.checkPermission,
      );
    }
    return switch (permission) {
      LocationPermission.whileInUse || LocationPermission.always => null,
      LocationPermission.deniedForever => const LocationDeniedForever(),
      LocationPermission.denied ||
      LocationPermission.unableToDetermine => const LocationDenied(),
    };
  }

  Future<GeoLocation> _firstGoodPoint(Duration limit) async {
    final goodPoints = _geolocator
        .getPositionStream(locationSettings: _settings)
        .where(_isGood)
        .timeout(limit);
    // Leaving the loop, with a point or an error, cancels the stream.
    await for (final point in goodPoints) {
      return GeoLocation(lat: point.latitude, lng: point.longitude);
    }
    throw TimeoutException('The position stream closed');
  }

  /// On Android the interval is also the greatest age of the first point.
  LocationSettings get _settings => platform == TargetPlatform.android
      ? AndroidSettings(intervalDuration: const Duration(seconds: 1))
      : const LocationSettings();

  bool _isGood(Position point) {
    // iOS marks a point that is not valid with a negative accuracy.
    final isPrecise =
        point.hasAccuracy &&
        point.accuracy >= 0 &&
        point.accuracy <= _maxAccuracyMeters;
    if (platform != TargetPlatform.iOS) return isPrecise;
    // iOS can start with an old saved point. Not checked on Android, where a
    // wrong phone clock would refuse every point.
    return isPrecise && clock().difference(point.timestamp) <= _maxAge;
  }
}
