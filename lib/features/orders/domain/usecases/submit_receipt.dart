import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/transfer_repository.dart';

/// Tells the restaurant the receipt of an order was uploaded.
class SubmitReceipt
    implements UseCase<void, ({String orderId, String file, String? sender})> {
  SubmitReceipt(this._repository);

  final TransferRepository _repository;

  @override
  Future<ApiResult<void>> call(
    ({String orderId, String file, String? sender}) params,
  ) => _repository.submitReceipt(
    orderId: params.orderId,
    file: params.file,
    sender: params.sender,
  );
}
