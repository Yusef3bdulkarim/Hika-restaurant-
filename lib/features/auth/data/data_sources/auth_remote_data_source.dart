import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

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
  /// account's ID token and returns the signed-in uid. No user in the
  /// credential → `invalid-credential`. Errors pass through untouched: the
  /// repository maps them.
  Future<String> signInWithGoogle() async {
    await _googleProvider.ensureInitialized();
    final account = await _googleProvider.instance.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw FirebaseAuthException(
        code: 'invalid-credential',
        message: 'Google returned no ID token',
      );
    }
    final credential = await _authProvider.instance.signInWithCredential(
      GoogleAuthProvider.credential(idToken: idToken),
    );
    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'invalid-credential',
        message: 'Firebase returned no user',
      );
    }
    return user.uid;
  }

  /// Signs out of Google first (best effort), then always Firebase. A Google
  /// failure (init or sign-out) is only reported, never thrown: it must not
  /// keep the user signed in to Firebase. Firebase errors pass through
  /// untouched.
  Future<void> signOut() async {
    try {
      await _googleProvider.ensureInitialized();
      await _googleProvider.instance.signOut();
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stack, library: 'auth'),
      );
    }
    await _authProvider.instance.signOut();
  }
}
