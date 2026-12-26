import '../../../../core/result/api_result.dart';
import '../entities/bill_rules.dart';
import '../entities/cart.dart';
import '../entities/cart_bill.dart';
import '../entities/cart_preview.dart';

abstract interface class CartPricingRepository {
  /// Prices [cart] on the server, delivered to [areaId], null when no area is
  /// chosen. An answer about another area is a failure. On success the preview
  /// is kept on the device for [uid], replacing the last one; when that write
  /// fails the preview is still returned.
  Future<ApiResult<CartPreview>> preview({
    required String uid,
    required Cart cart,
    required bool useBalance,
    required String? areaId,
  });

  /// The last preview kept for [uid], or null when there is none or it cannot
  /// be parsed (it is removed). Fails only when the read itself fails.
  Future<ApiResult<PricedCart?>> lastPreview(String uid);

  /// The rules in the last preview kept for [uid], null and failing as
  /// [lastPreview].
  Future<ApiResult<BillRules?>> lastRules(String uid);
}
