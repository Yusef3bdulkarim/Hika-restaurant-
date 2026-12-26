import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/cart_preview.dart';
import '../repositories/cart_pricing_repository.dart';

/// The last answer kept for the given uid, or null when there is none: the
/// rules of the bill are in it, with the delivery fee the customer knows. Never
/// fails: an answer that cannot be read counts as none, as before the first
/// one. The bill then has no balance, no points and no code until the server
/// answers, and that answer brings them back.
class LoadBillRules implements UseCase<PricedCart?, String> {
  LoadBillRules(this._repository);

  final CartPricingRepository _repository;

  @override
  Future<ApiResult<PricedCart?>> call(String uid) async =>
      switch (await _repository.lastPreview(uid)) {
        final ApiSuccess<PricedCart?> last => last,
        ApiFailure() => const ApiSuccess(null),
      };
}
