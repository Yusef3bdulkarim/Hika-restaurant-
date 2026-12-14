import '../repositories/recent_searches_repository.dart';
import '../utils/recent_searches.dart';

/// Puts a query first in the recent list (see [addRecent]) and saves it.
class SaveRecentSearch {
  SaveRecentSearch(this._repository);

  final RecentSearchesRepository _repository;

  Future<RecentSearchesUpdate> call(
    ({List<String> recent, String query}) params,
  ) async {
    final recent = addRecent(params.recent, params.query);
    return (recent: recent, saved: await _repository.save(recent));
  }
}
