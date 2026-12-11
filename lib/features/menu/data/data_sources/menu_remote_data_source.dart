import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:stream_transform/stream_transform.dart';

import '../../../../core/firebase/firestore_provider.dart';
import '../mappers/menu_mapper.dart';

/// The docs of the 3 live menu collections, and whether any of them came
/// from the local cache.
typedef MenuRaw = ({
  List<MenuDoc> categories,
  List<MenuDoc> items,
  List<MenuDoc> meals,
  bool fromCache,
});

class MenuRemoteDataSource {
  MenuRemoteDataSource(this._firestoreProvider);

  final FirestoreProvider _firestoreProvider;

  /// Emits once all 3 collections have emitted, then on every change.
  /// Snapshot errors are forwarded as is.
  Stream<MenuRaw> watchMenu() {
    return _watchActive('menu_categories')
        .combineLatestAll([_watchActive('menu_items'), _watchActive('combos')])
        .map((snapshots) {
          final [categories, items, meals] = snapshots;
          return (
            categories: _docs(categories),
            items: _docs(items).map(_withDiscountDate).toList(),
            meals: _docs(meals),
            fromCache: snapshots.any(
              (snapshot) => snapshot.metadata.isFromCache,
            ),
          );
        });
  }

  // Metadata changes are included so a cache snapshot that the server then
  // confirms unchanged still emits, with fromCache false.
  Stream<QuerySnapshot<Map<String, dynamic>>> _watchActive(String path) {
    return _firestoreProvider.instance
        .collection(path)
        .where('active', isEqualTo: true)
        .snapshots(includeMetadataChanges: true);
  }

  List<MenuDoc> _docs(QuerySnapshot<Map<String, dynamic>> snapshot) {
    return [for (final doc in snapshot.docs) (id: doc.id, data: doc.data())];
  }

  // Domain stays free of cloud_firestore, so it gets a DateTime. Any other
  // shape is passed on as is and the item parser fails loudly on it.
  MenuDoc _withDiscountDate(MenuDoc doc) {
    final discount = doc.data['discount'];
    if (discount is! Map) return doc;
    final endsAt = discount['endsAt'];
    if (endsAt is! Timestamp) return doc;
    return (
      id: doc.id,
      data: {
        ...doc.data,
        'discount': {...discount, 'endsAt': endsAt.toDate()},
      },
    );
  }
}
