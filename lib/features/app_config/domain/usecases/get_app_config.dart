import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/app_config.dart';
import '../repositories/app_config_repository.dart';

class GetAppConfig implements UseCase<AppConfig, NoParams> {
  GetAppConfig(this._repository);

  final AppConfigRepository _repository;

  @override
  Future<ApiResult<AppConfig>> call(NoParams params) =>
      _repository.getAppConfig();
}
