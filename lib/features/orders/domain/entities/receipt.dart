import 'package:equatable/equatable.dart';

/// Where the customer takes the receipt picture from.
enum ReceiptSource { gallery, camera }

/// The two picture types the receipt may be (X10).
enum ReceiptType { jpeg, png }

/// A receipt picture kept on the phone, ready to upload.
///
/// [toString] never shows the [path]: a printed state in a debug build must
/// not leak where the customer's files are.
final class ReceiptPicture extends Equatable {
  const ReceiptPicture({required this.path, required this.type});

  /// Where the picture is on the phone.
  final String path;
  final ReceiptType type;

  @override
  List<Object?> get props => [path, type];

  @override
  String toString() => 'ReceiptPicture(type: ${type.name})';
}

/// One step of a receipt upload.
sealed class UploadStep extends Equatable {
  const UploadStep();
}

/// The upload goes on: [fraction] of the picture was sent, from 0 to 1.
final class UploadProgress extends UploadStep {
  const UploadProgress(this.fraction);

  final double fraction;

  @override
  List<Object?> get props => [fraction];
}

/// The picture was uploaded to [file], the name the server gave it.
final class UploadDone extends UploadStep {
  const UploadDone(this.file);

  final String file;

  @override
  List<Object?> get props => [file];
}
