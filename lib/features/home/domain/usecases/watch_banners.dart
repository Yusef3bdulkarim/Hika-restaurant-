import '../../../../core/result/api_result.dart';
import '../entities/home_banner.dart';
import '../repositories/banners_repository.dart';

/// Emits the latest active banners at once if loaded, then every change.
class WatchBanners {
  WatchBanners(this._repository);

  final BannersRepository _repository;

  Stream<ApiResult<List<HomeBanner>>> call() => _repository.watchBanners();
}
