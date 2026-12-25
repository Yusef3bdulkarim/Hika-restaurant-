import '../../../../core/storage/local_storage.dart';

/// The stored count of the sheet that asks for the notifications, one for the
/// whole phone, under the key `push_prompt`. Throws `CacheException` when
/// storage fails.
class PushPromptLocalDataSource {
  const PushPromptLocalDataSource(this._storage);

  final LocalStorage _storage;

  static const _key = 'push_prompt';

  /// Returns `null` when nothing is stored.
  Future<Object?> read() => _storage.readJson(_key);

  Future<void> write(Map<String, dynamic> json) =>
      _storage.writeJson(_key, json);
}
