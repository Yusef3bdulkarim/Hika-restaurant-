import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/cart.dart';
import '../entities/cart_line.dart';
import '../repositories/cart_repository.dart';

/// Puts an edited line in the place of the old one and saves the cart. Returns
/// the saved cart and whether the line was merged or capped. See
/// [Cart.replace].
class ReplaceLine
    implements
        UseCase<
          CartReplace,
          ({String uid, Cart cart, String oldKey, CartLine line})
        > {
  ReplaceLine(this._repository);

  final CartRepository _repository;

  @override
  Future<ApiResult<CartReplace>> call(
    ({String uid, Cart cart, String oldKey, CartLine line}) params,
  ) async {
    final replaced = params.cart.replace(params.oldKey, params.line);
    return switch (await _repository.save(params.uid, replaced.cart)) {
      ApiSuccess() => ApiSuccess(replaced),
      ApiFailure(:final failure) => ApiFailure(failure),
    };
  }
}
