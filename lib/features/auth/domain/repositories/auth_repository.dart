import '../../../../core/result/api_result.dart';

abstract interface class AuthRepository {
  /// Emits the signed-in user's uid, or `null` for a guest, on every session
  /// change. `name` is the account name, `null` when there is none. `lost` is
  /// `true` on a guest that follows a user when the app did not ask for it
  /// through [signOut].
  Stream<({String? uid, String? name, bool lost})> watchUser();

  /// Signs in with a Google account and returns the signed-in uid. The new
  /// session still arrives through [watchUser]. A closed account chooser →
  /// `CancelledFailure`.
  Future<ApiResult<String>> signInWithGoogle();

  /// Signs out of Google and Firebase. The guest session arrives through
  /// [watchUser], not lost. Every sign-out the app asks for (logout, delete
  /// account) must go through here.
  Future<ApiResult<void>> signOut();
}
