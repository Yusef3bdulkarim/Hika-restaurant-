import '../../../../core/firebase/firestore_provider.dart';

/// One `banners` doc: its id and its data map.
typedef BannerDoc = ({String id, Map<String, dynamic> data});

/// The live active banner docs, and whether they came from the local cache.
typedef BannersRaw = ({List<BannerDoc> banners, bool fromCache});

class BannersRemoteDataSource {
  BannersRemoteDataSource(this._firestoreProvider);

  final FirestoreProvider _firestoreProvider;

  /// Emits the active banners, then every change. Snapshot errors are
  /// forwarded as is.
  Stream<BannersRaw> watchBanners() {
    // Metadata changes are included so a cache snapshot that the server then
    // confirms unchanged still emits, with fromCache false.
    return _firestoreProvider.instance
        .collection('banners')
        .where('active', isEqualTo: true)
        .snapshots(includeMetadataChanges: true)
        .map(
          (snapshot) => (
            banners: [
              for (final doc in snapshot.docs) (id: doc.id, data: doc.data()),
            ],
            fromCache: snapshot.metadata.isFromCache,
          ),
        );
  }
}
