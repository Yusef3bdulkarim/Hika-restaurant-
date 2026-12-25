import 'dart:async';

import '../../../../core/result/api_result.dart';
import '../entities/receipt.dart';
import '../repositories/receipt_repository.dart';
import '../repositories/transfer_repository.dart';

/// Uploads the receipt picture of an order under a new name from the server.
///
/// Emits [UploadProgress] while it goes on, then [UploadDone] with the name.
/// A failure, of the name or of the upload, is the last item. Cancelling the
/// subscription stops the upload, also while the name is asked.
class UploadReceipt {
  UploadReceipt(this._transferRepository, this._receiptRepository);

  final TransferRepository _transferRepository;
  final ReceiptRepository _receiptRepository;

  Stream<ApiResult<UploadStep>> call(
    ({String uid, String orderId, ReceiptPicture picture}) params,
  ) =>
      Stream.fromFuture(_transferRepository.startUpload(params.orderId))
          .asyncExpand(
            (started) => switch (started) {
              ApiFailure(:final failure) => Stream.value(ApiFailure(failure)),
              ApiSuccess(data: final file) => _upload(params, file),
            },
          );

  Stream<ApiResult<UploadStep>> _upload(
    ({String uid, String orderId, ReceiptPicture picture}) params,
    String file,
  ) {
    var failed = false;
    return _receiptRepository
        .upload(
          uid: params.uid,
          orderId: params.orderId,
          file: file,
          picture: params.picture,
        )
        .transform(
          StreamTransformer<
            ApiResult<double>,
            ApiResult<UploadStep>
          >.fromHandlers(
            handleData: (result, sink) {
              if (failed) return;
              switch (result) {
                case ApiSuccess(data: final fraction):
                  sink.add(ApiSuccess(UploadProgress(fraction)));
                case ApiFailure(:final failure):
                  // Closing ends the stream and cancels the upload.
                  failed = true;
                  sink
                    ..add(ApiFailure(failure))
                    ..close();
              }
            },
            handleDone: (sink) {
              if (failed) return;
              sink
                ..add(ApiSuccess(UploadDone(file)))
                ..close();
            },
          ),
        );
  }
}
