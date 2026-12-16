import '../repositories/recent_searches_repository.dart';
import '../utils/recent_searches.dart';

/// Empties the recent list and saves it.
class ClearRecentSearches {
  ClearRecentSearches(this._repository);

  final RecentSearchesRepository _repository;

  Future<RecentSearchesUpdate> call() async {
    const recent = <String>[];
    return (recent: recent, saved: await _repository.save(recent));
  }
}
