import '../../../../core/result/api_result.dart';
import '../entities/promo_code.dart';
import '../repositories/promo_codes_repository.dart';

/// Emits the latest public codes at once if loaded, then every change.
class WatchPromoCodes {
  WatchPromoCodes(this._repository);

  final PromoCodesRepository _repository;

  Stream<ApiResult<List<PromoCode>>> call() => _repository.watchCodes();
}
