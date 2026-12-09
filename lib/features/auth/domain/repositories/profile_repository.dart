import '../../../../core/result/api_result.dart';

abstract interface class ProfileRepository {
  /// Whether the user with [uid] has saved a profile (`users/{uid}` exists).
  Future<ApiResult<bool>> hasProfile(String uid);
}
