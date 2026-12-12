import '../../../../core/result/api_result.dart';
import '../entities/cart.dart';

abstract interface class CartRepository {
  /// The cart saved for [uid], or [Cart.empty] when there is none or it
  /// cannot be parsed (it is removed). Fails only when the read itself fails.
  Future<ApiResult<Cart>> load(String uid);

  /// Saves [cart] for [uid], replacing the saved one.
  Future<ApiResult<void>> save(String uid, Cart cart);
}
