import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/notifications/data/data_sources/notification_permission_data_source.dart';
import 'package:hika_app/features/notifications/data/repositories/notification_permission_repository_impl.dart';
import 'package:hika_app/features/notifications/domain/entities/notification_permission.dart';
import 'package:mocktail/mocktail.dart';

class _MockNotificationPermissionDataSource extends Mock
    implements NotificationPermissionDataSource {}

void main() {
  late _MockNotificationPermissionDataSource dataSource;
  late NotificationPermissionRepositoryImpl repository;

  setUp(() {
    dataSource = _MockNotificationPermissionDataSource();
    repository = NotificationPermissionRepositoryImpl(dataSource);
  });

  final failures = <(String, Exception, Failure)>[
    (
      'the package gives an unknown error',
      FirebaseException(plugin: 'firebase_messaging'),
      const ServerFailure(),
    ),
    (
      'the package gives a known error',
      FirebaseException(plugin: 'firebase_messaging', code: 'unavailable'),
      const NetworkFailure(),
    ),
    (
      'the package throws another exception',
      MissingPluginException(),
      const ServerFailure(),
    ),
  ];

  group('NotificationPermissionRepositoryImpl', () {
    group('status', () {
      test('should return the permission when it is read', () async {
        // Arrange
        when(() => dataSource.status())
            .thenAnswer((_) async => NotificationPermission.refused);

        // Act
        final result = await repository.status();

        // Assert
        expect(
          result,
          const ApiSuccess<NotificationPermission>(
            NotificationPermission.refused,
          ),
        );
      });

      for (final (reason, error, failure) in failures) {
        test('should return $failure when $reason', () async {
          // Arrange
          when(() => dataSource.status()).thenAnswer((_) async => throw error);

          // Act
          final result = await repository.status();

          // Assert
          expect(result, ApiFailure<NotificationPermission>(failure));
        });
      }
    });

    group('request', () {
      test('should return the answer when the dialog closes', () async {
        // Arrange
        when(() => dataSource.request())
            .thenAnswer((_) async => NotificationPermission.granted);

        // Act
        final result = await repository.request();

        // Assert
        expect(
          result,
          const ApiSuccess<NotificationPermission>(
            NotificationPermission.granted,
          ),
        );
      });

      for (final (reason, error, failure) in failures) {
        test('should return $failure when $reason', () async {
          // Arrange
          when(() => dataSource.request()).thenAnswer((_) async => throw error);

          // Act
          final result = await repository.request();

          // Assert
          expect(result, ApiFailure<NotificationPermission>(failure));
        });
      }
    });

    group('openSettings', () {
      test('should return success when the page opened', () async {
        // Arrange
        when(() => dataSource.openSettings()).thenAnswer((_) async => true);

        // Act
        final result = await repository.openSettings();

        // Assert
        expect(result, const ApiSuccess<void>(null));
      });

      test('should return LaunchFailure when it did not open', () async {
        // Arrange
        when(() => dataSource.openSettings()).thenAnswer((_) async => false);

        // Act
        final result = await repository.openSettings();

        // Assert
        expect(result, const ApiFailure<void>(LaunchFailure()));
      });

      test('should return LaunchFailure when opening throws', () async {
        // Arrange
        when(() => dataSource.openSettings())
            .thenAnswer((_) async => throw PlatformException(code: 'OTHER'));

        // Act
        final result = await repository.openSettings();

        // Assert
        expect(result, const ApiFailure<void>(LaunchFailure()));
      });
    });
  });
}
