import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../../../core/result/shared_live_result.dart';
import '../../domain/entities/home_banner.dart';
import '../../domain/repositories/banners_repository.dart';
import '../data_sources/banners_remote_data_source.dart';
import '../models/home_banner_model.dart';

/// Keeps one live banners listener for the app life and shares its latest
/// value with every subscriber.
class BannersRepositoryImpl implements BannersRepository {
  BannersRepositoryImpl(BannersRemoteDataSource dataSource)
    : _banners = SharedLiveResult(
        source: dataSource.watchBanners,
        toResult: _toResult,
      );

  final SharedLiveResult<BannersRaw, List<HomeBanner>> _banners;

  @override
  void startSync() => _banners.start();

  @override
  Stream<ApiResult<List<HomeBanner>>> watchBanners() => _banners.watch();

  static ApiResult<List<HomeBanner>> _toResult(BannersRaw raw) {
    final rows = _parseAll(raw.banners);
    if (rows.isEmpty && raw.fromCache) {
      return const ApiFailure(NetworkFailure());
    }
    rows.sort((a, b) {
      final byOrder = a.order.compareTo(b.order);
      return byOrder != 0 ? byOrder : a.banner.id.compareTo(b.banner.id);
    });
    return ApiSuccess([for (final row in rows) row.banner]);
  }

  /// Parses every doc, leaving out the ones that fail.
  static List<({HomeBanner banner, int order})> _parseAll(
    List<BannerDoc> docs,
  ) {
    final rows = <({HomeBanner banner, int order})>[];
    for (final doc in docs) {
      try {
        rows.add(homeBannerFromJson(doc.id, doc.data));
      } on FormatException {
        continue;
      } on TypeError {
        continue;
      }
    }
    return rows;
  }
}
