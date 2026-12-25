import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/notification_permission.dart';
import '../repositories/notification_permission_repository.dart';

/// Shows the system dialog, or the phone settings when the system does not
/// ask any more (F14). Any answer of the customer is a success.
class TurnOnNotifications implements UseCase<void, NoParams> {
  TurnOnNotifications(this._repository);

  final NotificationPermissionRepository _repository;

  @override
  Future<ApiResult<void>> call(NoParams params) async {
    final status = await _repository.status();
    return switch (status) {
      ApiFailure(:final failure) => ApiFailure(failure),
      ApiSuccess(data: NotificationPermission.granted) => const ApiSuccess(
        null,
      ),
      ApiSuccess(
        data: NotificationPermission.notAsked || NotificationPermission.refused,
      ) =>
        _request(),
      ApiSuccess(data: NotificationPermission.blocked) =>
        _repository.openSettings(),
    };
  }

  Future<ApiResult<void>> _request() async {
    final answer = await _repository.request();
    return switch (answer) {
      ApiFailure(:final failure) => ApiFailure(failure),
      ApiSuccess() => const ApiSuccess(null),
    };
  }
}
