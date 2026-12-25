import '../../../../core/storage/local_storage.dart';

/// The stored waiting transfer JSON of each account, under the key
/// `waiting_transfer_{uid}`. Throws `CacheException` when storage fails.
class KeptTransferLocalDataSource {
  const KeptTransferLocalDataSource(this._storage);

  final LocalStorage _storage;

  static String _key(String uid) => 'waiting_transfer_$uid';

  /// Returns `null` when [uid] has no stored waiting transfer.
  Future<Object?> read(String uid) => _storage.readJson(_key(uid));

  Future<void> write(String uid, Map<String, dynamic> json) =>
      _storage.writeJson(_key(uid), json);

  Future<void> remove(String uid) => _storage.remove(_key(uid));
}
