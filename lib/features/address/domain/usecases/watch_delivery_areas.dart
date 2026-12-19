import '../../../../core/result/api_result.dart';
import '../entities/delivery_area.dart';
import '../repositories/delivery_areas_repository.dart';

/// Emits the latest delivery areas at once if loaded, then every change.
class WatchDeliveryAreas {
  WatchDeliveryAreas(this._repository);

  final DeliveryAreasRepository _repository;

  Stream<ApiResult<List<DeliveryArea>>> call() => _repository.watchAreas();
}
