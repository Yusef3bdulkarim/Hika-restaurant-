import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/cart.dart';
import '../repositories/cart_repository.dart';

/// Saves [Cart.empty] for the given uid: no lines and no promo code. For a
/// cart that was ordered, so nothing of it is kept.
class EmptyCart implements UseCase<Cart, String> {
  EmptyCart(this._repository);

  final CartRepository _repository;

  @override
  Future<ApiResult<Cart>> call(String uid) async =>
      switch (await _repository.save(uid, Cart.empty)) {
        ApiSuccess() => const ApiSuccess(Cart.empty),
        ApiFailure(:final failure) => ApiFailure(failure),
      };
}
