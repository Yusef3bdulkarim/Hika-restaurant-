import '../../../../core/result/api_result.dart';
import '../entities/kept_transfer.dart';

/// The order that waits for its transfer, kept on the phone per account (X4).
abstract interface class KeptTransferRepository {
  /// The transfer kept for [uid], or null when nothing is kept or the kept
  /// value cannot be read (it is removed). Fails only when the read itself
  /// fails.
  Future<ApiResult<KeptTransfer?>> load(String uid);

  /// Keeps [kept] for [uid], replacing the kept one.
  Future<ApiResult<void>> save(String uid, KeptTransfer kept);

  /// Forgets the transfer of [uid]. Nothing kept is not a failure.
  Future<ApiResult<void>> remove(String uid);
}
