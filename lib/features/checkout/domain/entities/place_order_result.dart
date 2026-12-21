import 'package:equatable/equatable.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/utils/draft_rules.dart';
import 'package:hika_app/features/orders/domain/entities/order.dart';

/// What `placeOrder` answered (05 § Error maps).
sealed class PlaceOrderResult extends Equatable {
  const PlaceOrderResult();
}

/// The order is made.
final class OrderPlaced extends PlaceOrderResult {
  const OrderPlaced({required this.number, required this.status});

  final int number;
  final OrderStatus status;

  @override
  List<Object?> get props => [number, status];
}

/// Nothing was made: something moved since the customer saw the bill.
final class OrderChanged extends PlaceOrderResult {
  const OrderChanged({
    required this.preview,
    required this.time,
    required this.transferOff,
  });

  /// The bill as the server prices it now.
  final CartPreview preview;

  /// Why the chosen time is gone, null when it is still there.
  final TimeLostReason? time;

  /// Why the chosen transfer cannot be paid, null when it still can.
  final TransferLostReason? transferOff;

  @override
  List<Object?> get props => [preview, time, transferOff];
}

/// Nothing was made, for a reason of 02 that the page tells.
final class OrderRefused extends PlaceOrderResult {
  const OrderRefused(this.refusal);

  final OrderRefusal refusal;

  @override
  List<Object?> get props => [refusal];
}

/// The answer never came or could not be read: the order may be there (U3).
final class OrderUnsure extends PlaceOrderResult {
  const OrderUnsure();

  @override
  List<Object?> get props => [];
}

/// Why the server refused the order.
sealed class OrderRefusal extends Equatable {
  const OrderRefusal();
}

/// The account has no profile yet.
final class ProfileMissing extends OrderRefusal {
  const ProfileMissing();

  @override
  List<Object?> get props => [];
}

final class UnderMaintenance extends OrderRefusal {
  const UnderMaintenance();

  @override
  List<Object?> get props => [];
}

/// The app is older than the server accepts.
final class UpdateNeeded extends OrderRefusal {
  const UpdateNeeded();

  @override
  List<Object?> get props => [];
}

/// The saved address is no longer there.
final class AddressGone extends OrderRefusal {
  const AddressGone();

  @override
  List<Object?> get props => [];
}

/// Another transfer order of the customer is still waiting for its receipt.
final class TransferWaiting extends OrderRefusal {
  const TransferWaiting({required this.orderId});

  final String orderId;

  @override
  List<Object?> get props => [orderId];
}
