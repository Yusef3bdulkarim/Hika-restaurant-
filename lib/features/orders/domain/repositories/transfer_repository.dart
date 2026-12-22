import '../../../../core/result/api_result.dart';
import '../entities/order_payment.dart';

/// The four calls about a transfer the restaurant waits for.
///
/// Each may answer a `ValidationFailure` with one of these keys:
/// `order`: `missing` · `notWaiting` · `holdOver` ·
/// `method`: `off` ·
/// `picture`: `missing`.
abstract interface class TransferRepository {
  /// Starts the upload of the receipt picture of [orderId]. Gives back the
  /// file name to upload to.
  Future<ApiResult<String>> startUpload(String orderId);

  /// Tells the restaurant the receipt of [orderId] was uploaded to [file],
  /// sent from [sender] when the customer gave one.
  Future<ApiResult<void>> submitReceipt({
    required String orderId,
    required String file,
    String? sender,
  });

  /// Switches the payment of the waiting order [orderId] to [method].
  Future<ApiResult<void>> changePayment({
    required String orderId,
    required PaymentMethod method,
  });

  /// Cancels the waiting order [orderId].
  Future<ApiResult<void>> cancelWaiting(String orderId);
}
