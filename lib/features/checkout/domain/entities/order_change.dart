import 'package:equatable/equatable.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/utils/draft_rules.dart';

/// One thing that moved between the bill the customer saw and the `changed`
/// answer of `placeOrder`. Each type feeds one alert of the design (00 § 10).
sealed class OrderChange extends Equatable {
  const OrderChange();
}

/// The area stopped taking orders. Design `carea`.
final class AreaClosedNow extends OrderChange {
  const AreaClosedNow();

  @override
  List<Object?> get props => [];
}

/// The area is no longer there. Design `carea`, with the area gone.
final class AreaGone extends OrderChange {
  const AreaGone();

  @override
  List<Object?> get props => [];
}

/// The area's fee is told by phone now, so the fee row disappears. Design
/// `outrange` note at the address.
final class FeeByPhoneNow extends OrderChange {
  const FeeByPhoneNow();

  @override
  List<Object?> get props => [];
}

/// The chosen time is gone. Design `cinstant` ([TimeLostReason.asapEnded]),
/// `closed` ([TimeLostReason.closed]) and `cslot` ([TimeLostReason.slotGone]).
final class TimeLost extends OrderChange {
  const TimeLost(this.reason);

  final TimeLostReason reason;

  @override
  List<Object?> get props => [reason];
}

/// The chosen transfer cannot be paid any more. The line under the disabled
/// transfer cards, with cash chosen (U12).
final class TransferLost extends OrderChange {
  const TransferLost(this.reason);

  final TransferLostReason reason;

  @override
  List<Object?> get props => [reason];
}

/// A line is billed at another price. Design `cprice`.
final class PriceChanged extends OrderChange {
  const PriceChanged({
    required this.key,
    required this.oldPrice,
    required this.newPrice,
  });

  /// The cart line key (U16).
  final String key;

  /// The unit price that was sent, as the customer saw it.
  final int oldPrice;

  /// The unit price billed now.
  final int newPrice;

  @override
  List<Object?> get props => [key, oldPrice, newPrice];
}

/// A line is sold out and left out of the order. Design `cout`.
final class LineOut extends OrderChange {
  const LineOut({required this.key});

  final String key;

  @override
  List<Object?> get props => [key];
}

/// A meal is left out because one of its picks is out. Design `cout` for a
/// meal.
final class MealPartOut extends OrderChange {
  const MealPartOut({required this.key, required this.itemId});

  final String key;

  /// The picked item that is out.
  final String itemId;

  @override
  List<Object?> get props => [key, itemId];
}

/// A line is no longer on the menu and left out of the order. Design `cout`
/// for a removed product.
final class LineGone extends OrderChange {
  const LineGone({required this.key});

  final String key;

  @override
  List<Object?> get props => [key];
}

/// The delivery fee moved. Design `cfee`.
final class FeeChanged extends OrderChange {
  const FeeChanged({required this.oldFee, required this.newFee});

  /// The fee the customer saw, null when there was no fee row.
  final int? oldFee;

  /// The fee billed now, 0 when free.
  final int newFee;

  @override
  List<Object?> get props => [oldFee, newFee];
}

/// The sent code is not applied any more. Design `ccode`.
final class CodeLost extends OrderChange {
  const CodeLost({required this.state});

  /// What the server says about the code now, null when the bill has none.
  final CodeState? state;

  @override
  List<Object?> get props => [state];
}

/// The code is still applied but takes off another amount, with no item
/// change to explain it (P2). Design `ccode` with the new discount.
final class DiscountChanged extends OrderChange {
  const DiscountChanged({required this.discount});

  final int discount;

  @override
  List<Object?> get props => [discount];
}

/// The balance itself changed or can no longer be used (U15). Design
/// `cbalance`.
final class BalanceChanged extends OrderChange {
  const BalanceChanged({required this.state});

  /// The balance as the server sees it now, null when there is none.
  final BalanceState? state;

  @override
  List<Object?> get props => [state];
}
