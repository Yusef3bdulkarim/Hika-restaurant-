import '../../../../core/result/api_result.dart';

abstract interface class ProfileRepository {
  /// Whether the user with [uid] has saved a profile (`users/{uid}` exists).
  Future<ApiResult<bool>> hasProfile(String uid);

  /// Saves the signed-in user's profile with a normalized [phone].
  /// A taken or rejected phone → `ValidationFailure({'phone': 'taken'})` or
  /// `ValidationFailure({'phone': 'invalid'})`. A profile that already exists
  /// counts as success.
  Future<ApiResult<void>> completeProfile(String phone);
}
