import 'dart:async';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

class StorageProvider {
  StorageProvider() {
    // Never in a release build: the emulator has no TLS.
    if (!kReleaseMode && const bool.fromEnvironment('USE_EMULATOR')) {
      unawaited(instance.useStorageEmulator('localhost', 9199));
    }
    instance.setMaxUploadRetryTime(const Duration(seconds: 60));
  }

  // The bucket comes from the flavor's Firebase options.
  final FirebaseStorage instance = FirebaseStorage.instance;
}
