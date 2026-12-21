import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/firebase/firestore_provider.dart';

/// One `orders/{id}` snapshot: whether the doc is there, its data when it is,
/// and whether it came from the local cache.
typedef OrderDoc = ({bool exists, Map<String, dynamic>? data, bool fromCache});

class OrdersRemoteDataSource {
  OrdersRemoteDataSource(this._firestoreProvider);

  final FirestoreProvider _firestoreProvider;

  /// Emits the doc of the order [id], then every change. Snapshot errors are
  /// forwarded as is.
  Stream<OrderDoc> watchOrder(String id) {
    // Metadata changes are included so a cache snapshot that the server then
    // confirms unchanged still emits, with fromCache false.
    return _order(id)
        .snapshots(includeMetadataChanges: true)
        .map(
          (snapshot) => (
            exists: snapshot.exists,
            data: _withDates(snapshot.data()),
            fromCache: snapshot.metadata.isFromCache,
          ),
        );
  }

  /// Whether the order [id] is on the server. Reads from the server only: the
  /// phone's copy cannot say «not there». Offline → the read throws. Errors
  /// pass through untouched: the repository maps them.
  Future<bool> exists(String id) async {
    final snapshot = await _order(id)
        .get(const GetOptions(source: Source.server));
    return snapshot.exists;
  }

  DocumentReference<Map<String, dynamic>> _order(String id) =>
      _firestoreProvider.instance.collection('orders').doc(id);

  // Domain stays free of cloud_firestore, so every Timestamp, nested ones too,
  // becomes a DateTime. Any other value is passed on as is and the order
  // parser fails loudly on it.
  Map<String, dynamic>? _withDates(Map<String, dynamic>? data) =>
      data == null ? null : _convert(data) as Map<String, dynamic>;

  Object? _convert(Object? value) => switch (value) {
    final Timestamp timestamp => timestamp.toDate(),
    final Map<String, dynamic> map => <String, dynamic>{
      for (final MapEntry(:key, value: nested) in map.entries)
        key: _convert(nested),
    },
    // The plugin can give a nested map without typed keys.
    final Map<Object?, Object?> map => <Object?, Object?>{
      for (final MapEntry(:key, value: nested) in map.entries)
        key: _convert(nested),
    },
    final List<Object?> list => [for (final item in list) _convert(item)],
    _ => value,
  };
}
