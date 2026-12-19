import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/delivery_place.dart';
import '../repositories/delivery_place_repository.dart';

/// Saves the delivery place of the given uid on the device.
class SaveDeliveryPlace
    implements UseCase<void, ({String uid, DeliveryPlace place})> {
  SaveDeliveryPlace(this._repository);

  final DeliveryPlaceRepository _repository;

  @override
  Future<ApiResult<void>> call(({String uid, DeliveryPlace place}) params) =>
      _repository.save(params.uid, params.place);
}
