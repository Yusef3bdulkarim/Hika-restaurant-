import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/firebase/firestore_provider.dart';
import '../../../../core/firebase/functions_provider.dart';

class ProfileRemoteDataSource {
  ProfileRemoteDataSource(this._firestoreProvider, this._functionsProvider);

  final FirestoreProvider _firestoreProvider;
  final FunctionsProvider _functionsProvider;

  /// Reads from the server only: the local cache can hold a stale "missing"
  /// result from before the profile was saved. Offline → the read throws.
  Future<bool> profileExists(String uid) async {
    final snapshot = await _firestoreProvider.instance
        .collection('users')
        .doc(uid)
        .get(const GetOptions(source: Source.server));
    return snapshot.exists;
  }

  /// Reads `users/{uid}` from the copy on the phone, kept there by the read
  /// at app start (checkout 06 P5). The server only when there is no copy, or
  /// the copy says there is no profile: it was just saved in the phone step.
  /// `null` when the doc does not exist. Errors pass through untouched: the
  /// repository maps them; offline with no copy is `unavailable`.
  Future<Map<String, dynamic>?> readProfile(String uid) async {
    final doc = _firestoreProvider.instance.collection('users').doc(uid);
    try {
      final copy = await doc.get(const GetOptions(source: Source.cache));
      if (copy.exists) return copy.data();
    } on FirebaseException catch (e) {
      // No copy on the phone: the plugin says `unavailable` for it.
      if (e.code != 'unavailable') rethrow;
    }
    final snapshot = await doc.get(const GetOptions(source: Source.server));
    return snapshot.data();
  }

  /// Saves the signed-in user's profile with the callable `completeProfile`.
  /// [phone] must already be normalized. The result (`{uid}`) is not used.
  /// Errors pass through untouched: the repository maps them.
  Future<void> completeProfile(String phone) async {
    await _functionsProvider.instance
        .httpsCallable('completeProfile')
        .call<void>({'phone': phone});
  }
}
