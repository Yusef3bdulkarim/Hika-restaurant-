import 'dart:math';

import '../../../address/domain/entities/delivery_area.dart';
import '../../../offers/domain/entities/promo_code.dart';
import '../entities/bill_rules.dart';
import '../entities/cart_preview.dart';
import 'price_lines.dart';

/// The bill of [lines] worked out on the phone at [now], the same as the
/// server gives (`functions/src/cart/bill.ts`, `promo.ts` and `delivery.ts`).
///
/// [rules] is null until the first answer: no balance and no points then. A
/// [promoCode] that [rules] do not know was not checked yet: it takes nothing
/// off and has no state (P3). [delivery] is null with no area to deliver to;
/// its `area` is null when that area is no longer there.
CartPreview localBill({
  required List<PricedLine> lines,
  required String? promoCode,
  required BillRules? rules,
  required bool useBalance,
  required int? freeDeliveryMinOrder,
  required ({String areaId, DeliveryArea? area})? delivery,
  required DateTime now,
}) {
  final subtotal = lines.fold(
    0,
    (sum, line) => sum + _billedUnitPrice(line.status) * line.qty,
  );
  final (code, codeRule) = _checkCode(promoCode, rules?.code, subtotal, now);
  final discount = code is CodeApplied ? code.discount : 0;
  final afterCode = subtotal - discount;
  final balance = _balanceOf(rules?.balance, useBalance, afterCode);

  final freeReached =
      freeDeliveryMinOrder != null && afterCode >= freeDeliveryMinOrder;
  final cartDelivery = delivery == null
      ? null
      : _deliveryOf(delivery.areaId, delivery.area, freeReached);
  final (deliveryFee, waivedFee) = switch (cartDelivery) {
    DeliveryPriced(:final fee, isFree: true) => (0, fee),
    DeliveryPriced(:final fee) => (fee, 0),
    _ => (null, 0),
  };

  return CartPreview(
    lines: {for (final line in lines) line.key: line.status},
    subtotal: subtotal,
    code: code,
    codeRule: codeRule,
    // A by phone area is never free, so its bill does not show the offer.
    freeDelivery:
        freeDeliveryMinOrder == null || cartDelivery is DeliveryByPhone
        ? null
        : FreeDelivery(
            minOrder: freeDeliveryMinOrder,
            left: max(0, freeDeliveryMinOrder - afterCode),
          ),
    balance: balance,
    points: _pointsOf(subtotal, rules?.earn),
    earn: rules?.earn,
    deliveryFee: deliveryFee,
    delivery: cartDelivery,
    savings: discount + _offerSavings(lines) + waivedFee,
    // The balance is capped at the items after the code: it never pays the fee.
    total: afterCode - (balance?.applied ?? 0) + (deliveryFee ?? 0),
  );
}

int _billedUnitPrice(LineStatus status) => switch (status) {
  LineOk(:final unitPrice) || LinePriceChanged(:final unitPrice) => unitPrice,
  LineSoldOut() || LineMealPartOut() || LineRemoved() => 0,
};

/// The state of [promoCode], and its rule when it is applied or below its
/// minimum. The first match wins: refused, expired, below the minimum, applied.
(CodeState?, CodeRule?) _checkCode(
  String? promoCode,
  CheckedCode? checked,
  int subtotal,
  DateTime now,
) {
  if (checked == null || checked.code != promoCode) return (null, null);
  switch (checked) {
    case RefusedCode(:final refusal):
      return (refusal, null);
    case GoodCode(:final code, :final rule):
      final CodeRule(:value, :minOrder, :endsAt) = rule;
      if (!now.isBefore(endsAt)) {
        return (CodeExpired(code: code, endsAt: endsAt), null);
      }
      if (minOrder != null && subtotal < minOrder) {
        final left = minOrder - subtotal;
        return (CodeBelowMin(code: code, minOrder: minOrder, left: left), rule);
      }
      final discount = _discountOf(value, subtotal);
      return (CodeApplied(code: code, discount: discount), rule);
  }
}

/// Rounded down to a whole pound, never more than [subtotal].
int _discountOf(PromoValue value, int subtotal) => switch (value) {
  AmountOff(:final amount) => min(amount, subtotal),
  PercentOff(:final percent, :final maxDiscount) => min(
    subtotal * percent ~/ 100,
    maxDiscount ?? subtotal,
  ),
};

/// Used only when switched on and at least the minimum, never more than the
/// items after the code.
BalanceState? _balanceOf(BalanceRule? rule, bool useBalance, int afterCode) {
  if (rule == null) return null;
  final BalanceRule(:available, :minUse) = rule;
  final applied = useBalance && available >= minUse
      ? min(available, afterCode)
      : 0;
  return BalanceState(
    available: available,
    minUse: minUse,
    applied: applied,
    left: available - applied,
  );
}

/// The first match wins: missing, closed, by phone, priced.
CartDelivery _deliveryOf(String areaId, DeliveryArea? area, bool freeReached) {
  if (area == null) return DeliveryAreaMissing(areaId: areaId);
  if (!area.isOpen) return DeliveryClosed(areaId: areaId);
  return switch (area.fee) {
    FeeByPhone() => DeliveryByPhone(areaId: areaId),
    FixedFee(:final amount) => DeliveryPriced(
      areaId: areaId,
      fee: amount,
      isFree: freeReached,
    ),
  };
}

/// From the subtotal before the code, rounded down to a whole pound. Null when
/// that is nothing.
Points? _pointsOf(int subtotal, EarnRate? earn) {
  if (earn == null) return null;
  final value = subtotal * earn.rate ~/ 100;
  return value == 0
      ? null
      : Points(points: value * earn.pointsPerPound, value: value);
}

/// What the item offers take off the billed lines.
int _offerSavings(List<PricedLine> lines) => lines.fold(
  0,
  (sum, line) => line.status.isBilled ? sum + line.offerSaving * line.qty : sum,
);
