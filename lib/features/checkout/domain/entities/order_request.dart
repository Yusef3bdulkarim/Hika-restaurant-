import 'package:equatable/equatable.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';

/// The numbers of the bill as the customer saw them, so the server can tell
/// whether anything moved (02 W5).
final class SeenBill extends Equatable {
  const SeenBill({
    required this.discount,
    required this.deliveryFee,
    required this.balance,
  });

  /// The code discount, 0 when no code was applied, or it was not checked yet.
  final int discount;

  /// What the customer pays for the delivery: 0 when free, null when there is
  /// no fee to add (pickup, or an area whose fee is told by phone).
  final int? deliveryFee;

  /// The balance taken off the bill, 0 when none was used.
  final int balance;

  @override
  List<Object?> get props => [discount, deliveryFee, balance];
}

/// The order exactly as the customer saw it, ready for `placeOrder` (U6-U8).
///
/// [toString] never shows the phone: a printed state in a debug build must
/// not leak it.
final class OrderRequest extends Equatable {
  OrderRequest({
    required this.id,
    required List<CartLine> lines,
    required this.promoCode,
    required this.useBalance,
    required this.method,
    required this.addressId,
    required this.time,
    required this.phone,
    required this.payment,
    required this.seen,
  }) : lines = List.unmodifiable(lines);

  /// The id chosen before the order is sent (U1).
  final String id;

  /// The billed lines only, at the price the bill showed.
  final List<CartLine> lines;

  /// The code the bill applied, or one that was not checked yet. Null when
  /// there is none, or when it gives nothing.
  final String? promoCode;

  /// True only when the bill took balance off.
  final bool useBalance;
  final CheckoutMethod method;

  /// The saved address for a delivery, null for a pickup.
  final String? addressId;

  /// Never [NoTime]: a draft without a time cannot be confirmed.
  final TimeChoice time;

  /// Cleaned as at sign-up.
  final String phone;
  final PaymentMethod payment;
  final SeenBill seen;

  @override
  List<Object?> get props => [
    id,
    lines,
    promoCode,
    useBalance,
    method,
    addressId,
    time,
    phone,
    payment,
    seen,
  ];

  @override
  String toString() =>
      'OrderRequest($id, lines: ${lines.length}, $method, '
      'hasAddress: ${addressId != null}, $time, $payment, $seen)';
}
