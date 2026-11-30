import 'package:firebase_core/firebase_core.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/firebase/firebase_failure_mapper.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/entities/app_config.dart';
import '../../domain/repositories/app_config_repository.dart';
import '../data_sources/app_config_remote_data_source.dart';

class AppConfigRepositoryImpl implements AppConfigRepository {
  AppConfigRepositoryImpl(this._dataSource);

  final AppConfigRemoteDataSource _dataSource;

  @override
  Future<ApiResult<AppConfig>> getAppConfig() async {
    try {
      final json = await _dataSource.getAppConfig();
      return ApiSuccess(AppConfig.fromJson(json));
    } on Failure catch (f) {
      return ApiFailure(f);
    } on FirebaseException catch (e) {
      return ApiFailure(mapFirebaseException(e));
    } on Exception {
      return const ApiFailure(ServerFailure());
    } on Error {
      return const ApiFailure(ServerFailure());
    }
  }
}
