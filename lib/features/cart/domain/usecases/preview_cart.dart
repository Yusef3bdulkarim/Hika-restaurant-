import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/cart.dart';
import '../entities/cart_preview.dart';
import '../repositories/cart_pricing_repository.dart';

/// Prices the cart on the server. Throws [ArgumentError] when the cart is
/// empty: it has no bill.
class PreviewCart
    implements
        UseCase<
          CartPreview,
          ({String uid, Cart cart, bool useBalance, String? areaId})
        > {
  PreviewCart(this._repository);

  final CartPricingRepository _repository;

  @override
  Future<ApiResult<CartPreview>> call(
    ({String uid, Cart cart, bool useBalance, String? areaId}) params,
  ) async {
    if (params.cart.isEmpty) {
      throw ArgumentError.value(params.cart, 'cart', 'must not be empty');
    }
    return _repository.preview(
      uid: params.uid,
      cart: params.cart,
      useBalance: params.useBalance,
      areaId: params.areaId,
    );
  }
}
