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

  @override
  Stream<String?> watchUid() =>
      _dataSource.authStateChanges().map((user) => user?.uid);

  @override
  Future<ApiResult<void>> signInWithGoogle() async {
    try {
      await _dataSource.signInWithGoogle();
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

  @override
  Future<ApiResult<void>> signOut() async {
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
