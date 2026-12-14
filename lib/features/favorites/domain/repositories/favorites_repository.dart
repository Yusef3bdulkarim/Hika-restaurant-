import '../../../../core/result/api_result.dart';

abstract interface class FavoritesRepository {
  /// Emits whether [itemId] is a favorite of [uid] at once, then on every
  /// change, local writes included.
  Stream<ApiResult<bool>> watchIsFavorite(String uid, String itemId);

  /// Adds [itemId] to the favorites of [uid] when [on], else removes it.
  Future<ApiResult<void>> setFavorite(
    String uid,
    String itemId, {
    required bool on,
  });
}
