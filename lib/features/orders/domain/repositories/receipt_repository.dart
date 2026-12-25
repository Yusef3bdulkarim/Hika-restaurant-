import '../../../../core/result/api_result.dart';
import '../entities/receipt.dart';

/// The receipt picture: chosen on the phone, then uploaded to its place.
abstract interface class ReceiptRepository {
  /// Lets the customer choose a picture from [source]. Null when the gallery
  /// or the camera was closed without one (X11).
  Future<ApiResult<ReceiptPicture?>> pick(ReceiptSource source);

  /// The picture chosen just before the system closed the app, or null when
  /// there is none (X16).
  Future<ApiResult<ReceiptPicture?>> recoverLost();

  /// Whether [picture] is still on the phone: the system may clear it (X15).
  Future<bool> isStillThere(ReceiptPicture picture);

  /// Uploads [picture] of [orderId] under [file], the name the server gave.
  ///
  /// Emits the sent fraction, from 0 to 1, and ends once the upload is done.
  /// A failure is the last item. Cancelling the subscription stops the
  /// upload.
  Stream<ApiResult<double>> upload({
    required String uid,
    required String orderId,
    required String file,
    required ReceiptPicture picture,
  });
}
