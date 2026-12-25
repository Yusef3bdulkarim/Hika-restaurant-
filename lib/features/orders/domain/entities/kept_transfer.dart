import 'package:equatable/equatable.dart';

import 'receipt.dart';

/// What the phone keeps, per account, about the order that waits for its
/// transfer (X4). All of it goes when the order does not wait any more.
///
/// [toString] never shows the [sender] or the picture's path: a printed state
/// in a debug build must not leak them.
final class KeptTransfer extends Equatable {
  const KeptTransfer({
    required this.orderId,
    required this.picture,
    required this.file,
    required this.sender,
  });

  final String orderId;

  /// The chosen receipt picture, null until one was chosen.
  final ReceiptPicture? picture;

  /// The file name the picture was uploaded to, set only once it was
  /// uploaded.
  final String? file;

  /// The sender as the customer typed it, empty when nothing was typed.
  final String sender;

  @override
  List<Object?> get props => [orderId, picture, file, sender];

  @override
  String toString() =>
      'KeptTransfer(orderId: $orderId, hasPicture: ${picture != null}, '
      'isUploaded: ${file != null})';
}
