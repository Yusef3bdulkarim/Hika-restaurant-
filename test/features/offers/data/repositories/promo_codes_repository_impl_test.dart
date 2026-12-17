import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/offers/data/data_sources/promo_codes_remote_data_source.dart';
import 'package:hika_app/features/offers/data/repositories/promo_codes_repository_impl.dart';
import 'package:hika_app/features/offers/domain/entities/promo_code.dart';
import 'package:mocktail/mocktail.dart';

class _MockPromoCodesRemoteDataSource extends Mock
    implements PromoCodesRemoteDataSource {}

final _endsAt = DateTime(2026, 12, 31);

final PromoCodeDoc _goodDoc = (
  id: 'HIKA20',
  data: {'type': 'percent', 'value': 20, 'endsAt': _endsAt},
);

final _goodCode = PromoCode(
  code: 'HIKA20',
  value: const PercentOff(20),
  endsAt: _endsAt,
);

PromoCodesRaw _raw(List<PromoCodeDoc> codes, {bool fromCache = false}) =>
    (codes: codes, fromCache: fromCache);

void main() {
  late _MockPromoCodesRemoteDataSource dataSource;
  late List<StreamController<PromoCodesRaw>> sources;
  late PromoCodesRepositoryImpl repository;

  setUp(() {
    dataSource = _MockPromoCodesRemoteDataSource();
    sources = [];
    when(() => dataSource.watchCodes()).thenAnswer((_) {
      final source = StreamController<PromoCodesRaw>();
      sources.add(source);
      return source.stream;
    });
    repository = PromoCodesRepositoryImpl(dataSource);
  });

  Future<List<ApiResult<List<PromoCode>>>> collect() async {
    final values = <ApiResult<List<PromoCode>>>[];
    final subscription = repository.watchCodes().listen(values.add);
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

      verify(() => dataSource.watchCodes()).called(1);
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
        const ApiFailure<List<PromoCode>>(ServerFailure()),
        ApiSuccess([_goodCode]),
      ]);
    });
  });

  group('watchCodes', () {
    test('should emit nothing when startSync was not called', () async {
      final values = await collect();

      expect(values, isEmpty);
      verifyNever(() => dataSource.watchCodes());
    });

    test('should emit the codes when the source emits', () async {
      final values = await collect();
      repository.startSync();

      sources.single.add(_raw([_goodDoc]));
      await pumpEventQueue();

      expect(values, [
        ApiSuccess([_goodCode]),
      ]);
    });

    test('should emit the saved codes when they are from cache', () async {
      final values = await collect();
      repository.startSync();

      sources.single.add(_raw([_goodDoc], fromCache: true));
      await pumpEventQueue();

      expect(values, [
        ApiSuccess([_goodCode]),
      ]);
    });

    final badDocs = <(String, PromoCodeDoc)>[
      (
        'a value is out of range',
        (id: 'BAD', data: {..._goodDoc.data, 'value': 100}),
      ),
      (
        'a required field is missing',
        (id: 'BAD', data: {..._goodDoc.data}..remove('endsAt')),
      ),
    ];
    for (final (reason, badDoc) in badDocs) {
      test('should leave only that doc out when $reason', () async {
        final values = await collect();
        repository.startSync();

        sources.single.add(_raw([badDoc, _goodDoc]));
        await pumpEventQueue();

        expect(values, [
          ApiSuccess([_goodCode]),
        ]);
      });
    }

    test(
      'should emit NetworkFailure when there are no codes and it is from cache',
      () async {
        final values = await collect();
        repository.startSync();

        sources.single.add(_raw([], fromCache: true));
        await pumpEventQueue();

        expect(values, [const ApiFailure<List<PromoCode>>(NetworkFailure())]);
      },
    );

    test(
      'should emit an empty list when there are no codes and it is from server',
      () async {
        final values = await collect();
        repository.startSync();

        sources.single.add(_raw([]));
        await pumpEventQueue();

        expect(values, [const ApiSuccess<List<PromoCode>>([])]);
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
          const ApiFailure<List<PromoCode>>(PermissionFailure()),
        ]);
      },
    );

    test('should not emit again when the codes are unchanged', () async {
      final values = await collect();
      repository.startSync();

      sources.single
        ..add(_raw([_goodDoc], fromCache: true))
        ..add(_raw([_goodDoc]));
      await pumpEventQueue();

      expect(values, [
        ApiSuccess([_goodCode]),
      ]);
    });
  });
}
