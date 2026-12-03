import '../../../../core/result/api_result.dart';

abstract interface class FirstLaunchRepository {
  Future<ApiResult<bool>> isFirstLaunch();
  Future<ApiResult<void>> markFirstLaunchDone();
}
