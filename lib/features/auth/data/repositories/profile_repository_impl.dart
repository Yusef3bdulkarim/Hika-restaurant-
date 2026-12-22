import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/firebase/firebase_failure_mapper.dart';
import '../../../../core/result/api_result.dart';
import '../../../../core/utils/phone_rules.dart';
import '../../domain/repositories/profile_repository.dart';
import '../data_sources/profile_remote_data_source.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl(this._dataSource);

  final ProfileRemoteDataSource _dataSource;

  @override
  Future<ApiResult<bool>> hasProfile(String uid) async {
    try {
      return ApiSuccess(await _dataSource.profileExists(uid));
    } on FirebaseException catch (e) {
      return ApiFailure(mapFirebaseException(e));
    } on Exception {
      return const ApiFailure(ServerFailure());
    } on Error {
      return const ApiFailure(ServerFailure());
    }
  }

  @override
  Future<ApiResult<void>> completeProfile(String phone) async {
    try {
      await _dataSource.completeProfile(phone);
      return const ApiSuccess(null);
    } on FirebaseFunctionsException catch (e) {
      return _mapCompleteProfileError(e);
    } on FirebaseException catch (e) {
      return ApiFailure(mapFirebaseException(e));
    } on Exception {
      return const ApiFailure(ServerFailure());
    } on Error {
      return const ApiFailure(ServerFailure());
    }
  }

  @override
  Future<ApiResult<String>> accountPhone(String uid) async {
    try {
      final data = await _dataSource.readProfile(uid);
      if (data == null) {
        return const ApiFailure(NotFoundFailure());
      }
      return switch (data['phone']) {
        final String phone when isValidPhone(phone) => ApiSuccess(phone),
        _ => const ApiFailure(ServerFailure()),
      };
    } on FirebaseException catch (e) {
      return ApiFailure(mapFirebaseException(e));
    } on Exception {
      return const ApiFailure(ServerFailure());
    } on Error {
      return const ApiFailure(ServerFailure());
    }
  }

  /// `already-exists {fields: ['profile']}`: the profile was saved before
  /// (e.g. the first answer was lost) → success (plan 07 D2). Field errors
  /// without `details.fields` → [ServerFailure] through the mapper.
  ApiResult<void> _mapCompleteProfileError(FirebaseFunctionsException e) {
    final fields = _fields(e.details);
    return switch (e.code) {
      'already-exists' when fields.contains('profile') => const ApiSuccess(
        null,
      ),
      'already-exists' when fields.contains('phone') => const ApiFailure(
        ValidationFailure({'phone': 'taken'}),
      ),
      'invalid-argument' when fields.contains('phone') => const ApiFailure(
        ValidationFailure({'phone': 'invalid'}),
      ),
      _ => ApiFailure(mapFirebaseException(e)),
    };
  }

  /// `details.fields` of a callable error, or empty when missing or malformed.
  List<Object?> _fields(Object? details) => switch (details) {
    {'fields': final List<Object?> fields} => fields,
    _ => const [],
  };
}
