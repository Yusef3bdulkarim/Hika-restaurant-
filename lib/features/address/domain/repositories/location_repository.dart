import '../../../../core/result/api_result.dart';
import '../entities/location_reading.dart';

abstract interface class LocationRepository {
  /// Reads where the phone is now. With [ask] the system permission alert can
  /// show, without it never. No good point in time, or any error, is a failure.
  Future<ApiResult<LocationReading>> locate({required bool ask});

  /// Opens [page] of the phone settings. Fails when it did not open.
  Future<ApiResult<void>> openSettings(LocationSettingsPage page);
}
