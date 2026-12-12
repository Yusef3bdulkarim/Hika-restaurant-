import '../../../../core/result/api_result.dart';
import '../entities/menu.dart';
import '../repositories/menu_repository.dart';

/// Emits the latest menu at once if there is one, then every change.
class WatchMenu {
  WatchMenu(this._repository);

  final MenuRepository _repository;

  Stream<ApiResult<Menu>> call() => _repository.watchMenu();
}
