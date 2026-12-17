import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../../../core/result/shared_live_result.dart';
import '../../domain/entities/menu.dart';
import '../../domain/repositories/menu_repository.dart';
import '../data_sources/menu_remote_data_source.dart';
import '../mappers/menu_mapper.dart';

/// Keeps one live menu listener for the app life and shares its latest
/// value with every subscriber.
class MenuRepositoryImpl implements MenuRepository {
  MenuRepositoryImpl(MenuRemoteDataSource dataSource)
    : _menu = SharedLiveResult(
        source: dataSource.watchMenu,
        toResult: _toResult,
      );

  final SharedLiveResult<MenuRaw, Menu> _menu;

  @override
  void startSync() => _menu.start();

  @override
  Stream<ApiResult<Menu>> watchMenu() => _menu.watch();

  static ApiResult<Menu> _toResult(MenuRaw raw) {
    final menu = toMenu(
      categories: raw.categories,
      items: raw.items,
      meals: raw.meals,
    );
    if (menu.isEmpty && raw.fromCache) {
      return const ApiFailure(NetworkFailure());
    }
    return ApiSuccess(menu);
  }
}
