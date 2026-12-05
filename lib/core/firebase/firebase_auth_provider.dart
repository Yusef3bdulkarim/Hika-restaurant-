import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class FirebaseAuthProvider {
  FirebaseAuthProvider() {
    // Never in a release build: the emulator has no TLS.
    if (!kReleaseMode && const bool.fromEnvironment('USE_EMULATOR')) {
      unawaited(instance.useAuthEmulator('localhost', 9099));
    }
  }

  final FirebaseAuth instance = FirebaseAuth.instance;
}
