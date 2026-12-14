import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/firebase/firestore_provider.dart';

class FavoritesRemoteDataSource {
  FavoritesRemoteDataSource(this._firestoreProvider);

  final FirestoreProvider _firestoreProvider;

  /// Emits whether the favorite doc exists, then on every change. Local writes
  /// emit at once. Snapshot errors are forwarded as is.
  Stream<bool> watchIsFavorite(String uid, String itemId) {
    return _favorite(
      uid,
      itemId,
    ).snapshots().map((snapshot) => snapshot.exists);
  }

  /// Errors pass through untouched: the repository maps them.
  Future<void> addFavorite(String uid, String itemId) {
    return _favorite(
      uid,
      itemId,
    ).set({'createdAt': FieldValue.serverTimestamp()});
  }

  /// Errors pass through untouched: the repository maps them.
  Future<void> removeFavorite(String uid, String itemId) {
    return _favorite(uid, itemId).delete();
  }

  DocumentReference<Map<String, dynamic>> _favorite(String uid, String itemId) {
    return _firestoreProvider.instance
        .collection('users')
        .doc(uid)
        .collection('favorites')
        .doc(itemId);
  }
}
