import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/repositories/first_launch_repository.dart';
import '../data_sources/first_launch_local_data_source.dart';

class FirstLaunchRepositoryImpl implements FirstLaunchRepository {
  FirstLaunchRepositoryImpl(this._dataSource);

  final FirstLaunchLocalDataSource _dataSource;

  @override
  Future<ApiResult<bool>> isFirstLaunch() async {
    try {
      return ApiSuccess(await _dataSource.isFirstLaunch());
    } on CacheException {
      return const ApiFailure(CacheFailure());
    }
  }

  @override
  Future<ApiResult<void>> markFirstLaunchDone() async {
    try {
      await _dataSource.markFirstLaunchDone();
      return const ApiSuccess(null);
    } on CacheException {
      return const ApiFailure(CacheFailure());
    }
  }
}
