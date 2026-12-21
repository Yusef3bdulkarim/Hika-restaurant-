import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/checkout/domain/entities/order_change.dart';
import 'package:hika_app/features/checkout/domain/entities/order_request.dart';
import 'package:hika_app/features/checkout/domain/entities/place_order_result.dart';

/// Every change between the bill [sent] was built from and the `changed`
/// [answer], in page order: address, time, payment, items, fee, code, balance
/// (U14). A number that moved only because of another change gets no alert of
/// its own (P2); a changed fee always does.
///
/// The server compares with the sent prices, so a [LinePriceChanged] always
/// means the sent price moved: [PriceChanged.oldPrice] is the sent line's
/// unit price, not the status's `oldUnitPrice`.
List<OrderChange> orderChangesOf(OrderRequest sent, OrderChanged answer) {
  final preview = answer.preview;
  final seen = sent.seen;
  final itemChanges = _itemChanges(sent.lines, preview.lines);
  final codeChanges = _codeChanges(
    sent,
    preview.code,
    hasItemChange: itemChanges.isNotEmpty,
  );
  return [
    ..._addressChanges(preview.delivery, seen.deliveryFee),
    if (answer.time case final reason?) TimeLost(reason),
    if (answer.transferOff case final reason?) TransferLost(reason),
    ...itemChanges,
    ..._feeChanges(seen.deliveryFee, preview.deliveryFee),
    ...codeChanges,
    ..._balanceChanges(
      sent,
      preview.balance,
      // Only what moves the total: items, the fee row and the code.
      hasOtherChange:
          itemChanges.isNotEmpty ||
          preview.deliveryFee != seen.deliveryFee ||
          codeChanges.isNotEmpty,
    ),
  ];
}

/// A by phone area while the customer saw a fee: the fee row disappears. The
/// transfer it also takes away comes through `transferOff`, not from here.
List<OrderChange> _addressChanges(CartDelivery? delivery, int? seenFee) =>
    switch (delivery) {
      DeliveryClosed() => const [AreaClosedNow()],
      DeliveryAreaMissing() => const [AreaGone()],
      DeliveryByPhone() when seenFee != null => const [FeeByPhoneNow()],
      DeliveryByPhone() || DeliveryPriced() || null => const [],
    };

/// In the order of the sent lines (U16). A sent key that the bill does not
/// hold counts as gone.
List<OrderChange> _itemChanges(
  List<CartLine> sent,
  Map<String, LineStatus> bill,
) => [
  for (final line in sent)
    ...switch (bill[line.key]) {
      LinePriceChanged(:final unitPrice) => [
        PriceChanged(
          key: line.key,
          oldPrice: line.unitPrice,
          newPrice: unitPrice,
        ),
      ],
      LineSoldOut() => [LineOut(key: line.key)],
      LineMealPartOut(:final outItemId) => [
        MealPartOut(key: line.key, itemId: outItemId),
      ],
      LineRemoved() || null => [LineGone(key: line.key)],
      LineOk() => const <OrderChange>[],
    },
];

/// A fee that is gone (null) is the by phone case, told at the address.
List<OrderChange> _feeChanges(int? seenFee, int? newFee) => switch (newFee) {
  final fee? when fee != seenFee => [FeeChanged(oldFee: seenFee, newFee: fee)],
  _ => const [],
};

/// U15: a sent code the bill no longer applies is lost. A code still applied
/// with another discount is its own change only when no item change explains
/// it (P2).
List<OrderChange> _codeChanges(
  OrderRequest sent,
  CodeState? code, {
  required bool hasItemChange,
}) => switch (code) {
  CodeApplied(:final discount)
      when discount != sent.seen.discount && !hasItemChange =>
    [DiscountChanged(discount: discount)],
  CodeApplied() => const [],
  _ when sent.promoCode != null => [CodeLost(state: code)],
  _ => const [],
};

/// U15: a balance that was used and now is gone, too low or not applied is
/// its own change. One still applied at another amount is a change only when
/// nothing else explains the moved total (P2): then the balance itself moved.
List<OrderChange> _balanceChanges(
  OrderRequest sent,
  BalanceState? balance, {
  required bool hasOtherChange,
}) {
  if (!sent.useBalance) return const [];
  return switch (balance) {
    null => [const BalanceChanged(state: null)],
    BalanceState(applied: 0) ||
    BalanceState(canUse: false) => [BalanceChanged(state: balance)],
    BalanceState(:final applied)
        when applied != sent.seen.balance && !hasOtherChange =>
      [BalanceChanged(state: balance)],
    BalanceState() => const [],
  };
}
