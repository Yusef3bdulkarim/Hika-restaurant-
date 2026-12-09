import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/firebase/firestore_provider.dart';

class ProfileRemoteDataSource {
  ProfileRemoteDataSource(this._firestoreProvider);

  final FirestoreProvider _firestoreProvider;

  /// Reads from the server only: the local cache can hold a stale "missing"
  /// result from before the profile was saved. Offline → the read throws.
  Future<bool> profileExists(String uid) async {
    final snapshot = await _firestoreProvider.instance
        .collection('users')
        .doc(uid)
        .get(const GetOptions(source: Source.server));
    return snapshot.exists;
  }
}
