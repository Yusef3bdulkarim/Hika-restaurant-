import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/menu/data/data_sources/menu_remote_data_source.dart';
import 'package:hika_app/features/menu/data/mappers/menu_mapper.dart';
import 'package:hika_app/features/menu/data/repositories/menu_repository_impl.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:mocktail/mocktail.dart';

class _MockMenuRemoteDataSource extends Mock implements MenuRemoteDataSource {}

const _categories = <MenuDoc>[
  (id: 'c1', data: {'name': 'بيتزا', 'order': 1}),
];

const _items = <MenuDoc>[
  (
    id: 'i1',
    data: {
      'categoryId': 'c1',
      'name': 'مارجريتا',
      'price': 50,
      'order': 1,
      'soldOut': false,
      'isBestSeller': false,
      'isNew': false,
      'showInCart': false,
    },
  ),
];

MenuRaw _raw({
  List<MenuDoc> categories = const [],
  List<MenuDoc> items = const [],
  bool fromCache = false,
}) => (
  categories: categories,
  items: items,
  meals: const [],
  fromCache: fromCache,
);

final _fullRaw = _raw(categories: _categories, items: _items);

final _fullMenu = ApiSuccess(
  toMenu(categories: _categories, items: _items, meals: const []),
);

void main() {
  late _MockMenuRemoteDataSource dataSource;
  late List<StreamController<MenuRaw>> sources;
  late MenuRepositoryImpl repository;

  setUp(() {
    dataSource = _MockMenuRemoteDataSource();
    sources = [];
    when(() => dataSource.watchMenu()).thenAnswer((_) {
      final source = StreamController<MenuRaw>();
      sources.add(source);
      return source.stream;
    });
    repository = MenuRepositoryImpl(dataSource);
  });

  Future<List<ApiResult<Menu>>> collect() async {
    final values = <ApiResult<Menu>>[];
    final subscription = repository.watchMenu().listen(values.add);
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

      verify(() => dataSource.watchMenu()).called(1);
    });

    test('should listen again when called after a stream error', () async {
      final values = await collect();
      repository.startSync();
      sources.single.addError(Exception('boom'));
      await pumpEventQueue();

      repository.startSync();
      sources[1].add(_fullRaw);
      await pumpEventQueue();

      verify(() => dataSource.watchMenu()).called(2);
      expect(values, [const ApiFailure<Menu>(ServerFailure()), _fullMenu]);
    });

    test('should emit the failure again when the restarted listener fails the same way', () async {
      final values = await collect();
      repository.startSync();
      sources.single.addError(Exception('boom'));
      await pumpEventQueue();

      repository.startSync();
      sources[1].addError(Exception('boom'));
      await pumpEventQueue();

      expect(values, [
        const ApiFailure<Menu>(ServerFailure()),
        const ApiFailure<Menu>(ServerFailure()),
      ]);
    });

    test(
      'should emit the failure again when called while the listener lives',
      () async {
        final values = await collect();
        repository.startSync();
        sources.single.add(_raw(fromCache: true));
        await pumpEventQueue();

        repository.startSync();
        await pumpEventQueue();

        verify(() => dataSource.watchMenu()).called(1);
        expect(values, [
          const ApiFailure<Menu>(NetworkFailure()),
          const ApiFailure<Menu>(NetworkFailure()),
        ]);
      },
    );

    test(
      'should emit nothing when called while the listener lives with a menu',
      () async {
        final values = await collect();
        repository.startSync();
        sources.single.add(_fullRaw);
        await pumpEventQueue();

        repository.startSync();
        await pumpEventQueue();

        expect(values, [_fullMenu]);
      },
    );
  });

  group('watchMenu', () {
    test('should emit nothing when startSync was not called', () async {
      final values = await collect();

      expect(values, isEmpty);
      verifyNever(() => dataSource.watchMenu());
    });

    test('should emit the menu when the source emits', () async {
      final values = await collect();
      repository.startSync();

      sources.single.add(_fullRaw);
      await pumpEventQueue();

      expect(values, [_fullMenu]);
    });

    test(
      'should emit NetworkFailure when the menu is empty and from cache',
      () async {
        final values = await collect();
        repository.startSync();

        sources.single.add(_raw(fromCache: true));
        await pumpEventQueue();

        expect(values, [const ApiFailure<Menu>(NetworkFailure())]);
      },
    );

    test(
      'should emit an empty menu when the menu is empty and from server',
      () async {
        final values = await collect();
        repository.startSync();

        sources.single.add(_raw());
        await pumpEventQueue();

        expect(values, [const ApiSuccess(Menu(categories: [], meals: []))]);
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

        expect(values, [const ApiFailure<Menu>(PermissionFailure())]);
      },
    );

    test(
      'should emit ServerFailure when a non Firebase error arrives',
      () async {
        final values = await collect();
        repository.startSync();

        sources.single.addError(StateError('boom'));
        await pumpEventQueue();

        expect(values, [const ApiFailure<Menu>(ServerFailure())]);
      },
    );

    test('should give the latest value at once when subscribed late', () async {
      repository.startSync();
      sources.single.add(_fullRaw);
      await pumpEventQueue();

      final values = await collect();

      expect(values, [_fullMenu]);
    });

    test(
      'should give the latest then live values when subscribed late',
      () async {
        repository.startSync();
        sources.single.add(_raw());
        await pumpEventQueue();

        final values = await collect();
        sources.single.add(_fullRaw);
        await pumpEventQueue();

        expect(values, [
          const ApiSuccess(Menu(categories: [], meals: [])),
          _fullMenu,
        ]);
      },
    );

    test('should give two subscribers the same value', () async {
      final first = await collect();
      final second = await collect();
      repository.startSync();

      sources.single.add(_fullRaw);
      await pumpEventQueue();

      expect(first, [_fullMenu]);
      expect(second, [_fullMenu]);
    });

    test('should not emit again when the value is unchanged', () async {
      final values = await collect();
      repository.startSync();

      sources.single
        ..add(_fullRaw)
        ..add(_fullRaw);
      await pumpEventQueue();

      expect(values, [_fullMenu]);
    });
  });
}
