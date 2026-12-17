import '../../../../core/result/api_result.dart';
import '../entities/home_banner.dart';

abstract interface class BannersRepository {
  /// Starts the live banners listener once for the app life. While it
  /// listens, emits the latest failure again if there is one, else does
  /// nothing; after the listener ended with an error, starts it again.
  void startSync();

  /// Emits the latest banners at once if loaded, in display order, then every
  /// change. Does not start the listener: values arrive only after
  /// [startSync].
  Stream<ApiResult<List<HomeBanner>>> watchBanners();
}
