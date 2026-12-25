import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../../domain/entities/receipt.dart';

/// Lets the customer choose the receipt picture with `image_picker`.
///
/// Returns where the chosen file is. The checks of the file are the
/// repository's. Any exception of the picker passes through untouched: the
/// repository maps it.
class ReceiptPickerDataSource {
  const ReceiptPickerDataSource(this._picker, {required this.platform});

  final ImagePicker _picker;
  final TargetPlatform platform;

  /// The picture is made smaller on the phone before the upload (X9).
  static const maxWidth = 1440.0;
  static const maxHeight = 3200.0;
  static const imageQuality = 80;

  /// Where the chosen picture is, or null when the gallery or the camera was
  /// closed without one.
  Future<String?> pick(ReceiptSource source) async {
    final file = await _picker.pickImage(
      source: switch (source) {
        ReceiptSource.gallery => ImageSource.gallery,
        ReceiptSource.camera => ImageSource.camera,
      },
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      imageQuality: imageQuality,
      requestFullMetadata: false,
    );
    return file?.path;
  }

  /// Where the picture chosen just before Android closed the app is, or null
  /// when there is none. Only Android can lose it, so iOS is not asked.
  ///
  /// The error the lost choice ended with is thrown, as [pick] would have.
  Future<String?> recoverLost() async {
    if (platform != TargetPlatform.android) return null;
    final lost = await _picker.retrieveLostData();
    if (lost.isEmpty) return null;
    final error = lost.exception;
    if (error != null) throw error;
    return lost.file?.path;
  }
}
