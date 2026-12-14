import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/repositories/recent_searches_repository.dart';
import '../data_sources/recent_searches_local_data_source.dart';

class RecentSearchesRepositoryImpl implements RecentSearchesRepository {
  const RecentSearchesRepositoryImpl(this._dataSource);

  final RecentSearchesLocalDataSource _dataSource;

  @override
  Future<ApiResult<List<String>>> load() async {
    try {
      return ApiSuccess(await _dataSource.read());
    } on CacheException {
      return const ApiFailure(CacheFailure());
    }
  }

  @override
  Future<ApiResult<void>> save(List<String> recent) async {
    try {
      await _dataSource.write(recent);
      return const ApiSuccess(null);
    } on CacheException {
      return const ApiFailure(CacheFailure());
    }
  }
}
