import '../../../../core/result/api_result.dart';
import '../entities/delivery_place.dart';

abstract interface class DeliveryPlaceRepository {
  /// The place saved on the device for [uid], or [NoPlace] when there is none
  /// or it cannot be parsed (it is removed). Fails only when the read itself
  /// fails.
  Future<ApiResult<DeliveryPlace>> load(String uid);

  /// Saves [place] on the device for [uid], replacing the saved one.
  Future<ApiResult<void>> save(String uid, DeliveryPlace place);
}
