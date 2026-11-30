import '../../../../core/error/failure.dart';
import '../../../../core/firebase/firestore_provider.dart';

class AppConfigRemoteDataSource {
  AppConfigRemoteDataSource(this._firestoreProvider);

  final FirestoreProvider _firestoreProvider;

  Future<Map<String, dynamic>> getAppConfig() async {
    final snapshot =
        await _firestoreProvider.instance.collection('config').doc('app').get();

    if (!snapshot.exists) {
      throw const ServerFailure();
    }

    return snapshot.data()!;
  }
}
