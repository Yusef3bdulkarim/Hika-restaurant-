import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/cart.dart';
import '../entities/cart_line.dart';
import '../repositories/cart_repository.dart';

/// The lines and the code of a cancelled order, and the cart they go back to.
typedef ReturnLinesParams = ({
  String uid,
  Cart cart,
  List<CartLine> lines,
  String? promoCode,
  bool onlyIfEmpty,
});

/// Puts the lines of a cancelled order back in the cart, in their order, and
/// saves it once. Each line is a [Cart.add]: the same line joins the one in
/// the cart up to [maxLineQty] with the order's price.
///
/// The code comes back only into a cart with no lines and no code. With
/// `onlyIfEmpty` a cart with lines is left as it is: the result is null and
/// nothing is saved.
class ReturnLines implements UseCase<Cart?, ReturnLinesParams> {
  ReturnLines(this._repository);

  final CartRepository _repository;

  @override
  Future<ApiResult<Cart?>> call(ReturnLinesParams params) async {
    final cart = params.cart;
    if (params.onlyIfEmpty && !cart.isEmpty) return const ApiSuccess(null);
    var next = cart.isEmpty && cart.promoCode == null
        ? cart.withPromoCode(params.promoCode)
        : cart;
    for (final line in params.lines) {
      next = next.add(line).cart;
    }
    return switch (await _repository.save(params.uid, next)) {
      ApiSuccess() => ApiSuccess(next),
      ApiFailure(:final failure) => ApiFailure(failure),
    };
  }
}
