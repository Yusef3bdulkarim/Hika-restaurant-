import '../../../../core/result/api_result.dart';
import '../entities/push_prompt.dart';

/// The count of the sheet, kept on the phone for every account (F5).
abstract interface class PushPromptRepository {
  /// The kept count, or null when the sheet never opened. A kept value that
  /// cannot be read is a failure, not null: better never than three times
  /// (F4).
  Future<ApiResult<PushPrompt?>> load();

  /// Keeps [prompt], replacing the kept one.
  Future<ApiResult<void>> save(PushPrompt prompt);
}
