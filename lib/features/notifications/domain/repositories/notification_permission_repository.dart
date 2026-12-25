import '../../../../core/result/api_result.dart';
import '../entities/notification_permission.dart';

/// The notification permission of the phone.
abstract interface class NotificationPermissionRepository {
  /// Reads the permission. Never shows the system dialog.
  Future<ApiResult<NotificationPermission>> status();

  /// Shows the system dialog and gives the permission after the answer.
  Future<ApiResult<NotificationPermission>> request();

  /// Opens the settings page of the app. Fails when it did not open.
  Future<ApiResult<void>> openSettings();
}
