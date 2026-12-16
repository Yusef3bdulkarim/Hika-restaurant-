import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/recent_searches_repository.dart';

/// Loads the recent searches saved on the device, newest first.
class LoadRecentSearches implements UseCase<List<String>, NoParams> {
  LoadRecentSearches(this._repository);

  final RecentSearchesRepository _repository;

  @override
  Future<ApiResult<List<String>>> call(NoParams params) => _repository.load();
}
