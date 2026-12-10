import '../../../../core/result/api_result.dart';

abstract interface class AuthRepository {
  /// Emits the signed-in user's uid, or `null` for a guest, on every session
  /// change. `lost` is `true` on a `null` that follows a uid when the app did
  /// not ask for it through [signOut].
  Stream<({String? uid, bool lost})> watchUid();

  /// Signs in with a Google account and returns the signed-in uid. The new
  /// session still arrives through [watchUid]. A closed account chooser →
  /// `CancelledFailure`.
  Future<ApiResult<String>> signInWithGoogle();

  /// Signs out of Google and Firebase. The guest session arrives through
  /// [watchUid], not lost. Every sign-out the app asks for (logout, delete
  /// account) must go through here.
  Future<ApiResult<void>> signOut();
}
