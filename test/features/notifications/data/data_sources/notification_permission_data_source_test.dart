import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';
import 'package:hika_app/features/notifications/data/data_sources/notification_permission_data_source.dart';
import 'package:hika_app/features/notifications/domain/entities/notification_permission.dart';
import 'package:mocktail/mocktail.dart';

class _MockMessaging extends Mock implements FirebaseMessaging {}

class _MockGeolocator extends Mock implements GeolocatorPlatform {}

class _FakeSettings extends Fake implements NotificationSettings {
  _FakeSettings(this.authorizationStatus);

  @override
  final AuthorizationStatus authorizationStatus;
}

void main() {
  const cases = [
    (
      TargetPlatform.android,
      {
        AuthorizationStatus.authorized: NotificationPermission.granted,
        AuthorizationStatus.provisional: NotificationPermission.granted,
        AuthorizationStatus.notDetermined: NotificationPermission.notAsked,
        AuthorizationStatus.denied: NotificationPermission.refused,
        AuthorizationStatus.deniedPermanently: NotificationPermission.blocked,
      },
    ),
    (
      TargetPlatform.iOS,
      {
        AuthorizationStatus.authorized: NotificationPermission.granted,
        AuthorizationStatus.provisional: NotificationPermission.granted,
        AuthorizationStatus.notDetermined: NotificationPermission.notAsked,
        AuthorizationStatus.denied: NotificationPermission.blocked,
        AuthorizationStatus.deniedPermanently: NotificationPermission.blocked,
      },
    ),
  ];

  late _MockMessaging messaging;
  late _MockGeolocator geolocator;

  setUp(() {
    messaging = _MockMessaging();
    geolocator = _MockGeolocator();
  });

  NotificationPermissionDataSource on(TargetPlatform platform) =>
      NotificationPermissionDataSource(
        messaging,
        geolocator,
        platform: platform,
      );

  group('NotificationPermissionDataSource', () {
    group('status', () {
      for (final (platform, expected) in cases) {
        for (final MapEntry(key: status, value: permission)
            in expected.entries) {
          test('should be ${permission.name} when ${status.name} on '
              '${platform.name}', () async {
            // Arrange
            when(() => messaging.getNotificationSettings())
                .thenAnswer((_) async => _FakeSettings(status));

            // Act
            final result = await on(platform).status();

            // Assert
            expect(result, permission);
          });
        }
      }

      test('should not show the system dialog when read', () async {
        // Arrange
        when(() => messaging.getNotificationSettings()).thenAnswer(
          (_) async => _FakeSettings(AuthorizationStatus.notDetermined),
        );

        // Act
        await on(TargetPlatform.android).status();

        // Assert
        verifyNever(() => messaging.requestPermission());
      });

      test('should let the exception through when the package throws', () {
        // Arrange
        when(() => messaging.getNotificationSettings()).thenAnswer(
          (_) async => throw FirebaseException(plugin: 'firebase_messaging'),
        );

        // Act + Assert
        expect(
          on(TargetPlatform.android).status(),
          throwsA(isA<FirebaseException>()),
        );
      });
    });

    group('request', () {
      for (final (platform, expected) in cases) {
        for (final MapEntry(key: status, value: permission)
            in expected.entries) {
          test('should be ${permission.name} when the answer is '
              '${status.name} on ${platform.name}', () async {
            // Arrange
            when(() => messaging.requestPermission())
                .thenAnswer((_) async => _FakeSettings(status));

            // Act
            final result = await on(platform).request();

            // Assert
            expect(result, permission);
          });
        }
      }

      test('should let the exception through when the package throws', () {
        // Arrange
        when(() => messaging.requestPermission()).thenAnswer(
          (_) async => throw FirebaseException(plugin: 'firebase_messaging'),
        );

        // Act + Assert
        expect(
          on(TargetPlatform.android).request(),
          throwsA(isA<FirebaseException>()),
        );
      });
    });

    group('openSettings', () {
      for (final isOpen in [true, false]) {
        test(
          'should be $isOpen when the page of the app gives $isOpen',
          () async {
            // Arrange
            when(geolocator.openAppSettings).thenAnswer((_) async => isOpen);

            // Act
            final result = await on(TargetPlatform.android).openSettings();

            // Assert
            expect(result, isOpen);
          },
        );
      }
    });
  });
}
