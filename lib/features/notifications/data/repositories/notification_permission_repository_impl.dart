import 'package:firebase_core/firebase_core.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/firebase/firebase_failure_mapper.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/entities/notification_permission.dart';
import '../../domain/repositories/notification_permission_repository.dart';
import '../data_sources/notification_permission_data_source.dart';

class NotificationPermissionRepositoryImpl
    implements NotificationPermissionRepository {
  const NotificationPermissionRepositoryImpl(this._dataSource);

  final NotificationPermissionDataSource _dataSource;

  @override
  Future<ApiResult<NotificationPermission>> status() =>
      _guard(_dataSource.status);

  @override
  Future<ApiResult<NotificationPermission>> request() =>
      _guard(_dataSource.request);

  @override
  Future<ApiResult<void>> openSettings() async {
    try {
      final isOpen = await _dataSource.openSettings();
      return isOpen
          ? const ApiSuccess(null)
          : const ApiFailure(LaunchFailure());
    } on Exception {
      return const ApiFailure(LaunchFailure());
    }
  }

  static Future<ApiResult<NotificationPermission>> _guard(
    Future<NotificationPermission> Function() call,
  ) async {
    try {
      return ApiSuccess(await call());
    } on FirebaseException catch (e) {
      return ApiFailure(mapFirebaseException(e));
    } on Exception {
      return const ApiFailure(ServerFailure());
    }
  }
}
