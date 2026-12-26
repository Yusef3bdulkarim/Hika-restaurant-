import 'package:equatable/equatable.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';

enum OrderStatus {
  awaitingReceipt,
  received,
  underReview,
  receiptRejected,
  preparing,
  onTheWay,
  ready,
  delivered,
  cancelled,
}

/// Who cancelled the order: the [customer], or the [hold] that ended.
enum CancelledBy { customer, hold }

/// Where the order goes.
///
/// [toString] never shows the address: a printed state in a debug build must
/// not leak it.
sealed class OrderPlace extends Equatable {
  const OrderPlace();
}

/// Delivered to the customer's address in [areaName].
final class DeliveredTo extends OrderPlace {
  const DeliveredTo({required this.areaName, required this.description});

  final String areaName;
  final String description;

  @override
  List<Object?> get props => [areaName, description];

  @override
  String toString() => 'DeliveredTo(areaName: $areaName)';
}

final class PickedUp extends OrderPlace {
  const PickedUp();

  @override
  List<Object?> get props => [];
}

/// When the order is expected. A null time on the order means the restaurant
/// tells the customer by phone.
sealed class OrderTime extends Equatable {
  const OrderTime();
}

/// As soon as possible, expected at [at].
final class ExpectedAt extends OrderTime {
  const ExpectedAt({required this.at});

  final DateTime at;

  @override
  List<Object?> get props => [at];
}

/// A booked slot [from] one time [to] another.
final class BookedFor extends OrderTime {
  const BookedFor({required this.from, required this.to});

  final DateTime from;
  final DateTime to;

  @override
  List<Object?> get props => [from, to];
}

/// The order was sent while the restaurant was closed: it calls the customer
/// after it opens, to set the fee and the time.
final class WaitsForOpening extends Equatable {
  const WaitsForOpening({required this.opensAt});

  /// The next opening. Null when the restaurant was closed by hand, so no
  /// opening time is known.
  final DateTime? opensAt;

  @override
  List<Object?> get props => [opensAt];
}

/// A stored order of the customer. Amounts are whole pounds.
final class Order extends Equatable {
  Order({
    required this.id,
    required this.number,
    required this.status,
    required this.createdAt,
    required this.place,
    required this.time,
    required List<CartLine> lines,
    required this.promoCode,
    required this.total,
    required this.deliveryFee,
    required this.points,
    required this.payment,
    required this.cancelledBy,
    this.waitsForOpening,
  }) : lines = List.unmodifiable(lines);

  final String id;

  /// The number the customer sees, like 9001.
  final int number;
  final OrderStatus status;
  final DateTime createdAt;
  final OrderPlace place;

  /// Null when the time is told by phone.
  final OrderTime? time;

  /// The ordered lines, in cart order.
  final List<CartLine> lines;

  /// Null when no code was applied.
  final String? promoCode;

  /// What the customer pays.
  final int total;

  /// 0 when the delivery is free, null when there is no fee (pickup, by phone).
  final int? deliveryFee;

  /// Null when the order earns no points.
  final Points? points;
  final OrderPayment payment;

  /// Null while the order is not cancelled.
  final CancelledBy? cancelledBy;

  /// Null when the order did not have to wait for the opening, and on an order
  /// stored before this field existed. Written once: it stays after the
  /// restaurant sets the fee or the order is cancelled.
  final WaitsForOpening? waitsForOpening;

  @override
  List<Object?> get props => [
    id,
    number,
    status,
    createdAt,
    place,
    time,
    lines,
    promoCode,
    total,
    deliveryFee,
    points,
    payment,
    cancelledBy,
    waitsForOpening,
  ];

  @override
  String toString() => 'Order($id, number: $number, status: $status)';
}
