import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/firebase/firebase_auth_provider.dart';
import '../../../../core/firebase/google_sign_in_provider.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(this._authProvider, this._googleProvider);

  final FirebaseAuthProvider _authProvider;
  final GoogleSignInProvider _googleProvider;

  /// Emits the restored user (or `null`) right after subscribe, then on every
  /// sign-in and sign-out.
  Stream<User?> authStateChanges() => _authProvider.instance.authStateChanges();

  /// Shows the Google account chooser, then signs Firebase in with the
  /// account's ID token. Errors pass through untouched: the repository maps
  /// them.
  Future<void> signInWithGoogle() async {
    await _googleProvider.ensureInitialized();
    final account = await _googleProvider.instance.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw FirebaseAuthException(
        code: 'invalid-credential',
        message: 'Google returned no ID token',
      );
    }
    await _authProvider.instance.signInWithCredential(
      GoogleAuthProvider.credential(idToken: idToken),
    );
  }

  /// Signs out of Google first, then Firebase: a Google failure leaves the
  /// user fully signed in, never half. Errors pass through untouched.
  Future<void> signOut() async {
    await _googleProvider.ensureInitialized();
    await _googleProvider.instance.signOut();
    await _authProvider.instance.signOut();
  }
}
