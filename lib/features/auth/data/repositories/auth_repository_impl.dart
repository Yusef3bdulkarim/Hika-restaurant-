import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/firebase/firebase_failure_mapper.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/signup/signup_rules.dart';
import '../data_sources/auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._dataSource);

  final AuthRemoteDataSource _dataSource;

  @override
  Stream<AppUser?> watchSession() => _dataSource.authStateChanges().map(
    (user) => user == null ? null : AppUser(uid: user.uid),
  );

  @override
  Future<ApiResult<void>> createAccount(SignupInput input) async {
    try {
      await _dataSource.createAccount(
        firstName: input.firstName,
        lastName: input.lastName,
        email: input.email,
        phone: input.phone,
        password: input.password,
      );
      return const ApiSuccess(null);
    } on FirebaseFunctionsException catch (e) {
      return ApiFailure(_mapCreateAccountError(e));
    } on Exception {
      return const ApiFailure(ServerFailure());
    } on Error {
      return const ApiFailure(ServerFailure());
    }
  }

  @override
  Future<ApiResult<void>> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _dataSource.signIn(email: email, password: password);
      return const ApiSuccess(null);
    } on FirebaseException catch (e) {
      return ApiFailure(mapFirebaseException(e));
    } on Exception {
      return const ApiFailure(ServerFailure());
    } on Error {
      return const ApiFailure(ServerFailure());
    }
  }
}

/// Server field keys this client knows (`FieldKey` in
/// `functions/src/auth/validators.ts`).
final Set<String> _fieldKeys = {for (final f in SignupField.values) f.name};

/// `details` comes from the server: anything not in the expected shape →
/// [ServerFailure] (never a partial or guessed field error).
Failure _mapCreateAccountError(FirebaseFunctionsException e) =>
    switch (e.code) {
      'invalid-argument' => _fieldsFailure(e.details, SignupFieldError.invalid),
      'already-exists' => _fieldsFailure(e.details, SignupFieldError.exists),
      _ => mapFirebaseException(e),
    };

/// `{fields: [..]}` with known keys only → every field gets [error].
Failure _fieldsFailure(Object? details, SignupFieldError error) =>
    switch (details) {
      {'fields': final List<Object?> fields}
          when fields.isNotEmpty &&
              fields.every((f) => f is String && _fieldKeys.contains(f)) =>
        ValidationFailure({
          for (final f in fields.cast<String>()) f: error.name,
        }),
      _ => const ServerFailure(),
    };
