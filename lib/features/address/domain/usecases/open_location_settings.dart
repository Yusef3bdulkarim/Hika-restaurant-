import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/location_reading.dart';
import '../repositories/location_repository.dart';

/// Opens the given page of the phone settings.
class OpenLocationSettings implements UseCase<void, LocationSettingsPage> {
  OpenLocationSettings(this._repository);

  final LocationRepository _repository;

  @override
  Future<ApiResult<void>> call(LocationSettingsPage page) =>
      _repository.openSettings(page);
}
