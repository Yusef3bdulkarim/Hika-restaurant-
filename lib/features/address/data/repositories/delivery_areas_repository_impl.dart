import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../../../core/result/shared_live_result.dart';
import '../../domain/entities/delivery_area.dart';
import '../../domain/repositories/delivery_areas_repository.dart';
import '../data_sources/delivery_areas_remote_data_source.dart';
import '../models/delivery_area_model.dart';

/// Keeps one live areas listener for the app life and shares its latest value
/// with every subscriber.
class DeliveryAreasRepositoryImpl implements DeliveryAreasRepository {
  DeliveryAreasRepositoryImpl(DeliveryAreasRemoteDataSource dataSource)
    : _areas = SharedLiveResult(
        source: dataSource.watchAreas,
        toResult: _toResult,
      );

  final SharedLiveResult<DeliveryAreasRaw, List<DeliveryArea>> _areas;

  @override
  void startSync() => _areas.start();

  @override
  Stream<ApiResult<List<DeliveryArea>>> watchAreas() => _areas.watch();

  static ApiResult<List<DeliveryArea>> _toResult(DeliveryAreasRaw raw) {
    final areas = _parseAll(raw.areas);
    if (areas.isEmpty && raw.fromCache) {
      return const ApiFailure(NetworkFailure());
    }
    return ApiSuccess(areas);
  }

  /// Parses every doc, leaving out the ones that fail.
  static List<DeliveryArea> _parseAll(List<DeliveryAreaDoc> docs) {
    final areas = <DeliveryArea>[];
    for (final doc in docs) {
      try {
        areas.add(deliveryAreaFromJson(doc.id, doc.data));
      } on FormatException {
        continue;
      } on TypeError {
        continue;
      }
    }
    return areas;
  }
}
