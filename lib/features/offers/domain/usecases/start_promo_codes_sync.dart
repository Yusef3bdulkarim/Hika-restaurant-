import '../repositories/promo_codes_repository.dart';

/// Starts the shared live codes listener (app start, retry after an error).
class StartPromoCodesSync {
  StartPromoCodesSync(this._repository);

  final PromoCodesRepository _repository;

  void call() => _repository.startSync();
}
