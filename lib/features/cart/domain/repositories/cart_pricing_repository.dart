import '../../../../core/result/api_result.dart';
import '../entities/cart.dart';
import '../entities/cart_bill.dart';
import '../entities/cart_preview.dart';

abstract interface class CartPricingRepository {
  /// Prices [cart] on the server. On success the preview is kept on the device
  /// for [uid], replacing the last one; when that write fails the preview is
  /// still returned.
  Future<ApiResult<CartPreview>> preview({
    required String uid,
    required Cart cart,
    required bool useBalance,
  });

  /// The last preview kept for [uid], or null when there is none or it cannot
  /// be parsed (it is removed). Fails only when the read itself fails.
  Future<ApiResult<PricedCart?>> lastPreview(String uid);
}
