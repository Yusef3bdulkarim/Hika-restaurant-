import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/cart.dart';
import '../entities/cart_line.dart';
import '../repositories/cart_repository.dart';

/// Adds a line to the cart and saves it. Returns the saved cart and whether
/// the line's quantity was capped. On a save failure nothing is returned but
/// the failure.
class AddToCart
    implements UseCase<CartAdd, ({String uid, Cart cart, CartLine line})> {
  AddToCart(this._repository);

  final CartRepository _repository;

  @override
  Future<ApiResult<CartAdd>> call(
    ({String uid, Cart cart, CartLine line}) params,
  ) async {
    final added = params.cart.add(params.line);
    return switch (await _repository.save(params.uid, added.cart)) {
      ApiSuccess() => ApiSuccess(added),
      ApiFailure(:final failure) => ApiFailure(failure),
    };
  }
}
