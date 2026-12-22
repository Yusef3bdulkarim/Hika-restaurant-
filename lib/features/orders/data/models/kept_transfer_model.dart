import '../../../../core/utils/json_readers.dart';
import '../../domain/entities/kept_transfer.dart';
import '../../domain/entities/receipt.dart';

/// The stored form of [kept]: `{orderId, picture: {path, type} | null,
/// file: string | null, sender}`.
Map<String, dynamic> keptTransferToJson(KeptTransfer kept) => {
  'orderId': kept.orderId,
  'picture': switch (kept.picture) {
    null => null,
    final picture => {'path': picture.path, 'type': picture.type.name},
  },
  'file': kept.file,
  'sender': kept.sender,
};

/// A kept transfer read back from [json]. Every key must be there, even when
/// it holds null. A missing picture, file or sender key, an empty id, path or
/// file, or an unknown picture type throws [FormatException]; a missing id or
/// path, or a wrongly typed value, throws [TypeError].
KeptTransfer keptTransferFromJson(Object? json) {
  final map = json as Map<String, dynamic>;
  final picture = readPresent(map, 'picture');
  final file = readPresent(map, 'file');
  return KeptTransfer(
    orderId: readNonEmptyString(map, 'orderId'),
    picture: picture == null ? null : _pictureFromJson(picture),
    file: file == null ? null : readNonEmptyString(map, 'file'),
    sender: readPresent(map, 'sender') as String,
  );
}

ReceiptPicture _pictureFromJson(Object json) {
  final map = json as Map<String, dynamic>;
  return ReceiptPicture(
    path: readNonEmptyString(map, 'path'),
    type: readNamed(ReceiptType.values, map['type'], 'picture type'),
  );
}
