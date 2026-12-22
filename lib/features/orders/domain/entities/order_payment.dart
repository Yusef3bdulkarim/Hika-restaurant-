import 'package:equatable/equatable.dart';

enum PaymentMethod { cash, vodafoneCash, instapay }

/// The account the customer transfers to.
///
/// [toString] never shows the number, address, name or link: a printed state
/// in a debug build must not leak them.
sealed class TransferAccount extends Equatable {
  const TransferAccount();
}

final class VodafoneCashAccount extends TransferAccount {
  const VodafoneCashAccount({required this.number, required this.name});

  final String number;
  final String name;

  @override
  List<Object?> get props => [number, name];

  @override
  String toString() => 'VodafoneCashAccount()';
}

final class InstapayAccount extends TransferAccount {
  const InstapayAccount({required this.address, required this.name, this.link});

  final String address;
  final String name;

  /// An `https` payment link, null when the account has none.
  final String? link;

  @override
  List<Object?> get props => [address, name, link];

  @override
  String toString() => 'InstapayAccount(hasLink: ${link != null})';
}

/// How the order is paid.
sealed class OrderPayment extends Equatable {
  const OrderPayment();
}

final class CashPayment extends OrderPayment {
  const CashPayment();

  @override
  List<Object?> get props => [];
}

/// A transfer the restaurant waits for until [holdUntil].
final class TransferPayment extends OrderPayment {
  const TransferPayment({
    required this.method,
    required this.account,
    required this.holdUntil,
    required this.reviewMinutes,
    required this.isHoldExtended,
    required this.uploadFile,
    required this.isReceiptSent,
  });

  /// [PaymentMethod.vodafoneCash] or [PaymentMethod.instapay].
  final PaymentMethod method;
  final TransferAccount account;

  /// When the hold on the order ends.
  final DateTime holdUntil;

  /// How long the review of a receipt takes.
  final int reviewMinutes;

  /// Whether the restaurant gave the customer more time.
  final bool isHoldExtended;

  /// The file name the receipt picture goes to, null until the upload started.
  final String? uploadFile;

  /// Whether the customer sent the receipt.
  final bool isReceiptSent;

  @override
  List<Object?> get props => [
    method,
    account,
    holdUntil,
    reviewMinutes,
    isHoldExtended,
    uploadFile,
    isReceiptSent,
  ];
}
