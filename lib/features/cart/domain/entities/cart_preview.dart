import 'package:equatable/equatable.dart';

import 'bill_rules.dart';
import 'cart.dart';

/// What the server says about one cart line: its live price, and whether it
/// can be ordered now.
sealed class LineStatus extends Equatable {
  const LineStatus();

  /// Whether the line counts in the subtotal.
  bool get isBilled => switch (this) {
    LineOk() || LinePriceChanged() => true,
    LineSoldOut() || LineMealPartOut() || LineRemoved() => false,
  };
}

/// The line can be ordered, at the price the app has.
final class LineOk extends LineStatus {
  const LineOk({required this.unitPrice});

  final int unitPrice;

  @override
  List<Object?> get props => [unitPrice];
}

/// The line can be ordered, at a price that is not the one the app has.
final class LinePriceChanged extends LineStatus {
  const LinePriceChanged({required this.unitPrice, required this.oldUnitPrice});

  /// The live price, the one billed.
  final int unitPrice;

  /// The price the app has.
  final int oldUnitPrice;

  @override
  List<Object?> get props => [unitPrice, oldUnitPrice];
}

/// The item, its chosen size or the whole meal is sold out.
final class LineSoldOut extends LineStatus {
  const LineSoldOut({required this.unitPrice});

  final int unitPrice;

  @override
  List<Object?> get props => [unitPrice];
}

/// The meal can be ordered, but not with the item picked for one slot.
final class LineMealPartOut extends LineStatus {
  const LineMealPartOut({required this.unitPrice, required this.outItemId});

  final int unitPrice;

  /// The picked item that is out, the first in slot order.
  final String outItemId;

  @override
  List<Object?> get props => [unitPrice, outItemId];
}

/// The product or one of its choices is no longer on the menu.
final class LineRemoved extends LineStatus {
  const LineRemoved();

  @override
  List<Object?> get props => [];
}

/// What the server says about the promo code of the cart.
sealed class CodeState extends Equatable {
  const CodeState({required this.code});

  final String code;
}

/// The code takes [discount] off the subtotal.
final class CodeApplied extends CodeState {
  const CodeApplied({required super.code, required this.discount});

  final int discount;

  @override
  List<Object?> get props => [code, discount];
}

/// The subtotal is [left] short of the code's [minOrder].
final class CodeBelowMin extends CodeState {
  const CodeBelowMin({
    required super.code,
    required this.minOrder,
    required this.left,
  });

  final int minOrder;
  final int left;

  @override
  List<Object?> get props => [code, minOrder, left];
}

/// The code gives nothing, whatever is in the cart.
sealed class CodeRefusal extends CodeState {
  const CodeRefusal({required super.code});
}

final class CodeNotFound extends CodeRefusal {
  const CodeNotFound({required super.code});

  @override
  List<Object?> get props => [code];
}

/// The code ended at [endsAt].
final class CodeExpired extends CodeRefusal {
  const CodeExpired({required super.code, required this.endsAt});

  final DateTime endsAt;

  @override
  List<Object?> get props => [code, endsAt];
}

/// The customer already used the code in an order.
final class CodeUsed extends CodeRefusal {
  const CodeUsed({required super.code});

  @override
  List<Object?> get props => [code];
}

/// The customer's balance and how much of it this bill uses.
final class BalanceState extends Equatable {
  const BalanceState({
    required this.available,
    required this.minUse,
    required this.applied,
    required this.left,
  });

  final int available;

  /// The least balance that can be used.
  final int minUse;

  /// Taken off this bill, 0 when the balance is not used.
  final int applied;

  /// What stays of [available] after [applied].
  final int left;

  bool get canUse => available >= minUse;

  @override
  List<Object?> get props => [available, minUse, applied, left];
}

/// The points this order earns, and their [value] in pounds.
final class Points extends Equatable {
  const Points({required this.points, required this.value});

  final int points;
  final int value;

  @override
  List<Object?> get props => [points, value];
}

/// The items total, after the code, that makes the delivery free, and how much
/// is [left] to it.
final class FreeDelivery extends Equatable {
  const FreeDelivery({required this.minOrder, required this.left});

  /// At least 1.
  final int minOrder;

  /// 0 when [minOrder] is reached.
  final int left;

  @override
  List<Object?> get props => [minOrder, left];
}

/// What the server says about delivering to the chosen area.
sealed class CartDelivery extends Equatable {
  const CartDelivery({required this.areaId});

