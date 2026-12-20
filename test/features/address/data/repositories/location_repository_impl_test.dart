import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/address/data/data_sources/location_data_source.dart';
import 'package:hika_app/features/address/data/repositories/location_repository_impl.dart';
import 'package:hika_app/features/address/domain/entities/location_reading.dart';
import 'package:mocktail/mocktail.dart';

class _MockLocationDataSource extends Mock implements LocationDataSource {}

void main() {
  late _MockLocationDataSource dataSource;
  late LocationRepositoryImpl repository;

  setUp(() {
    dataSource = _MockLocationDataSource();
    repository = LocationRepositoryImpl(dataSource);
  });

  group('LocationRepositoryImpl', () {
    group('locate', () {
      for (final ask in [true, false]) {
        test('should return the reading when ask is $ask', () async {
          // Arrange
          when(() => dataSource.locate(ask: ask))
              .thenAnswer((_) async => const LocationApproximate());

          // Act
          final result = await repository.locate(ask: ask);

          // Assert
          expect(
            result,
            const ApiSuccess<LocationReading>(LocationApproximate()),
          );
        });
      }

      for (final (reason, error) in [
        ('no good point came in time', TimeoutException(null)),
        ('the phone answers with an error', PlatformException(code: 'OTHER')),
      ]) {
        test('should return a failure when $reason', () async {
          // Arrange
          when(() => dataSource.locate(ask: true))
              .thenAnswer((_) async => throw error);

          // Act
          final result = await repository.locate(ask: true);

          // Assert
          expect(result, const ApiFailure<LocationReading>(ServerFailure()));
        });
      }
    });

    group('openSettings', () {
      for (final page in LocationSettingsPage.values) {
        test('should return success when the $page page opened', () async {
          // Arrange
          when(() => dataSource.openSettings(page))
              .thenAnswer((_) async => true);

          // Act
          final result = await repository.openSettings(page);

          // Assert
          expect(result, const ApiSuccess<void>(null));
        });
      }

      test('should return LaunchFailure when it did not open', () async {
        // Arrange
        when(() => dataSource.openSettings(LocationSettingsPage.app))
            .thenAnswer((_) async => false);

        // Act
        final result = await repository.openSettings(LocationSettingsPage.app);

        // Assert
        expect(result, const ApiFailure<void>(LaunchFailure()));
      });

      test('should return LaunchFailure when opening throws', () async {
        // Arrange
        when(() => dataSource.openSettings(LocationSettingsPage.service))
            .thenAnswer((_) async => throw PlatformException(code: 'OTHER'));

        // Act
        final result = await repository.openSettings(
          LocationSettingsPage.service,
        );

        // Assert
        expect(result, const ApiFailure<void>(LaunchFailure()));
      });
    });
  });
}
