import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/cart.dart';
import '../repositories/cart_repository.dart';

/// Stores a promo code on the cart, not validated, and saves the cart.
/// See [Cart.withPromoCode].
class SetPromoCode
    implements UseCase<Cart, ({String uid, Cart cart, String? code})> {
  SetPromoCode(this._repository);

  final CartRepository _repository;

  @override
  Future<ApiResult<Cart>> call(
    ({String uid, Cart cart, String? code}) params,
  ) async {
    final next = params.cart.withPromoCode(params.code);
    return switch (await _repository.save(params.uid, next)) {
      ApiSuccess() => ApiSuccess(next),
      ApiFailure(:final failure) => ApiFailure(failure),
    };
  }
}
