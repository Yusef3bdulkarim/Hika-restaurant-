import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class FirestoreProvider {
  FirestoreProvider() {
    // Never in a release build: the emulator has no TLS.
    if (!kReleaseMode && const bool.fromEnvironment('USE_EMULATOR')) {
      instance.useFirestoreEmulator('localhost', 8080);
    }
  }

  final FirebaseFirestore instance = FirebaseFirestore.instance;
}
