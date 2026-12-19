import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/delivery_place.dart';
import '../repositories/delivery_place_repository.dart';

/// Loads the delivery place saved on the device for the given uid.
class LoadDeliveryPlace implements UseCase<DeliveryPlace, String> {
  LoadDeliveryPlace(this._repository);

  final DeliveryPlaceRepository _repository;

  @override
  Future<ApiResult<DeliveryPlace>> call(String uid) => _repository.load(uid);
}
