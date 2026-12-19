import '../../../../core/result/api_result.dart';
import '../../../../core/utils/search_text.dart';
import 'search_menu.dart';

/// The most recent searches kept (V9).
const maxRecentSearches = 8;

/// The recent list after a change and the result of saving it on the
/// device. A failed save keeps [recent] as the new list (assumption 7).
typedef RecentSearchesUpdate = ({List<String> recent, ApiResult<void> saved});

/// [recent] with [query] put first (V9): trimmed, kept as typed, an older
/// entry with the same normalized form dropped, at most [maxRecentSearches].
/// Under [minSearchLength] normalized chars → [recent] unchanged.
List<String> addRecent(List<String> recent, String query) {
  final key = normalizeSearch(query).text;
  if (key.length < minSearchLength) return recent;
  return [
    query.trim(),
    ...recent.where((entry) => normalizeSearch(entry).text != key),
  ].take(maxRecentSearches).toList();
}
