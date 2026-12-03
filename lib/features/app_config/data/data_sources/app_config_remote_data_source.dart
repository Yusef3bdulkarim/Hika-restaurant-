import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/firebase/firestore_provider.dart';

class AppConfigRemoteDataSource {
  AppConfigRemoteDataSource(this._firestoreProvider);

  final FirestoreProvider _firestoreProvider;

  Future<Map<String, dynamic>> getAppConfig() async {
    final snapshot = await _firestoreProvider.instance
        .collection('config')
        .doc('app')
        .get();

    if (!snapshot.exists) {
      throw const ServerFailure();
    }

    final data = snapshot.data()!;
    // Domain stays free of cloud_firestore, so it gets a DateTime. Any other
    // type is passed on as is and AppConfig.fromJson fails loudly on it.
    final returnTime = data['maintenanceReturnTime'];
    if (returnTime is Timestamp) {
      return {...data, 'maintenanceReturnTime': returnTime.toDate()};
    }
    return data;
  }
}
