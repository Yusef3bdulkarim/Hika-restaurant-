import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/transfer_repository.dart';

/// Cancels the waiting order with the given id.
class CancelWaitingOrder implements UseCase<void, String> {
  CancelWaitingOrder(this._repository);

  final TransferRepository _repository;

  @override
  Future<ApiResult<void>> call(String orderId) =>
      _repository.cancelWaiting(orderId);
}
