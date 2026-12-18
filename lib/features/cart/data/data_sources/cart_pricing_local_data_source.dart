import '../../../../core/storage/local_storage.dart';

/// The stored last preview JSON of each account, under the key
/// `pricing_{uid}`. Throws `CacheException` when storage fails.
class CartPricingLocalDataSource {
  const CartPricingLocalDataSource(this._storage);

  final LocalStorage _storage;

  static String _key(String uid) => 'pricing_$uid';

  /// Returns `null` when [uid] has no stored preview.
  Future<Object?> read(String uid) => _storage.readJson(_key(uid));

  Future<void> write(String uid, Map<String, dynamic> json) =>
      _storage.writeJson(_key(uid), json);

  Future<void> remove(String uid) => _storage.remove(_key(uid));
}
