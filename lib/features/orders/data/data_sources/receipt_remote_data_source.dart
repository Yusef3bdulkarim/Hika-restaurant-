import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';

import '../../../../core/firebase/storage_provider.dart';
import '../../domain/entities/receipt.dart';

/// Puts the receipt picture in Storage. Errors pass through untouched: the
/// repository maps them.
class ReceiptRemoteDataSource {
  const ReceiptRemoteDataSource(this._storageProvider);

  final StorageProvider _storageProvider;

  /// Starts the upload of [picture] to `receipts/{uid}/{orderId}/{file}`, the
  /// place `storage.rules` opens. The rule takes JPEG and PNG only, so the
  /// content type is always set.
  UploadTask putReceipt({
    required String uid,
    required String orderId,
    required String file,
    required ReceiptPicture picture,
  }) {
    return _storageProvider.instance
        .ref('receipts/$uid/$orderId/$file')
        .putFile(
          File(picture.path),
          SettableMetadata(
            contentType: switch (picture.type) {
              ReceiptType.jpeg => 'image/jpeg',
              ReceiptType.png => 'image/png',
            },
          ),
        );
  }
}
