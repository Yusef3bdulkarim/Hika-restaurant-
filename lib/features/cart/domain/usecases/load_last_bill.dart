import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/cart.dart';
import '../entities/cart_bill.dart';
import '../entities/cart_preview.dart';
import '../repositories/cart_pricing_repository.dart';

/// The bill of the cart without the server: the last preview when it priced
/// the same cart, balance choice and area, else the items total from the device.
/// Never fails: a last preview that cannot be read counts as none.
class LoadLastBill
    implements
        UseCase<
          CartBill,
          ({String uid, Cart cart, bool useBalance, String? areaId})
        > {
  LoadLastBill(this._repository);

  final CartPricingRepository _repository;

  @override
  Future<ApiResult<CartBill>> call(
    ({String uid, Cart cart, bool useBalance, String? areaId}) params,
  ) async {
    final last = switch (await _repository.lastPreview(params.uid)) {
      ApiSuccess(:final data) => data,
      ApiFailure() => null,
    };
    if (last != null &&
        last.cart == params.cart &&
        last.useBalance == params.useBalance &&
        last.areaId == params.areaId) {
      return ApiSuccess(FullBill(preview: last.preview));
    }
    return ApiSuccess(_localBill(params.cart, last?.preview));
  }

  LocalBill _localBill(Cart cart, CartPreview? preview) {
    var subtotal = 0;
    final unavailable = <String, LineStatus>{};
    for (final line in cart.lines) {
      final status = preview?.lines[line.key];
      if (status == null || status.isBilled) {
        subtotal += line.unitPrice * line.qty;
      } else {
        unavailable[line.key] = status;
      }
    }
    return LocalBill(subtotal: subtotal, unavailable: unavailable);
  }
}
