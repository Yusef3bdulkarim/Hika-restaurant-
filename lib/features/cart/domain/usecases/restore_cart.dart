import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/cart.dart';
import '../entities/cart_line.dart';
import '../repositories/cart_repository.dart';

/// Puts cleared lines back with the cart's current promo code and saves the
/// cart. A cart that has lines again is returned as it is, without a save.
class RestoreCart
    implements UseCase<Cart, ({String uid, Cart cart, List<CartLine> lines})> {
  RestoreCart(this._repository);

  final CartRepository _repository;

  @override
  Future<ApiResult<Cart>> call(
    ({String uid, Cart cart, List<CartLine> lines}) params,
  ) async {
    if (!params.cart.isEmpty) return ApiSuccess(params.cart);
    final next = Cart(lines: params.lines, promoCode: params.cart.promoCode);
    return switch (await _repository.save(params.uid, next)) {
      ApiSuccess() => ApiSuccess(next),
      ApiFailure(:final failure) => ApiFailure(failure),
    };
  }
}
