import '../../../../core/result/api_result.dart';

abstract interface class AuthRepository {
  /// Emits the signed-in user's uid, or `null` for a guest, on every session
  /// change.
  Stream<String?> watchUid();

  /// Signs in with a Google account. The new session arrives through
  /// [watchUid]. A closed account chooser → `CancelledFailure`.
  Future<ApiResult<void>> signInWithGoogle();

  /// Signs out of Google and Firebase. The guest session arrives through
  /// [watchUid].
  Future<ApiResult<void>> signOut();
}
