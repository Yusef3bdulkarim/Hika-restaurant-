import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/entities/location_reading.dart';
import '../../domain/repositories/location_repository.dart';
import '../data_sources/location_data_source.dart';

class LocationRepositoryImpl implements LocationRepository {
  const LocationRepositoryImpl(this._dataSource);

  final LocationDataSource _dataSource;

  @override
  Future<ApiResult<LocationReading>> locate({required bool ask}) async {
    try {
      return ApiSuccess(await _dataSource.locate(ask: ask));
    } on Exception {
      return const ApiFailure(ServerFailure());
    }
  }

  @override
  Future<ApiResult<void>> openSettings(LocationSettingsPage page) async {
    try {
      final isOpen = await _dataSource.openSettings(page);
      return isOpen
          ? const ApiSuccess(null)
          : const ApiFailure(LaunchFailure());
    } on Exception {
      return const ApiFailure(LaunchFailure());
    }
  }
}
