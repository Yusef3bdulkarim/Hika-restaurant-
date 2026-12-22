import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/receipt.dart';
import '../repositories/receipt_repository.dart';

/// Lets the customer choose the receipt picture from the given source. Null
/// when nothing was chosen.
class PickReceipt implements UseCase<ReceiptPicture?, ReceiptSource> {
  PickReceipt(this._repository);

  final ReceiptRepository _repository;

  @override
  Future<ApiResult<ReceiptPicture?>> call(ReceiptSource source) =>
      _repository.pick(source);
}
