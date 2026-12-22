import 'package:equatable/equatable.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_options.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';

enum CheckoutMethod { delivery, pickup }

/// Why a chosen time is not there any more.
enum TimeLostReason { asapEnded, closed, slotGone }

/// Why a transfer cannot be paid right now.
enum TransferLostReason { time, byPhone, methodOff }

/// The time the customer chose.
sealed class TimeChoice extends Equatable {
  const TimeChoice();
}

/// Nothing chosen, with the reason when a choice was lost.
final class NoTime extends TimeChoice {
  const NoTime({required this.lost});

  /// Null when nothing was chosen yet.
  final TimeLostReason? lost;

  @override
  List<Object?> get props => [lost];
}

final class AsapChoice extends TimeChoice {
  const AsapChoice();

  @override
  List<Object?> get props => [];
}

final class SlotChoice extends TimeChoice {
  const SlotChoice(this.slot);

  final TimeSlot slot;

  @override
  List<Object?> get props => [slot];
}

/// Marks a [CheckoutDraft.copyWith] argument that was not passed, so a
/// nullable field can be set to null on purpose.
const Object _unset = Object();

/// What the customer chose so far.
///
/// [toString] never shows the phone: a printed state in a debug build must
/// not leak it.
final class CheckoutDraft extends Equatable {
  const CheckoutDraft({
    required this.method,
    required this.place,
    required this.time,
    required this.phone,
    required this.payment,
  });

  final CheckoutMethod method;

  /// Ignored for pickup.
  final DeliveryPlace place;
  final TimeChoice time;

  /// Null until the customer gives one.
  final String? phone;
  final PaymentMethod payment;

  /// A copy with the passed fields changed. Pass `phone: null` to clear it.
  CheckoutDraft copyWith({
    CheckoutMethod? method,
    DeliveryPlace? place,
    TimeChoice? time,
    Object? phone = _unset,
    PaymentMethod? payment,
  }) => CheckoutDraft(
    method: method ?? this.method,
    place: place ?? this.place,
    time: time ?? this.time,
    phone: identical(phone, _unset) ? this.phone : phone as String?,
    payment: payment ?? this.payment,
  );

  @override
  List<Object?> get props => [method, place, time, phone, payment];

  @override
  String toString() =>
      'CheckoutDraft($method, $place, $time, '
      'hasPhone: ${phone != null}, $payment)';
}
