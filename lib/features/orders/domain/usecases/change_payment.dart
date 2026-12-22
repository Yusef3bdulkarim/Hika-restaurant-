import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/order_payment.dart';
import '../repositories/transfer_repository.dart';

/// Switches the payment of a waiting order.
class ChangePayment
    implements UseCase<void, ({String orderId, PaymentMethod method})> {
  ChangePayment(this._repository);

  final TransferRepository _repository;

  @override
  Future<ApiResult<void>> call(
    ({String orderId, PaymentMethod method}) params,
  ) =>
      _repository.changePayment(orderId: params.orderId, method: params.method);
}
