import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/transfer_repository.dart';

/// Starts the receipt upload of the order with the given id and gives back
/// the file name to upload to.
class StartReceiptUpload implements UseCase<String, String> {
  StartReceiptUpload(this._repository);

  final TransferRepository _repository;

  @override
  Future<ApiResult<String>> call(String orderId) =>
      _repository.startUpload(orderId);
}
