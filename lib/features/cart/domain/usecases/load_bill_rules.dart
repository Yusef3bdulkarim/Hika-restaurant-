import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/bill_rules.dart';
import '../repositories/cart_pricing_repository.dart';

/// The rules of the last answer kept for the given uid, or null when there is
/// none. Never fails: rules that cannot be read count as none, as before the
/// first answer. The bill then has no balance, no points and no code until the
/// server answers, and that answer brings them back.
class LoadBillRules implements UseCase<BillRules?, String> {
  LoadBillRules(this._repository);

  final CartPricingRepository _repository;

  @override
  Future<ApiResult<BillRules?>> call(String uid) async =>
      switch (await _repository.lastRules(uid)) {
        final ApiSuccess<BillRules?> rules => rules,
        ApiFailure() => const ApiSuccess(null),
      };
}
