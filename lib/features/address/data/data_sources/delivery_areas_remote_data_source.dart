import '../../../../core/firebase/firestore_provider.dart';

/// One `delivery_areas` doc: its id and its data map.
typedef DeliveryAreaDoc = ({String id, Map<String, dynamic> data});

/// The live area docs, and whether they came from the local cache.
typedef DeliveryAreasRaw = ({List<DeliveryAreaDoc> areas, bool fromCache});

class DeliveryAreasRemoteDataSource {
  DeliveryAreasRemoteDataSource(this._firestoreProvider);

  final FirestoreProvider _firestoreProvider;

  /// Emits the areas, then every change. Snapshot errors are forwarded as is.
  Stream<DeliveryAreasRaw> watchAreas() {
    // Metadata changes are included so a cache snapshot that the server then
    // confirms unchanged still emits, with fromCache false.
    return _firestoreProvider.instance
        .collection('delivery_areas')
        .snapshots(includeMetadataChanges: true)
        .map(
          (snapshot) => (
            areas: [
              for (final doc in snapshot.docs) (id: doc.id, data: doc.data()),
            ],
            fromCache: snapshot.metadata.isFromCache,
          ),
        );
  }
}
