import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/entities/delivery_place.dart';
import '../../domain/repositories/delivery_place_repository.dart';
import '../data_sources/delivery_place_local_data_source.dart';
import '../models/delivery_place_model.dart';

class DeliveryPlaceRepositoryImpl implements DeliveryPlaceRepository {
  const DeliveryPlaceRepositoryImpl(this._dataSource);

  final DeliveryPlaceLocalDataSource _dataSource;

  @override
  Future<ApiResult<DeliveryPlace>> load(String uid) async {
    final DeliveryPlace? place;
    try {
      final json = await _dataSource.read(uid);
      if (json == null) return const ApiSuccess(NoPlace());
      place = _parse(json);
    } on CacheException catch (e) {
      // A stored value that is not JSON is a bad value, not a failed read.
      if (e.cause is! FormatException) return const ApiFailure(CacheFailure());
      return _dropBadValue(uid);
    }
    return place == null ? _dropBadValue(uid) : ApiSuccess(place);
  }

  @override
  Future<ApiResult<void>> save(String uid, DeliveryPlace place) async {
    try {
      await _dataSource.write(uid, deliveryPlaceToJson(place));
      return const ApiSuccess(null);
    } on CacheException {
      return const ApiFailure(CacheFailure());
    }
  }

  /// Removes a stored place that cannot be parsed, as if there was none. A
  /// failed remove changes nothing for the caller.
  Future<ApiResult<DeliveryPlace>> _dropBadValue(String uid) async {
    try {
      await _dataSource.remove(uid);
    } on CacheException {
      // The next save replaces the bad value anyway.
    }
    return const ApiSuccess(NoPlace());
  }

  /// The place in [json], or `null` when it does not parse.
  static DeliveryPlace? _parse(Object json) {
    try {
      return deliveryPlaceFromJson(json);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }
}
