import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/storage/local_storage.dart';
import 'package:hika_app/features/address/data/data_sources/delivery_place_local_data_source.dart';
import 'package:hika_app/features/address/data/repositories/delivery_place_repository_impl.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockPrefs extends Mock implements SharedPreferencesAsync {}

void main() {
  late _MockPrefs prefs;
  late Map<String, String> stored;
  late DeliveryPlaceRepositoryImpl repository;

  // The real storage over a map, so that what is saved is what is read back.
  setUp(() {
    prefs = _MockPrefs();
    stored = {};
    when(() => prefs.getString(any()))
        .thenAnswer((call) async => stored[call.positionalArguments[0]]);
    when(() => prefs.setString(any(), any())).thenAnswer((call) async {
      final [key as String, value as String] = call.positionalArguments;
      stored[key] = value;
    });
    when(() => prefs.remove(any())).thenAnswer((call) async {
      stored.remove(call.positionalArguments[0]);
    });
    repository = DeliveryPlaceRepositoryImpl(
      DeliveryPlaceLocalDataSource(LocalStorage(prefs)),
    );
  });

  group('DeliveryPlaceRepositoryImpl', () {
    group('load', () {
      test('should return NoPlace when nothing is stored', () async {
        // Act
        final result = await repository.load('u1');

        // Assert
        expect(result, const ApiSuccess<DeliveryPlace>(NoPlace()));
        verifyNever(() => prefs.remove(any()));
      });

      for (final (reason, value) in [
        ('the kind is unknown', '{"kind":"branch"}'),
        ('an id is missing', '{"kind":"address","areaId":"downtown"}'),
        ('the value is not a map', '"area"'),
        ('the value is not JSON', '{"kind":'),
      ]) {
        test('should remove it and return NoPlace when $reason', () async {
          // Arrange
          stored['place_u1'] = value;

          // Act
          final result = await repository.load('u1');

          // Assert
          expect(result, const ApiSuccess<DeliveryPlace>(NoPlace()));
          expect(stored, isEmpty);
        });
      }

      test(
        'should still return NoPlace when removing a bad place fails',
        () async {
          // Arrange
          stored['place_u1'] = '{"kind":"branch"}';
          when(() => prefs.remove('place_u1'))
              .thenThrow(Exception('disk error'));

          // Act
          final result = await repository.load('u1');

          // Assert
          expect(result, const ApiSuccess<DeliveryPlace>(NoPlace()));
        },
      );

      test('should return CacheFailure when the read fails', () async {
        // Arrange
        when(() => prefs.getString('place_u1'))
            .thenThrow(Exception('disk error'));

        // Act
        final result = await repository.load('u1');

        // Assert
        expect(result, const ApiFailure<DeliveryPlace>(CacheFailure()));
        verifyNever(() => prefs.remove(any()));
      });
    });

    group('save', () {
      for (final (reason, place) in <(String, DeliveryPlace)>[
        ('an area is saved', const AreaPlace('downtown')),
        (
          'an address is saved',
          const AddressPlace(addressId: 'a1', areaId: 'downtown'),
        ),
        ('no place is saved', const NoPlace()),
      ]) {
        test('should give the same place back when $reason', () async {
          // Arrange
          await repository.save('u1', const AreaPlace('old'));

          // Act
          final result = await repository.save('u1', place);

          // Assert
          expect(result, const ApiSuccess<void>(null));
          expect(await repository.load('u1'), ApiSuccess(place));
        });
      }

      test('should keep the place of each account when two save', () async {
        // Act
        await repository.save('u1', const AreaPlace('downtown'));
        await repository.save('u2', const AreaPlace('village'));

        // Assert
        expect(
          await repository.load('u1'),
          const ApiSuccess<DeliveryPlace>(AreaPlace('downtown')),
        );
        expect(
          await repository.load('u2'),
          const ApiSuccess<DeliveryPlace>(AreaPlace('village')),
        );
      });

      test('should return CacheFailure when the write fails', () async {
        // Arrange
        when(() => prefs.setString('place_u1', any()))
            .thenThrow(Exception('disk error'));

        // Act
        final result = await repository.save('u1', const AreaPlace('downtown'));

        // Assert
        expect(result, const ApiFailure<void>(CacheFailure()));
      });
    });
  });
}
