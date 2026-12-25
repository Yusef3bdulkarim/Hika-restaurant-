import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/entities/push_prompt.dart';
import '../../domain/repositories/push_prompt_repository.dart';
import '../data_sources/push_prompt_local_data_source.dart';
import '../models/push_prompt_model.dart';

class PushPromptRepositoryImpl implements PushPromptRepository {
  const PushPromptRepositoryImpl(this._dataSource);

  final PushPromptLocalDataSource _dataSource;

  /// A stored value that does not parse stays stored: without it the sheet
  /// would count as never opened (F4).
  @override
  Future<ApiResult<PushPrompt?>> load() async {
    try {
      final json = await _dataSource.read();
      return ApiSuccess(json == null ? null : pushPromptFromJson(json));
    } on CacheException {
      return const ApiFailure(CacheFailure());
    } on FormatException {
      return const ApiFailure(CacheFailure());
    } on TypeError {
      return const ApiFailure(CacheFailure());
    }
  }

  @override
  Future<ApiResult<void>> save(PushPrompt prompt) async {
    try {
      await _dataSource.write(pushPromptToJson(prompt));
      return const ApiSuccess(null);
    } on CacheException {
      return const ApiFailure(CacheFailure());
    }
  }
}
