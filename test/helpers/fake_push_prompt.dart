import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/notifications/domain/entities/notification_permission.dart';
import 'package:hika_app/features/notifications/domain/entities/push_prompt.dart';
import 'package:hika_app/features/notifications/domain/repositories/notification_permission_repository.dart';
import 'package:hika_app/features/notifications/domain/repositories/push_prompt_repository.dart';
import 'package:hika_app/features/notifications/domain/usecases/open_push_prompt.dart';
import 'package:hika_app/features/notifications/domain/usecases/turn_on_notifications.dart';
import 'package:hika_app/features/notifications/presentation/bloc/push_prompt_bloc.dart';

/// The notifications of one phone, in memory: never asked and never counted
/// at first. [bloc] is a real [PushPromptBloc] on it.
class FakePushPhone
    implements NotificationPermissionRepository, PushPromptRepository {
  /// The stored count, null while the sheet never opened.
  PushPrompt? kept;

  /// How many times the page asked for the sheet, whatever the answer.
  int loads = 0;

  /// What the phone answers to [status].
  Future<ApiResult<NotificationPermission>> Function() onStatus = () async =>
      const ApiSuccess(NotificationPermission.notAsked);

  /// What the system dialog gives.
  ApiResult<NotificationPermission> answer = const ApiSuccess(
    NotificationPermission.refused,
  );

  PushPromptBloc bloc() =>
      PushPromptBloc(OpenPushPrompt(this, this), TurnOnNotifications(this));

  @override
  Future<ApiResult<PushPrompt?>> load() async {
    loads++;
    return ApiSuccess(kept);
  }

  @override
  Future<ApiResult<void>> save(PushPrompt prompt) async {
    kept = prompt;
    return const ApiSuccess(null);
  }

  @override
  Future<ApiResult<NotificationPermission>> status() => onStatus();

  @override
  Future<ApiResult<NotificationPermission>> request() async => answer;

  @override
  Future<ApiResult<void>> openSettings() async => const ApiSuccess(null);
}
