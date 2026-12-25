import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';

import '../../domain/entities/notification_permission.dart';

/// Reads and asks for the notification permission of the phone. Every
/// exception passes through untouched: the repository maps it.
class NotificationPermissionDataSource {
  const NotificationPermissionDataSource(
    this._messaging,
    this._geolocator, {
    required this.platform,
  });

  final FirebaseMessaging _messaging;
  final GeolocatorPlatform _geolocator;
  final TargetPlatform platform;

  /// Never shows the system dialog.
  Future<NotificationPermission> status() async =>
      _toPermission(await _messaging.getNotificationSettings());

  /// Shows the system dialog and gives the permission after the answer.
  Future<NotificationPermission> request() async =>
      _toPermission(await _messaging.requestPermission());

  /// Opens the page of the app in the phone settings. `false` when it did not
  /// open. The page is not about the location: the package only opens it.
  Future<bool> openSettings() => _geolocator.openAppSettings();

  NotificationPermission _toPermission(NotificationSettings settings) =>
      switch (settings.authorizationStatus) {
        AuthorizationStatus.authorized ||
        AuthorizationStatus.provisional => NotificationPermission.granted,
        AuthorizationStatus.notDetermined => NotificationPermission.notAsked,
        // iOS asks only once, and has no `deniedPermanently`.
        AuthorizationStatus.denied =>
          platform == TargetPlatform.iOS
              ? NotificationPermission.blocked
              : NotificationPermission.refused,
        AuthorizationStatus.deniedPermanently => NotificationPermission.blocked,
      };
}
