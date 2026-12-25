import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/receipt.dart';
import '../repositories/receipt_repository.dart';

/// The receipt picture chosen just before the system closed the app, or null
/// when there is none (X16).
class RecoverReceipt implements UseCase<ReceiptPicture?, NoParams> {
  RecoverReceipt(this._repository);

  final ReceiptRepository _repository;

  @override
  Future<ApiResult<ReceiptPicture?>> call(NoParams params) =>
      _repository.recoverLost();
}
