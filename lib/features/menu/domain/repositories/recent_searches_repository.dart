import '../../../../core/result/api_result.dart';

/// The recent searches saved on the device (S4), newest first.
abstract interface class RecentSearchesRepository {
  /// The saved list; nothing saved yet → an empty list.
  Future<ApiResult<List<String>>> load();

  /// Replaces the saved list with [recent].
  Future<ApiResult<void>> save(List<String> recent);
}
