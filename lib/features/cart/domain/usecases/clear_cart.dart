import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/cart.dart';
import '../repositories/cart_repository.dart';

/// Removes every line and saves the cart. The promo code stays.
class ClearCart implements UseCase<Cart, ({String uid, Cart cart})> {
  ClearCart(this._repository);

  final CartRepository _repository;

  @override
  Future<ApiResult<Cart>> call(({String uid, Cart cart}) params) async {
    final next = Cart(promoCode: params.cart.promoCode);
    return switch (await _repository.save(params.uid, next)) {
      ApiSuccess() => ApiSuccess(next),
      ApiFailure(:final failure) => ApiFailure(failure),
    };
  }
}
