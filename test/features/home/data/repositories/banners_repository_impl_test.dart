import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/home/data/data_sources/banners_remote_data_source.dart';
import 'package:hika_app/features/home/data/repositories/banners_repository_impl.dart';
import 'package:hika_app/features/home/domain/entities/home_banner.dart';
import 'package:mocktail/mocktail.dart';

class _MockBannersRemoteDataSource extends Mock
    implements BannersRemoteDataSource {}

BannerDoc _doc(String id, {int order = 1}) => (
  id: id,
  data: {
    'title': 'عروض الأسبوع',
    'target': {'type': 'offers'},
    'order': order,
  },
);

HomeBanner _banner(String id) => HomeBanner(
  id: id,
  title: 'عروض الأسبوع',
  target: const OffersBannerTarget(),
);

BannersRaw _raw(List<BannerDoc> banners, {bool fromCache = false}) =>
    (banners: banners, fromCache: fromCache);

void main() {
  late _MockBannersRemoteDataSource dataSource;
  late List<StreamController<BannersRaw>> sources;
  late BannersRepositoryImpl repository;

  setUp(() {
    dataSource = _MockBannersRemoteDataSource();
    sources = [];
    when(() => dataSource.watchBanners()).thenAnswer((_) {
      final source = StreamController<BannersRaw>();
      sources.add(source);
      return source.stream;
    });
    repository = BannersRepositoryImpl(dataSource);
  });

  Future<List<ApiResult<List<HomeBanner>>>> collect() async {
    final values = <ApiResult<List<HomeBanner>>>[];
    final subscription = repository.watchBanners().listen(values.add);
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

      verify(() => dataSource.watchBanners()).called(1);
    });

    test('should listen again when called after a stream error', () async {
      final values = await collect();
      repository.startSync();
      sources.single.addError(Exception('boom'));
      await pumpEventQueue();

      repository.startSync();
      sources[1].add(_raw([_doc('a')]));
      await pumpEventQueue();

      expect(values, [
        const ApiFailure<List<HomeBanner>>(ServerFailure()),
        ApiSuccess([_banner('a')]),
      ]);
    });
  });

  group('watchBanners', () {
    Future<List<ApiResult<List<HomeBanner>>>> resultsOf(BannersRaw raw) async {
      final values = await collect();
      repository.startSync();
      sources.single.add(raw);
      await pumpEventQueue();
      return values;
    }

    test('should emit nothing when startSync was not called', () async {
      final values = await collect();

      expect(values, isEmpty);
      verifyNever(() => dataSource.watchBanners());
    });

    test('should sort the banners by order when the source emits', () async {
      final values = await resultsOf(
        _raw([_doc('a', order: 10), _doc('b', order: 2)]),
      );

      expect(values, [
        ApiSuccess([_banner('b'), _banner('a')]),
      ]);
    });

    test('should sort the banners by id when the order is the same', () async {
      final values = await resultsOf(_raw([_doc('b'), _doc('a')]));

      expect(values, [
        ApiSuccess([_banner('a'), _banner('b')]),
      ]);
    });

    test('should emit the saved banners when they are from cache', () async {
      final values = await resultsOf(_raw([_doc('a')], fromCache: true));

      expect(values, [
        ApiSuccess([_banner('a')]),
      ]);
    });

    final badDocs = <(String, BannerDoc)>[
      ('a value is bad', (id: 'bad', data: {..._doc('bad').data, 'title': ''})),
      (
        'a required field is missing',
        (id: 'bad', data: {..._doc('bad').data}..remove('target')),
      ),
    ];
    for (final (reason, badDoc) in badDocs) {
      test('should leave only that doc out when $reason', () async {
        final values = await resultsOf(_raw([badDoc, _doc('a')]));

        expect(values, [
          ApiSuccess([_banner('a')]),
        ]);
      });
    }

    test('should emit NetworkFailure when there are no banners and it is from '
        'cache', () async {
      final values = await resultsOf(_raw([], fromCache: true));

      expect(values, [const ApiFailure<List<HomeBanner>>(NetworkFailure())]);
    });

    test('should emit an empty list when there are no banners and it is from '
        'server', () async {
      final values = await resultsOf(_raw([]));

      expect(values, [const ApiSuccess<List<HomeBanner>>([])]);
    });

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
          const ApiFailure<List<HomeBanner>>(PermissionFailure()),
        ]);
      },
    );

    test('should not emit again when the banners are unchanged', () async {
      final values = await collect();
      repository.startSync();

      sources.single
        ..add(_raw([_doc('a')], fromCache: true))
        ..add(_raw([_doc('a')]));
      await pumpEventQueue();

      expect(values, [
        ApiSuccess([_banner('a')]),
      ]);
    });
  });
}
