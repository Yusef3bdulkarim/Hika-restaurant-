import 'package:firebase_auth/firebase_auth.dart';

class FirebaseAuthProvider {
  FirebaseAuthProvider() {
    if (const bool.fromEnvironment('USE_EMULATOR')) {
      instance.useAuthEmulator('localhost', 9099);
    }
  }

  final FirebaseAuth instance = FirebaseAuth.instance;
}
