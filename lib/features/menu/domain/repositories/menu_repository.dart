import '../../../../core/result/api_result.dart';
import '../entities/menu.dart';

abstract interface class MenuRepository {
  /// Starts the live menu listener once for the app life. While it listens,
  /// emits the latest failure again if there is one, else does nothing; after
  /// the listener ended with an error, starts it again.
  void startSync();

  /// Emits the latest menu at once if there is one, then every change. Does
  /// not start the listener: values arrive only after [startSync].
  Stream<ApiResult<Menu>> watchMenu();
}
