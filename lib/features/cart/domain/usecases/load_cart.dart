import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/cart.dart';
import '../repositories/cart_repository.dart';

/// Loads the cart saved for the given uid.
class LoadCart implements UseCase<Cart, String> {
  LoadCart(this._repository);

  final CartRepository _repository;

  @override
  Future<ApiResult<Cart>> call(String uid) => _repository.load(uid);
}
