import '../../../../core/error/exceptions.dart';
import '../../../../core/storage/local_storage.dart';

/// The recent searches stored on the device as a JSON list of strings,
/// under the key `recentSearches`. Throws [CacheException] when storage
/// fails or the stored value has another shape.
class RecentSearchesLocalDataSource {
  const RecentSearchesLocalDataSource(this._storage);

  final LocalStorage _storage;

  static const _key = 'recentSearches';

  /// Returns an empty list when nothing is stored.
  Future<List<String>> read() async {
    final json = await _storage.readJson(_key);
    if (json == null) return const [];
    if (json is! List || json.any((entry) => entry is! String)) {
      throw const CacheException(
        FormatException('recentSearches is not a list of strings'),
      );
    }
    return List<String>.from(json);
  }

  Future<void> write(List<String> recent) => _storage.writeJson(_key, recent);
}
