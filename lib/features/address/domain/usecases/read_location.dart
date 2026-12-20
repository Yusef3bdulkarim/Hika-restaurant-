import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/location_reading.dart';
import '../repositories/location_repository.dart';

/// Reads where the phone is now. `ask` is whether the system permission alert
/// can show.
class ReadLocation implements UseCase<LocationReading, ({bool ask})> {
  ReadLocation(this._repository);

  final LocationRepository _repository;

  @override
  Future<ApiResult<LocationReading>> call(({bool ask}) params) =>
      _repository.locate(ask: params.ask);
}
