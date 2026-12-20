import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator_android/geolocator_android.dart'
    show AndroidSettings;
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';
import 'package:hika_app/features/address/data/data_sources/location_data_source.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/domain/entities/location_reading.dart';
import 'package:mocktail/mocktail.dart';

class _MockGeolocator extends Mock implements GeolocatorPlatform {}

void main() {
  final now = DateTime.utc(2026, 12, 20, 12);
  const found = LocationFound(GeoLocation(lat: 30, lng: 31));

  late _MockGeolocator geolocator;
  late StreamController<Position> positions;

  setUp(() {
    geolocator = _MockGeolocator();
    // Without onCancel, cancelling ends outside the fake time of fake_async.
    positions = StreamController<Position>(onCancel: () async {});
    when(geolocator.isLocationServiceEnabled).thenAnswer((_) async => true);
    when(geolocator.checkPermission)
        .thenAnswer((_) async => LocationPermission.whileInUse);
    when(geolocator.getLocationAccuracy)
        .thenAnswer((_) async => LocationAccuracyStatus.precise);
    when(
      () => geolocator.getPositionStream(
        locationSettings: any(named: 'locationSettings'),
      ),
    ).thenAnswer((_) => positions.stream);
  });

  LocationDataSource on(TargetPlatform platform) =>
      LocationDataSource(geolocator, platform: platform, clock: () => now);

  Position point({
    double accuracy = 40,
    double lat = 30,
    bool hasAccuracy = true,
    Duration age = Duration.zero,
  }) => Position(
    latitude: lat,
    longitude: 31,
    timestamp: now.subtract(age),
    accuracy: accuracy,
    hasAccuracy: hasAccuracy,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
  );

  void givenService(List<bool> answers) {
    final left = [...answers];
    when(geolocator.isLocationServiceEnabled)
        .thenAnswer((_) async => left.removeAt(0));
  }

  void givenPermission(LocationPermission permission) =>
      when(geolocator.checkPermission).thenAnswer((_) async => permission);

  void verifyNeverRead() => verifyNever(
    () => geolocator.getPositionStream(
      locationSettings: any(named: 'locationSettings'),
    ),
  );

  LocationSettings usedSettings() =>
      verify(
            () => geolocator.getPositionStream(
              locationSettings: captureAny(named: 'locationSettings'),
            ),
          ).captured.single
          as LocationSettings;

  /// Starts a read and keeps how it ends in the returned list.
  List<Object?> startRead(
    FakeAsync async, {
    TargetPlatform platform = TargetPlatform.android,
    bool ask = true,
  }) {
    final ends = <Object?>[];
    on(platform)
        .locate(ask: ask)
        .then(ends.add, onError: (Object error) => ends.add(error));
    async.flushMicrotasks();
    return ends;
  }

  group('LocationDataSource', () {
    group('locate, the service', () {
      test(
        'should return service off and ask nothing when it is off on iOS',
        () async {
          // Arrange
          givenService([false]);

          // Act
          final reading = await on(TargetPlatform.iOS).locate(ask: true);

          // Assert
          expect(reading, const LocationServiceOff());
          verifyNever(geolocator.checkPermission);
          verifyNeverRead();
        },
      );

      test('should read on when it is off on Android', () async {
        // Arrange
        givenService([false]);
        positions.add(point());

        // Act
        final reading = await on(TargetPlatform.android).locate(ask: true);

        // Assert
        expect(reading, found);
      });

      test(
        'should return service off and not read when it is off on Android and '
        'it cannot ask',
        () async {
          // Arrange
          givenService([false]);

          // Act
          final reading = await on(TargetPlatform.android).locate(ask: false);

          // Assert
          expect(reading, const LocationServiceOff());
          verifyNeverRead();
        },
      );

      test('should take it as off when the check throws', () async {
        // Arrange
        when(geolocator.isLocationServiceEnabled).thenAnswer(
          (_) async => throw const LocationServiceDisabledException(),
        );

        // Act
        final reading = await on(TargetPlatform.iOS).locate(ask: true);

        // Assert
        expect(reading, const LocationServiceOff());
      });
    });

    group('locate, the permission', () {
      test(
        'should return denied with no alert when denied without ask',
        () async {
          // Arrange
          givenPermission(LocationPermission.denied);

          // Act
          final reading = await on(TargetPlatform.android).locate(ask: false);

          // Assert
          expect(reading, const LocationDenied());
          verifyNever(geolocator.requestPermission);
          verifyNeverRead();
        },
      );

      test(
        'should return denied for good with no alert when it is so already',
        () async {
          // Arrange
          givenPermission(LocationPermission.deniedForever);

          // Act
          final reading = await on(TargetPlatform.iOS).locate(ask: true);

          // Assert
          expect(reading, const LocationDeniedForever());
          verifyNever(geolocator.requestPermission);
        },
      );

      for (final (answer, expected) in [
        (LocationPermission.denied, const LocationDenied()),
        (LocationPermission.deniedForever, const LocationDeniedForever()),
        (LocationPermission.whileInUse, found),
        (LocationPermission.always, found),
      ]) {
        test('should return $expected when the alert says $answer', () async {
          // Arrange
          givenPermission(LocationPermission.denied);
          when(geolocator.requestPermission).thenAnswer((_) async => answer);
          positions.add(point());

          // Act
          final reading = await on(TargetPlatform.android).locate(ask: true);

          // Assert
          expect(reading, expected);
          verify(geolocator.requestPermission).called(1);
        });
      }

      test(
        'should check once more after 2 minutes when the alert never answers',
        () {
          fakeAsync((async) {
            // Arrange
            givenPermission(LocationPermission.denied);
            when(geolocator.requestPermission)
                .thenAnswer((_) => Completer<LocationPermission>().future);

            // Act
            final ends = startRead(async);
            async.elapse(const Duration(seconds: 119));
            final endsBefore = [...ends];
            async.elapse(const Duration(seconds: 1));

            // Assert
            expect(endsBefore, isEmpty);
            expect(ends, [const LocationDenied()]);
            verify(geolocator.checkPermission).called(2);
          });
        },
      );

      test('should read when allowed though the alert never answered', () {
        fakeAsync((async) {
          // Arrange
          final checks = [
            LocationPermission.denied,
            LocationPermission.whileInUse,
          ];
          when(geolocator.checkPermission)
              .thenAnswer((_) async => checks.removeAt(0));
          when(geolocator.requestPermission)
              .thenAnswer((_) => Completer<LocationPermission>().future);
          positions.add(point());

          // Act
          final ends = startRead(async);
          async.elapse(const Duration(minutes: 2));

          // Assert
          expect(ends, [found]);
        });
      });
    });

    group('locate, the accuracy choice', () {
      test(
        'should return approximate and not read when only that is allowed',
        () async {
          // Arrange
          when(geolocator.getLocationAccuracy)
              .thenAnswer((_) async => LocationAccuracyStatus.reduced);

          // Act
          final reading = await on(TargetPlatform.android).locate(ask: true);

          // Assert
          expect(reading, const LocationApproximate());
          verifyNeverRead();
        },
      );

      test(
        'should return denied when the permission is gone by then',
        () async {
          // Arrange
          when(geolocator.getLocationAccuracy).thenAnswer(
            (_) async => throw PlatformException(code: 'PERMISSION_DENIED'),
          );

          // Act
          final reading = await on(TargetPlatform.android).locate(ask: true);

          // Assert
          expect(reading, const LocationDenied());
        },
      );

      test('should pass any other platform error through', () {
        // Arrange
        when(geolocator.getLocationAccuracy)
            .thenAnswer((_) async => throw PlatformException(code: 'OTHER'));

        // Act
        final reading = on(TargetPlatform.android).locate(ask: true);

        // Assert
        expect(reading, throwsA(isA<PlatformException>()));
      });
    });

    group('locate, the point', () {
      test('should ask Android for the best point every second', () async {
        // Arrange
        positions.add(point());

        // Act
        await on(TargetPlatform.android).locate(ask: true);

        // Assert
        final settings = usedSettings() as AndroidSettings;
        expect(settings.accuracy, LocationAccuracy.best);
        expect(settings.intervalDuration, const Duration(seconds: 1));
        expect(settings.foregroundNotificationConfig, isNull);
      });

      test('should ask iOS for the best point, nothing more', () async {
        // Arrange
        positions.add(point());

        // Act
        await on(TargetPlatform.iOS).locate(ask: true);

        // Assert
        expect(usedSettings().toJson(), {
          'accuracy': LocationAccuracy.best.index,
          'distanceFilter': 0,
        });
      });

      test('should wait for the good point when the first is rough', () async {
        // Arrange
        positions
          ..add(point(accuracy: 500, lat: 29))
          ..add(point());

        // Act
        final reading = await on(TargetPlatform.android).locate(ask: true);

        // Assert
        expect(reading, found);
        expect(positions.hasListener, isFalse);
      });

      test('should take a point of exactly 100 m', () async {
        // Arrange
        positions.add(point(accuracy: 100));

        // Act
        final reading = await on(TargetPlatform.android).locate(ask: true);

        // Assert
        expect(reading, found);
      });

      for (final (reason, platform, bad) in [
        ('of 101 m', TargetPlatform.android, point(accuracy: 101)),
        (
          'with no accuracy',
          TargetPlatform.android,
          point(accuracy: 0, hasAccuracy: false),
        ),
        ('iOS marks as not valid', TargetPlatform.iOS, point(accuracy: -1)),
        (
          'older than a minute on iOS',
          TargetPlatform.iOS,
          point(age: const Duration(seconds: 61)),
        ),
      ]) {
        test('should skip a point $reason', () {
          fakeAsync((async) {
            // Arrange
            positions.add(bad);

            // Act
            final ends = startRead(async, platform: platform);

            // Assert
            expect(ends, isEmpty);
            expect(positions.hasListener, isTrue);
          });
        });
      }

      test('should take a point of one minute on iOS', () async {
        // Arrange
        positions.add(point(age: const Duration(minutes: 1)));

        // Act
        final reading = await on(TargetPlatform.iOS).locate(ask: true);

        // Assert
        expect(reading, found);
      });

      test('should take a point with any time on Android', () async {
        // Arrange
        positions.add(point(age: const Duration(days: 400)));

        // Act
        final reading = await on(TargetPlatform.android).locate(ask: true);

        // Assert
        expect(reading, found);
      });

      test('should throw when the stream closes with no good point', () {
        // Arrange
        positions.close();

        // Act
        final reading = on(TargetPlatform.android).locate(ask: true);

        // Assert
        expect(reading, throwsA(isA<TimeoutException>()));
      });
    });

    group('locate, the limit', () {
      for (final (isServiceOn, seconds) in [(true, 15), (false, 60)]) {
        test(
          'should stop reading at $seconds s when only rough points come and '
          'the service was ${isServiceOn ? 'on' : 'off'}',
          () {
            fakeAsync((async) {
              // Arrange
              givenService([isServiceOn]);
              final rough = Timer.periodic(
                const Duration(seconds: 1),
                (_) => positions.add(point(accuracy: 500)),
              );

              // Act
              final ends = startRead(async);
              async.elapse(Duration(seconds: seconds - 1));
              final endsBefore = [...ends];
              async.elapse(const Duration(seconds: 1));
              rough.cancel();

              // Assert
              expect(endsBefore, isEmpty);
              expect(ends, [isA<TimeoutException>()]);
              expect(positions.hasListener, isFalse);
            });
          },
        );
      }
    });

    group('locate, an error while reading', () {
      test('should return service off when the service is off', () async {
        // Arrange
        givenService([false, false]);
        positions.addError(const LocationServiceDisabledException());

        // Act
        final reading = await on(TargetPlatform.android).locate(ask: true);

        // Assert
        expect(reading, const LocationServiceOff());
        expect(positions.hasListener, isFalse);
      });

      test(
        'should throw when only the better accuracy window was refused',
        () async {
          // Arrange
          givenService([true, true]);
          positions.addError(const LocationServiceDisabledException());

          // Act
          final reading = on(TargetPlatform.android).locate(ask: true);

          // Assert
          await expectLater(
            reading,
            throwsA(isA<LocationServiceDisabledException>()),
          );
          expect(positions.hasListener, isFalse);
        },
      );

      test('should return denied when the permission is taken away', () async {
        // Arrange
        positions
          ..add(point(accuracy: 500))
          ..addError(const PermissionDeniedException(null));

        // Act
        final reading = await on(TargetPlatform.android).locate(ask: true);

        // Assert
        expect(reading, const LocationDenied());
        expect(positions.hasListener, isFalse);
      });

      test(
        'should return service off when iOS stops after it went off',
        () async {
          // Arrange
          givenService([true, false]);
          positions.addError(const PositionUpdateException(null));

          // Act
          final reading = await on(TargetPlatform.iOS).locate(ask: true);

          // Assert
          expect(reading, const LocationServiceOff());
        },
      );

      test(
        'should return denied with no alert when iOS stops after that',
        () async {
          // Arrange
          final checks = [
            LocationPermission.whileInUse,
            LocationPermission.denied,
          ];
          when(geolocator.checkPermission)
              .thenAnswer((_) async => checks.removeAt(0));
          positions.addError(const PositionUpdateException(null));

          // Act
          final reading = await on(TargetPlatform.iOS).locate(ask: true);

          // Assert
          expect(reading, const LocationDenied());
          verifyNever(geolocator.requestPermission);
        },
      );

      test('should throw when iOS stops for another reason', () async {
        // Arrange
        positions.addError(const PositionUpdateException(null));

        // Act
        final reading = on(TargetPlatform.iOS).locate(ask: true);

        // Assert
        await expectLater(reading, throwsA(isA<PositionUpdateException>()));
        expect(positions.hasListener, isFalse);
      });
    });

    group('openSettings', () {
      setUp(() {
        when(geolocator.openAppSettings).thenAnswer((_) async => true);
        when(geolocator.openLocationSettings).thenAnswer((_) async => false);
      });

      test('should open the permissions of the app when asked', () async {
        // Act
        final isOpen = await on(TargetPlatform.android)
            .openSettings(LocationSettingsPage.app);

        // Assert
        expect(isOpen, isTrue);
        verifyNever(geolocator.openLocationSettings);
      });

      test('should open the location service page when asked', () async {
        // Act
        final isOpen = await on(TargetPlatform.android)
            .openSettings(LocationSettingsPage.service);

        // Assert
        expect(isOpen, isFalse);
        verifyNever(geolocator.openAppSettings);
      });
    });
  });
}
