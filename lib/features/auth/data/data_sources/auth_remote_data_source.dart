import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/firebase/firebase_auth_provider.dart';
import '../../../../core/firebase/functions_provider.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(this._authProvider, this._functionsProvider);

  final FirebaseAuthProvider _authProvider;
  final FunctionsProvider _functionsProvider;

  /// Emits the restored user (or `null`) right after subscribe, then on every
  /// sign-in and sign-out.
  Stream<User?> authStateChanges() => _authProvider.instance.authStateChanges();

  /// Calls the `createAccount` callable. Throws `FirebaseFunctionsException`
  /// on failure (mapped by the repository).
  Future<void> createAccount({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    required String password,
  }) async {
    // Keys must match `parseSignup` in `functions/src/auth/validators.ts`.
    await _functionsProvider.instance.httpsCallable('createAccount').call<void>(
      <String, String>{
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'phone': phone,
        'password': password,
      },
    );
  }

  /// Throws `FirebaseAuthException` on failure (mapped by the repository).
  Future<void> signIn({required String email, required String password}) async {
    await _authProvider.instance.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }
}