  final String areaId;
}

/// The area is open and has a fee.
final class DeliveryPriced extends CartDelivery {
  const DeliveryPriced({
    required super.areaId,
    required this.fee,
    required this.isFree,
  });

  /// The fee of the area, also when [isFree].
  final int fee;

  /// Whether the customer does not pay [fee].
  final bool isFree;

  @override
  List<Object?> get props => [areaId, fee, isFree];
}

/// The area is open and its fee is told by phone.
final class DeliveryByPhone extends CartDelivery {
  const DeliveryByPhone({required super.areaId});

  @override
  List<Object?> get props => [areaId];
}

/// No delivery to the area now.
final class DeliveryClosed extends CartDelivery {
  const DeliveryClosed({required super.areaId});

  @override
  List<Object?> get props => [areaId];
}

/// The area is no longer there.
final class DeliveryAreaMissing extends CartDelivery {
  const DeliveryAreaMissing({required super.areaId});

  @override
  List<Object?> get props => [areaId];
}

/// The strip above the checkout button.
sealed class FooterStrip extends Equatable {
  const FooterStrip();
}

final class NoStrip extends FooterStrip {
  const NoStrip();

  @override
  List<Object?> get props => [];
}

/// The bill is [left] short of free delivery.
final class FreeDeliveryLeft extends FooterStrip {
  const FreeDeliveryLeft({required this.left, required this.progress});

  final int left;

  /// How much of the way is done, 0-1.
  final double progress;

  @override
  List<Object?> get props => [left, progress];
}

final class FreeDeliveryReached extends FooterStrip {
  const FreeDeliveryReached();

  @override
  List<Object?> get props => [];
}

/// The bill of a cart, from the server or worked out on the phone. Amounts are
/// whole pounds.
final class CartPreview extends Equatable {
  CartPreview({
    required Map<String, LineStatus> lines,
    required this.subtotal,
    required this.code,
    required this.codeRule,
    required this.freeDelivery,
    required this.balance,
    required this.points,
    required this.earn,
    required this.deliveryFee,
    required this.delivery,
    required this.savings,
    required this.total,
  }) : lines = Map.unmodifiable(lines);

  /// Cart line key → its status, in cart order.
  final Map<String, LineStatus> lines;

  /// The billed lines at their live prices.
  final int subtotal;

  /// Null when the cart has no code, or one that was not checked yet.
  final CodeState? code;

  /// Null when [code] is not applied and not below its minimum.
  final CodeRule? codeRule;

  /// Null when there is no free delivery offer.
  final FreeDelivery? freeDelivery;

  /// Null when the customer has no balance.
  final BalanceState? balance;

  /// Null when the order earns no points.
  final Points? points;

  /// The rate [points] come from, there also when they round down to none.
  /// Null when the points are paused, or before the first answer.
  final EarnRate? earn;

  /// What the customer pays for the delivery: 0 when it is free, null when
  /// there is no fee to add.
  final int? deliveryFee;

  /// Null when the cart was priced with no area.
  final CartDelivery? delivery;

  /// The code discount, the item offers and a waived delivery fee together.
  final int savings;

  /// What the customer pays.
  final int total;

  FooterStrip get footerStrip => switch (freeDelivery) {
    null => const NoStrip(),
    FreeDelivery(left: 0) => const FreeDeliveryReached(),
    FreeDelivery(:final minOrder, :final left) => FreeDeliveryLeft(
      left: left,
      progress: (minOrder - left) / minOrder,
    ),
  };

  /// Cart line key → the live unit price of each line whose price changed.
  Map<String, int> get changedPrices => Map.unmodifiable({
    for (final MapEntry(:key, :value) in lines.entries)
      if (value case LinePriceChanged(:final unitPrice)) key: unitPrice,
  });

  @override
  List<Object?> get props => [
    lines,
    subtotal,
    code,
    codeRule,
    freeDelivery,
    balance,
    points,
    earn,
    deliveryFee,
    delivery,
    savings,
    total,
  ];
}

/// The last [preview] kept on the device, with what it priced.
final class PricedCart extends Equatable {
  const PricedCart({
    required this.cart,
    required this.useBalance,
    required this.areaId,
    required this.preview,
  });

  final Cart cart;
  final bool useBalance;

  /// Null when it was priced with no area.
  final String? areaId;

  final CartPreview preview;

  @override
  List<Object?> get props => [cart, useBalance, areaId, preview];
}
