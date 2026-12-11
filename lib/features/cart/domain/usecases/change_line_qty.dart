import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/cart.dart';
import '../repositories/cart_repository.dart';

/// Sets the quantity of one line and saves the cart. See [Cart.withQty].
class ChangeLineQty
    implements UseCase<Cart, ({String uid, Cart cart, String key, int qty})> {
  ChangeLineQty(this._repository);

  final CartRepository _repository;

  @override
  Future<ApiResult<Cart>> call(
    ({String uid, Cart cart, String key, int qty}) params,
  ) async {
    final next = params.cart.withQty(params.key, params.qty);
    return switch (await _repository.save(params.uid, next)) {
      ApiSuccess() => ApiSuccess(next),
      ApiFailure(:final failure) => ApiFailure(failure),
    };
  }
}
