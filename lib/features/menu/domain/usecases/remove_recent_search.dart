import '../repositories/recent_searches_repository.dart';
import '../utils/recent_searches.dart';

/// Drops one entry from the recent list and saves it.
class RemoveRecentSearch {
  RemoveRecentSearch(this._repository);

  final RecentSearchesRepository _repository;

  Future<RecentSearchesUpdate> call(
    ({List<String> recent, String entry}) params,
  ) async {
    final recent = [
      for (final entry in params.recent)
        if (entry != params.entry) entry,
    ];
    return (recent: recent, saved: await _repository.save(recent));
  }
}
