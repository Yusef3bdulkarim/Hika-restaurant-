import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/push_prompt.dart';
import '../repositories/notification_permission_repository.dart';
import '../repositories/push_prompt_repository.dart';

/// Whether to open the sheet for the order with the given id. True only after
/// this time was counted, so an app closed over the sheet counts too (F4).
class OpenPushPrompt implements UseCase<bool, String> {
  OpenPushPrompt(this._promptRepository, this._permissionRepository);

  final PushPromptRepository _promptRepository;
  final NotificationPermissionRepository _permissionRepository;

  @override
  Future<ApiResult<bool>> call(String orderId) async {
    final loaded = await _promptRepository.load();
    return switch (loaded) {
      ApiFailure(:final failure) => ApiFailure(failure),
      // The count alone says no: the phone is not asked.
      ApiSuccess(data: final prompt?) when !prompt.canOpenAgainFor(orderId) =>
        const ApiSuccess(false),
      ApiSuccess(data: final prompt) => _checkPermission(prompt, orderId),
    };
  }

  Future<ApiResult<bool>> _checkPermission(
    PushPrompt? prompt,
    String orderId,
  ) async {
    final status = await _permissionRepository.status();
    return switch (status) {
      ApiFailure(:final failure) => ApiFailure(failure),
      ApiSuccess(data: final permission) =>
        canOpenPushPrompt(
              prompt: prompt,
              orderId: orderId,
              permission: permission,
            )
            ? _count(prompt, orderId)
            : const ApiSuccess(false),
    };
  }

  Future<ApiResult<bool>> _count(PushPrompt? prompt, String orderId) async {
    final saved = await _promptRepository.save(
      PushPrompt(times: (prompt?.times ?? 0) + 1, lastOrderId: orderId),
    );
    return switch (saved) {
      ApiFailure(:final failure) => ApiFailure(failure),
      ApiSuccess() => const ApiSuccess(true),
    };
  }
}
