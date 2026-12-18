import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/firebase/firebase_failure_mapper.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/repositories/auth_repository.dart';
import '../data_sources/auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._dataSource);

  final AuthRemoteDataSource _dataSource;

  /// Set by [signOut] until the session stream sends its next value, so that
  /// value is not counted as lost. Cleared by any value, not only a guest one:
  /// a sign-out asked while already a guest must not hide a later drop.
  bool _signOutAsked = false;

  /// Each call follows its own last uid, so the first value of a new
  /// subscription is never lost.
  ///
  /// One subscriber at a time: [_signOutAsked] is shared, and the first
  /// subscription to see the asked sign-out clears it, so a second one
  /// would count that drop as lost.
  @override
  Stream<({String? uid, String? name, bool lost})> watchUser() {
    String? lastUid;
    return _dataSource.authStateChanges().map((user) {
      final uid = user?.uid;
      final lost = uid == null && lastUid != null && !_signOutAsked;
      lastUid = uid;
      _signOutAsked = false;
      return (uid: uid, name: _nameOf(user), lost: lost);
    });
  }

  /// A blank account name counts as no name.
  String? _nameOf(User? user) {
    final name = user?.displayName?.trim();
    return name == null || name.isEmpty ? null : name;
  }

  @override
  Future<ApiResult<String>> signInWithGoogle() async {
    try {
      return ApiSuccess(await _dataSource.signInWithGoogle());
    } on GoogleSignInException catch (e) {
      return ApiFailure(_mapGoogleException(e));
    } on FirebaseAuthException catch (e) {
      return ApiFailure(mapFirebaseException(e));
    } on Exception {
      return const ApiFailure(ServerFailure());
    } on Error {
      return const ApiFailure(ServerFailure());
    }
  }

  @override
  Future<ApiResult<void>> signOut() async {
    _signOutAsked = true;
    final result = await _signOut();
    // Firebase did not sign out, so the next drop is not ours.
    if (result is ApiFailure) _signOutAsked = false;
    return result;
  }

  Future<ApiResult<void>> _signOut() async {
    try {
      await _dataSource.signOut();
      return const ApiSuccess(null);
    } on GoogleSignInException catch (e) {
      return ApiFailure(_mapGoogleException(e));
    } on FirebaseAuthException catch (e) {
      return ApiFailure(mapFirebaseException(e));
    } on Exception {
      return const ApiFailure(ServerFailure());
    } on Error {
      return const ApiFailure(ServerFailure());
    }
  }

  /// `canceled`: the user closed the chooser · `interrupted`: the flow was
  /// cut off (e.g. app sent to background) — both end quietly, no message.
  Failure _mapGoogleException(GoogleSignInException e) => switch (e.code) {
    GoogleSignInExceptionCode.canceled ||
    GoogleSignInExceptionCode.interrupted => const CancelledFailure(),
    _ => const ServerFailure(),
  };
}
