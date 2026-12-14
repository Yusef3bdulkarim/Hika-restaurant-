import '../../../../core/result/api_result.dart';
import '../repositories/favorites_repository.dart';

/// Emits whether one item is a favorite of the user, then every change.
class WatchIsFavorite {
  WatchIsFavorite(this._repository);

  final FavoritesRepository _repository;

  Stream<ApiResult<bool>> call({required String uid, required String itemId}) =>
      _repository.watchIsFavorite(uid, itemId);
}
