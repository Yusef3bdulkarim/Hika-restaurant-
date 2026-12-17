import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/firebase/firestore_provider.dart';

/// One `promo_codes` doc: its id and its data map.
typedef PromoCodeDoc = ({String id, Map<String, dynamic> data});

/// The live public code docs, and whether they came from the local cache.
typedef PromoCodesRaw = ({List<PromoCodeDoc> codes, bool fromCache});

class PromoCodesRemoteDataSource {
  PromoCodesRemoteDataSource(this._firestoreProvider);

  final FirestoreProvider _firestoreProvider;

  /// Emits the public active codes, then every change. Snapshot errors are
  /// forwarded as is.
  Stream<PromoCodesRaw> watchCodes() {
    // The rules allow only `public == true` reads, so the query must ask for
    // it. Metadata changes are included so a cache snapshot that the server
    // then confirms unchanged still emits, with fromCache false.
    return _firestoreProvider.instance
        .collection('promo_codes')
        .where('public', isEqualTo: true)
        .where('active', isEqualTo: true)
        .snapshots(includeMetadataChanges: true)
        .map(
          (snapshot) => (
            codes: [
              for (final doc in snapshot.docs)
                (id: doc.id, data: _withEndDate(doc.data())),
            ],
            fromCache: snapshot.metadata.isFromCache,
          ),
        );
  }

  // Domain stays free of cloud_firestore, so it gets a DateTime. Any other
  // shape is passed on as is and the code parser fails loudly on it.
  Map<String, dynamic> _withEndDate(Map<String, dynamic> data) {
    final endsAt = data['endsAt'];
    if (endsAt is! Timestamp) return data;
    return {...data, 'endsAt': endsAt.toDate()};
  }
}
