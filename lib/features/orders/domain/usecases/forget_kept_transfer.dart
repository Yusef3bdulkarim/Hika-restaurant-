import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/kept_transfer_repository.dart';

/// Forgets the transfer kept on the phone for the given uid, once its order
/// does not wait any more (X4).
class ForgetKeptTransfer implements UseCase<void, String> {
  ForgetKeptTransfer(this._repository);

  final KeptTransferRepository _repository;

  @override
  Future<ApiResult<void>> call(String uid) => _repository.remove(uid);
}
