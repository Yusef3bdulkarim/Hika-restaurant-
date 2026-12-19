import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/address/data/data_sources/delivery_areas_remote_data_source.dart';
import 'package:hika_app/features/address/data/repositories/delivery_areas_repository_impl.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:mocktail/mocktail.dart';

class _MockDeliveryAreasRemoteDataSource extends Mock
    implements DeliveryAreasRemoteDataSource {}

final DeliveryAreaDoc _goodDoc = (
  id: 'downtown',
  data: {
    'name': 'وسط البلد',
    'group': 'city',
    'fee': 25,
    'minutes': 30,
    'minOrder': 100,
    'open': true,
    'center': {'lat': 30.5, 'lng': 31.2},
  },
);

const _goodArea = DeliveryArea(
  id: 'downtown',
  name: 'وسط البلد',
  group: AreaGroup.city,
  fee: FixedFee(amount: 25, minutes: 30),
  minOrder: 100,
  isOpen: true,
  center: GeoLocation(lat: 30.5, lng: 31.2),
  limitKm: 1,
);

DeliveryAreasRaw _raw(List<DeliveryAreaDoc> areas, {bool fromCache = false}) =>
    (areas: areas, fromCache: fromCache);

void main() {
  late _MockDeliveryAreasRemoteDataSource dataSource;
  late List<StreamController<DeliveryAreasRaw>> sources;
  late DeliveryAreasRepositoryImpl repository;

  setUp(() {
    dataSource = _MockDeliveryAreasRemoteDataSource();
    sources = [];
    when(() => dataSource.watchAreas()).thenAnswer((_) {
      final source = StreamController<DeliveryAreasRaw>();
      sources.add(source);
      return source.stream;
    });
    repository = DeliveryAreasRepositoryImpl(dataSource);
  });

  Future<List<ApiResult<List<DeliveryArea>>>> collect() async {
    final values = <ApiResult<List<DeliveryArea>>>[];
    final subscription = repository.watchAreas().listen(values.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();
    return values;
  }

  group('startSync', () {
    test('should listen once when called twice', () async {
      repository
        ..startSync()
        ..startSync();
      await pumpEventQueue();

      verify(() => dataSource.watchAreas()).called(1);
    });

    test('should listen again when called after a stream error', () async {
      final values = await collect();
      repository.startSync();
      sources.single.addError(Exception('boom'));
      await pumpEventQueue();

      repository.startSync();
      sources[1].add(_raw([_goodDoc]));
      await pumpEventQueue();

      expect(values, [
        const ApiFailure<List<DeliveryArea>>(ServerFailure()),
        const ApiSuccess([_goodArea]),
      ]);
    });
  });

  group('watchAreas', () {
    test('should emit nothing when startSync was not called', () async {
      final values = await collect();

      expect(values, isEmpty);
      verifyNever(() => dataSource.watchAreas());
    });

    test('should emit the areas when the source emits', () async {
      final values = await collect();
      repository.startSync();

      sources.single.add(_raw([_goodDoc]));
      await pumpEventQueue();

      expect(values, [
        const ApiSuccess([_goodArea]),
      ]);
    });

    test('should emit the saved areas when they are from cache', () async {
      final values = await collect();
      repository.startSync();

      sources.single.add(_raw([_goodDoc], fromCache: true));
      await pumpEventQueue();

      expect(values, [
        const ApiSuccess([_goodArea]),
      ]);
    });

    final badDocs = <(String, DeliveryAreaDoc)>[
      (
        'a value is out of range',
        (id: 'bad', data: {..._goodDoc.data, 'fee': 0}),
      ),
      (
        'a required field is missing',
        (id: 'bad', data: {..._goodDoc.data}..remove('fee')),
      ),
    ];
    for (final (reason, badDoc) in badDocs) {
      test('should leave only that doc out when $reason', () async {
        final values = await collect();
        repository.startSync();

        sources.single.add(_raw([badDoc, _goodDoc]));
        await pumpEventQueue();

        expect(values, [
          const ApiSuccess([_goodArea]),
        ]);
      });
    }

    test(
      'should emit NetworkFailure when there are no areas and it is from cache',
      () async {
        final values = await collect();
        repository.startSync();

        sources.single.add(_raw([], fromCache: true));
        await pumpEventQueue();

        expect(values, [
          const ApiFailure<List<DeliveryArea>>(NetworkFailure()),
        ]);
      },
    );

    test(
      'should emit an empty list when there are no areas and it is from server',
      () async {
        final values = await collect();
        repository.startSync();

        sources.single.add(_raw([]));
        await pumpEventQueue();

        expect(values, [const ApiSuccess<List<DeliveryArea>>([])]);
      },
    );

    test(
      'should emit the mapped failure when a Firebase error arrives',
      () async {
        final values = await collect();
        repository.startSync();

        sources.single.addError(
          FirebaseException(
            plugin: 'cloud_firestore',
            code: 'permission-denied',
          ),
        );
        await pumpEventQueue();

        expect(values, [
          const ApiFailure<List<DeliveryArea>>(PermissionFailure()),
        ]);
      },
    );

    test('should not emit again when the areas are unchanged', () async {
      final values = await collect();
      repository.startSync();

      sources.single
        ..add(_raw([_goodDoc], fromCache: true))
        ..add(_raw([_goodDoc]));
      await pumpEventQueue();

      expect(values, [
        const ApiSuccess([_goodArea]),
      ]);
    });
  });
}
