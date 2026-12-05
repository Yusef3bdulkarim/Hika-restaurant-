import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

class FunctionsProvider {
  FunctionsProvider() {
    // Never in a release build: the emulator has no TLS.
    if (!kReleaseMode && const bool.fromEnvironment('USE_EMULATOR')) {
      instance.useFunctionsEmulator('localhost', 5001);
    }
  }

  // Must match the region the callables are deployed to.
  final FirebaseFunctions instance = FirebaseFunctions.instanceFor(
    region: 'europe-west1',
  );
}
