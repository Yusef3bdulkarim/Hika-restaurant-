import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/kept_transfer.dart';
import '../repositories/kept_transfer_repository.dart';

/// Keeps the waiting transfer of the given uid on the phone (X4).
class SaveKeptTransfer
    implements UseCase<void, ({String uid, KeptTransfer kept})> {
  SaveKeptTransfer(this._repository);

  final KeptTransferRepository _repository;

  @override
  Future<ApiResult<void>> call(({String uid, KeptTransfer kept}) params) =>
      _repository.save(params.uid, params.kept);
}
