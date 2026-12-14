import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/favorites/data/data_sources/favorites_remote_data_source.dart';
import 'package:hika_app/features/favorites/data/repositories/favorites_repository_impl.dart';
import 'package:mocktail/mocktail.dart';

class _MockFavoritesRemoteDataSource extends Mock
    implements FavoritesRemoteDataSource {}

const _uid = 'u1';
const _itemId = 'i1';

FirebaseException _firebaseError(String code) =>
    FirebaseException(plugin: 'cloud_firestore', code: code);

void main() {
  late _MockFavoritesRemoteDataSource dataSource;
  late FavoritesRepositoryImpl repository;

  setUp(() {
    dataSource = _MockFavoritesRemoteDataSource();
    repository = FavoritesRepositoryImpl(dataSource);
  });

  group('watchIsFavorite', () {
    test(
      'should emit true then false when the doc is added then removed',
      () async {
        when(() => dataSource.watchIsFavorite(_uid, _itemId))
            .thenAnswer((_) => Stream.fromIterable([true, false]));

        final values = await repository.watchIsFavorite(_uid, _itemId).toList();

        expect(values, const [ApiSuccess(true), ApiSuccess(false)]);
      },
    );

    test('should emit the mapped failure when the listener fails with a Firebase error', () async {
      when(() => dataSource.watchIsFavorite(_uid, _itemId))
          .thenAnswer((_) => Stream.error(_firebaseError('permission-denied')));

      final values = await repository.watchIsFavorite(_uid, _itemId).toList();

      expect(values, const [ApiFailure<bool>(PermissionFailure())]);
    });

    test('should emit a server failure when the listener fails with an unknown error', () async {
      when(() => dataSource.watchIsFavorite(_uid, _itemId))
          .thenAnswer((_) => Stream.error(StateError('boom')));

      final values = await repository.watchIsFavorite(_uid, _itemId).toList();

      expect(values, const [ApiFailure<bool>(ServerFailure())]);
    });
  });

  group('setFavorite', () {
    test('should add the favorite and succeed when on is true', () async {
      when(() => dataSource.addFavorite(_uid, _itemId))
          .thenAnswer((_) async {});

      final result = await repository.setFavorite(_uid, _itemId, on: true);

      expect(result, const ApiSuccess<void>(null));
      verify(() => dataSource.addFavorite(_uid, _itemId)).called(1);
      verifyNever(() => dataSource.removeFavorite(any(), any()));
    });

    test('should remove the favorite and succeed when on is false', () async {
      when(() => dataSource.removeFavorite(_uid, _itemId))
          .thenAnswer((_) async {});

      final result = await repository.setFavorite(_uid, _itemId, on: false);

      expect(result, const ApiSuccess<void>(null));
      verify(() => dataSource.removeFavorite(_uid, _itemId)).called(1);
      verifyNever(() => dataSource.addFavorite(any(), any()));
    });

    test('should return the mapped failure when adding fails with a Firebase error', () async {
      when(() => dataSource.addFavorite(_uid, _itemId))
          .thenThrow(_firebaseError('permission-denied'));

      final result = await repository.setFavorite(_uid, _itemId, on: true);

      expect(result, const ApiFailure<void>(PermissionFailure()));
    });

    test('should return the mapped failure when removing fails with a Firebase error', () async {
      when(() => dataSource.removeFavorite(_uid, _itemId))
          .thenThrow(_firebaseError('unavailable'));

      final result = await repository.setFavorite(_uid, _itemId, on: false);

      expect(result, const ApiFailure<void>(NetworkFailure()));
    });

    test('should return a server failure when the write fails with an unknown error', () async {
      when(() => dataSource.addFavorite(_uid, _itemId))
          .thenThrow(StateError('boom'));

      final result = await repository.setFavorite(_uid, _itemId, on: true);

      expect(result, const ApiFailure<void>(ServerFailure()));
    });
  });
}
