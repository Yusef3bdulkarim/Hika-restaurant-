import 'package:firebase_core/firebase_core.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/firebase/firebase_failure_mapper.dart';
import '../../../../core/result/api_result.dart';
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
}
