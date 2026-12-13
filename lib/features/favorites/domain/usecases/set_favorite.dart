import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/favorites_repository.dart';

/// Adds one item to the user's favorites when `on`, else removes it.
class SetFavorite
    implements UseCase<void, ({String uid, String itemId, bool on})> {
  SetFavorite(this._repository);

  final FavoritesRepository _repository;

  @override
  Future<ApiResult<void>> call(({String uid, String itemId, bool on}) params) =>
      _repository.setFavorite(params.uid, params.itemId, on: params.on);
}
