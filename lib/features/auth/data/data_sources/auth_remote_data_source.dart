import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/firebase/firebase_auth_provider.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(this._authProvider);

  final FirebaseAuthProvider _authProvider;

  /// Emits the restored user (or `null`) right after subscribe, then on every
  /// sign-in and sign-out.
  Stream<User?> authStateChanges() => _authProvider.instance.authStateChanges();
}
