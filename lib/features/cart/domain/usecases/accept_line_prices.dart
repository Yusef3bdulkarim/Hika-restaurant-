import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/cart.dart';
import '../repositories/cart_repository.dart';

/// Sets the new unit prices, by line key, and saves the cart.
/// See [Cart.withPrices].
class AcceptLinePrices
    implements
        UseCase<Cart, ({String uid, Cart cart, Map<String, int> prices})> {
  AcceptLinePrices(this._repository);

  final CartRepository _repository;

  @override
  Future<ApiResult<Cart>> call(
    ({String uid, Cart cart, Map<String, int> prices}) params,
  ) async {
    final next = params.cart.withPrices(params.prices);
    return switch (await _repository.save(params.uid, next)) {
      ApiSuccess() => ApiSuccess(next),
      ApiFailure(:final failure) => ApiFailure(failure),
    };
  }
}
