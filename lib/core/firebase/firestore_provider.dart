import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreProvider {
  FirestoreProvider() {
    if (const bool.fromEnvironment('USE_EMULATOR')) {
      instance.useFirestoreEmulator('localhost', 8080);
    }
  }

  final FirebaseFirestore instance = FirebaseFirestore.instance;
}
