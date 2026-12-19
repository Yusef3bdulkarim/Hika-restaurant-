import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/firebase/firestore_provider.dart';
import '../../../../core/firebase/functions_provider.dart';

/// One `addresses` doc: its id and its data map.
typedef AddressDoc = ({String id, Map<String, dynamic> data});

/// The live address docs, and whether they came from the local cache.
typedef AddressesRaw = ({List<AddressDoc> addresses, bool fromCache});

class AddressesRemoteDataSource {
  AddressesRemoteDataSource(this._firestoreProvider, this._functionsProvider);

  final FirestoreProvider _firestoreProvider;
  final FunctionsProvider _functionsProvider;

  /// Emits the addresses of [uid], oldest first, then every change. Snapshot
  /// errors are forwarded as is.
  Stream<AddressesRaw> watchAddresses(String uid) {
    // Metadata changes are included so a cache snapshot that the server then
    // confirms unchanged still emits, with fromCache false.
    return _addresses(uid)
        .orderBy('createdAt')
        .snapshots(includeMetadataChanges: true)
        .map(
          (snapshot) => (
            addresses: [
              for (final doc in snapshot.docs)
                (id: doc.id, data: _withCreatedDate(doc.data())),
            ],
            fromCache: snapshot.metadata.isFromCache,
          ),
        );
  }

  /// The id of a new doc reference. Made on the phone, nothing is written.
  String newId(String uid) => _addresses(uid).doc().id;

  /// Saves the address in [json] with the callable `saveAddress`. The answer
  /// is empty. Errors pass through untouched: the repository maps them.
  Future<void> save(Map<String, dynamic> json) async {
    await _functionsProvider.instance
        .httpsCallable('saveAddress')
        .call<void>(json);
  }

  /// Deletes the address [id] with the callable `deleteAddress`. Errors pass
  /// through untouched, as in [save].
  Future<void> delete(String id) async {
    await _functionsProvider.instance.httpsCallable('deleteAddress').call<void>(
      {'id': id},
    );
  }

  CollectionReference<Map<String, dynamic>> _addresses(String uid) {
    return _firestoreProvider.instance
        .collection('users')
        .doc(uid)
        .collection('addresses');
  }

  // Domain stays free of cloud_firestore, so it gets a DateTime. Any other
  // shape is passed on as is and the address parser fails loudly on it.
  Map<String, dynamic> _withCreatedDate(Map<String, dynamic> data) {
    final createdAt = data['createdAt'];
    if (createdAt is! Timestamp) return data;
    return {...data, 'createdAt': createdAt.toDate()};
  }
}
