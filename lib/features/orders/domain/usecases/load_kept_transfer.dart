import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/kept_transfer.dart';
import '../repositories/kept_transfer_repository.dart';
import '../repositories/receipt_repository.dart';

/// The transfer kept on the phone for the given uid, or null.
///
/// A picture that is gone from the phone and was not uploaded is left out:
/// the box is empty again, with no error (X15). An uploaded one stays as it
/// is, the upload is done whatever the phone cleared.
class LoadKeptTransfer implements UseCase<KeptTransfer?, String> {
  LoadKeptTransfer(this._keptTransferRepository, this._receiptRepository);

  final KeptTransferRepository _keptTransferRepository;
  final ReceiptRepository _receiptRepository;

  @override
  Future<ApiResult<KeptTransfer?>> call(String uid) async {
    final loaded = await _keptTransferRepository.load(uid);
    return switch (loaded) {
      ApiFailure(:final failure) => ApiFailure(failure),
      ApiSuccess(data: null) => const ApiSuccess(null),
      ApiSuccess(data: final kept?) => ApiSuccess(await _checked(kept)),
    };
  }

  Future<KeptTransfer> _checked(KeptTransfer kept) async {
    final picture = kept.picture;
    if (picture == null || kept.file != null) return kept;
    if (await _receiptRepository.isStillThere(picture)) return kept;
    return KeptTransfer(
      orderId: kept.orderId,
      picture: null,
      file: null,
      sender: kept.sender,
    );
  }
}
