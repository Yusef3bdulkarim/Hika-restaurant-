import '../../../../core/storage/local_storage.dart';

/// The stored delivery place JSON of each account, under the key
/// `place_{uid}`. Throws `CacheException` when storage fails.
class DeliveryPlaceLocalDataSource {
  const DeliveryPlaceLocalDataSource(this._storage);

  final LocalStorage _storage;

  static String _key(String uid) => 'place_$uid';

  /// Returns `null` when [uid] has no stored place.
  Future<Object?> read(String uid) => _storage.readJson(_key(uid));

  Future<void> write(String uid, Map<String, dynamic> json) =>
      _storage.writeJson(_key(uid), json);

  Future<void> remove(String uid) => _storage.remove(_key(uid));
}
