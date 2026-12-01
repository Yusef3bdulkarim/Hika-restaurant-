import '../../../../core/result/api_result.dart';
import '../entities/app_config.dart';

abstract interface class AppConfigRepository {
  Future<ApiResult<AppConfig>> getAppConfig();
}
