import 'dart:async';

import 'package:firebase_core/firebase_core.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/firebase/firebase_failure_mapper.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/repositories/favorites_repository.dart';
import '../data_sources/favorites_remote_data_source.dart';

class FavoritesRepositoryImpl implements FavoritesRepository {
  FavoritesRepositoryImpl(this._dataSource);

  final FavoritesRemoteDataSource _dataSource;

  /// A listener error becomes an [ApiFailure] item, so the stream never
  /// carries a raw error.
  @override
  Stream<ApiResult<bool>> watchIsFavorite(String uid, String itemId) {
    return _dataSource
        .watchIsFavorite(uid, itemId)
        .transform(
          StreamTransformer<bool, ApiResult<bool>>.fromHandlers(
            handleData: (exists, sink) => sink.add(ApiSuccess(exists)),
            handleError: (error, _, sink) =>
                sink.add(ApiFailure(_toFailure(error))),
          ),
        );
  }

  @override
  Future<ApiResult<void>> setFavorite(
    String uid,
    String itemId, {
    required bool on,
  }) async {
    try {
      if (on) {
        await _dataSource.addFavorite(uid, itemId);
      } else {
        await _dataSource.removeFavorite(uid, itemId);
      }
      return const ApiSuccess(null);
    } on Object catch (error) {
      return ApiFailure(_toFailure(error));
    }
  }

  Failure _toFailure(Object error) => switch (error) {
    FirebaseException() => mapFirebaseException(error),
    _ => const ServerFailure(),
  };
}
