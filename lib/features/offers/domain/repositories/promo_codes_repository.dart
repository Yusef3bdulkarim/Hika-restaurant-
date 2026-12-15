import '../../../../core/result/api_result.dart';
import '../entities/promo_code.dart';

abstract interface class PromoCodesRepository {
  /// Starts the live public codes listener once for the app life. While it
  /// listens, emits the latest failure again if there is one, else does
  /// nothing; after the listener ended with an error, starts it again.
  void startSync();

  /// Emits the latest codes at once if loaded, then every change.
  /// Does not start the listener: values arrive only after [startSync].
  Stream<ApiResult<List<PromoCode>>> watchCodes();
}
