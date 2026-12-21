import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/order_change.dart';
import 'package:hika_app/features/checkout/domain/entities/order_request.dart';
import 'package:hika_app/features/checkout/domain/entities/place_order_result.dart';
import 'package:hika_app/features/checkout/domain/utils/draft_rules.dart';
import 'package:hika_app/features/checkout/domain/utils/order_changes.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';

// The design's bill: a 170 pizza, a 150 shrimp roll, a 300 family meal, 25
// fee, HIKA20 taking 20 off, 17 of balance used.
final _pizza = ItemLine(
  itemId: 'pizza-sausage',
  name: 'بيتزا السجق',
  qty: 1,
  unitPrice: 170,
);
final _shrimp = ItemLine(
  itemId: 'shrimp-roll',
  name: 'صاروخ الجمبري',
  qty: 1,
  unitPrice: 150,
);
final _meal = MealLine(
  mealId: 'family',
  name: 'وجبة عائلية',
  picks: const [
    MealPick(itemId: 'pizza-sausage'),
    MealPick(itemId: 'cola'),
  ],
  qty: 1,
  unitPrice: 300,
);

const _seen = SeenBill(discount: 20, deliveryFee: 25, balance: 17);
const _codeOk = CodeApplied(code: 'HIKA20', discount: 20);
const _balanceOk = BalanceState(
  available: 17,
  minUse: 15,
  applied: 17,
  left: 0,
);
const _priced = DeliveryPriced(areaId: 'area-c', fee: 25, isFree: false);

OrderRequest _sent({
  List<CartLine>? lines,
  String? promoCode = 'HIKA20',
  bool useBalance = true,
  SeenBill seen = _seen,
}) => OrderRequest(
  id: 'order-1',
  lines: lines ?? [_pizza, _shrimp, _meal],
  promoCode: promoCode,
  useBalance: useBalance,
  method: CheckoutMethod.delivery,
  addressId: 'home',
  time: const AsapChoice(),
  phone: '01012345678',
  payment: PaymentMethod.cash,
  seen: seen,
);

Map<String, LineStatus> _okLines() => {
  _pizza.key: const LineOk(unitPrice: 170),
  _shrimp.key: const LineOk(unitPrice: 150),
  _meal.key: const LineOk(unitPrice: 300),
};

/// The design's bill as the server would answer it, with nothing changed
/// unless a parameter says otherwise.
CartPreview _preview({
  Map<String, LineStatus>? lines,
  CodeState? code = _codeOk,
  BalanceState? balance = _balanceOk,
  int? deliveryFee = 25,
  CartDelivery? delivery = _priced,
}) => CartPreview(
  lines: lines ?? _okLines(),
  subtotal: 0,
  code: code,
  freeDelivery: null,
  balance: balance,
  points: null,
  deliveryFee: deliveryFee,
  delivery: delivery,
  savings: 0,
  total: 0,
);

OrderChanged _answer({
  CartPreview? preview,
  TimeLostReason? time,
  TransferLostReason? transferOff,
}) => OrderChanged(
  preview: preview ?? _preview(),
  time: time,
  transferOff: transferOff,
);

List<OrderChange> _changes({OrderRequest? sent, OrderChanged? answer}) =>
    orderChangesOf(sent ?? _sent(), answer ?? _answer());

void main() {
  group('orderChangesOf', () {
    group('nothing', () {
      test('should give no change when the bill is as the customer saw it', () {
        expect(_changes(), isEmpty);
      });

      test('should give no change on a pickup bill with no fee or area', () {
        final changes = _changes(
          sent: _sent(
            seen: const SeenBill(discount: 20, deliveryFee: null, balance: 17),
          ),
          answer: _answer(preview: _preview(deliveryFee: null, delivery: null)),
        );

        expect(changes, isEmpty);
      });
    });

    group('items', () {
      test('should give a price change from 170 to 180 (cprice)', () {
        final changes = _changes(
          answer: _answer(
            preview: _preview(
              lines: {
                ..._okLines(),
                _pizza.key: const LinePriceChanged(
                  unitPrice: 180,
                  oldUnitPrice: 170,
                ),
              },
            ),
          ),
        );

        expect(changes, [
          PriceChanged(key: _pizza.key, oldPrice: 170, newPrice: 180),
        ]);
      });

      test('should take the old price from the sent line, not the status', () {
        final changes = _changes(
          answer: _answer(
            preview: _preview(
              lines: {
                ..._okLines(),
                _pizza.key: const LinePriceChanged(
                  unitPrice: 160,
                  oldUnitPrice: 999,
                ),
              },
            ),
          ),
        );

        expect(changes, [
          PriceChanged(key: _pizza.key, oldPrice: 170, newPrice: 160),
        ]);
      });

      test('should give a line out when a line is sold out (cout)', () {
        final changes = _changes(
          answer: _answer(
            preview: _preview(
              lines: {
                ..._okLines(),
                _shrimp.key: const LineSoldOut(unitPrice: 150),
              },
            ),
          ),
        );

        expect(changes, [LineOut(key: _shrimp.key)]);
      });

      test('should give a meal part out with the item that is out', () {
        final changes = _changes(
          answer: _answer(
            preview: _preview(
              lines: {
                ..._okLines(),
                _meal.key: const LineMealPartOut(
                  unitPrice: 300,
                  outItemId: 'cola',
                ),
              },
            ),
          ),
        );

        expect(changes, [MealPartOut(key: _meal.key, itemId: 'cola')]);
      });

      test('should give a line gone when a line is removed', () {
        final changes = _changes(
          answer: _answer(
            preview: _preview(
              lines: {..._okLines(), _shrimp.key: const LineRemoved()},
            ),
          ),
        );

        expect(changes, [LineGone(key: _shrimp.key)]);
      });

      test(
        'should give a line gone when a sent key is absent from the bill',
        () {
          final changes = _changes(
            answer: _answer(
              preview: _preview(lines: _okLines()..remove(_shrimp.key)),
            ),
          );

          expect(changes, [LineGone(key: _shrimp.key)]);
        },
      );

      test('should list item changes in the order of the sent lines', () {
        final changes = _changes(
          answer: _answer(
            preview: _preview(
              lines: {
                _meal.key: const LineSoldOut(unitPrice: 300),
                _pizza.key: const LinePriceChanged(
                  unitPrice: 180,
                  oldUnitPrice: 170,
                ),
                _shrimp.key: const LineOk(unitPrice: 150),
              },
            ),
          ),
        );

        expect(changes, [
          PriceChanged(key: _pizza.key, oldPrice: 170, newPrice: 180),
          LineOut(key: _meal.key),
        ]);
      });
    });

    group('fee', () {
      test('should give a fee change from 25 to 20 (cfee)', () {
        final changes = _changes(
          answer: _answer(
            preview: _preview(
              deliveryFee: 20,
              delivery: const DeliveryPriced(
                areaId: 'area-c',
                fee: 20,
                isFree: false,
              ),
            ),
          ),
        );

        expect(changes, [const FeeChanged(oldFee: 25, newFee: 20)]);
      });

      test('should give a fee change when the fee went up', () {
        final changes = _changes(
          answer: _answer(preview: _preview(deliveryFee: 30)),
        );

        expect(changes, [const FeeChanged(oldFee: 25, newFee: 30)]);
      });

      test('should give a fee change when the delivery is free now', () {
        final changes = _changes(
          answer: _answer(
            preview: _preview(
              deliveryFee: 0,
              delivery: const DeliveryPriced(
                areaId: 'area-c',
                fee: 25,
                isFree: true,
              ),
            ),
          ),
        );

        expect(changes, [const FeeChanged(oldFee: 25, newFee: 0)]);
      });

      test('should give both the line out and the fee from free to 25', () {
        final changes = _changes(
          sent: _sent(
            seen: const SeenBill(discount: 20, deliveryFee: 0, balance: 17),
          ),
          answer: _answer(
            preview: _preview(
              lines: {
                ..._okLines(),
                _shrimp.key: const LineSoldOut(unitPrice: 150),
              },
            ),
          ),
        );

        expect(changes, [
          LineOut(key: _shrimp.key),
          const FeeChanged(oldFee: 0, newFee: 25),
        ]);
      });
    });

    group('address', () {
      test('should give area closed now when the area is closed (carea)', () {
        final changes = _changes(
          answer: _answer(
            preview: _preview(delivery: const DeliveryClosed(areaId: 'area-c')),
          ),
        );

        expect(changes, [const AreaClosedNow()]);
      });

      test('should give area gone when the area is missing', () {
        final changes = _changes(
          answer: _answer(
            preview: _preview(
              delivery: const DeliveryAreaMissing(areaId: 'area-c'),
            ),
          ),
        );

        expect(changes, [const AreaGone()]);
      });

      test('should give fee by phone now and the lost transfer by phone', () {
        final changes = _changes(
          answer: _answer(
            preview: _preview(
              deliveryFee: null,
              delivery: const DeliveryByPhone(areaId: 'area-d'),
            ),
            transferOff: TransferLostReason.byPhone,
          ),
        );

        expect(changes, [
          const FeeByPhoneNow(),
          const TransferLost(TransferLostReason.byPhone),
        ]);
      });

      test('should give nothing for a by phone area the customer saw so', () {
        final changes = _changes(
          sent: _sent(
            seen: const SeenBill(discount: 20, deliveryFee: null, balance: 17),
          ),
          answer: _answer(
            preview: _preview(
              deliveryFee: null,
              delivery: const DeliveryByPhone(areaId: 'area-d'),
            ),
          ),
        );

        expect(changes, isEmpty);
      });
    });

    group('time', () {
      test('should give time lost asap ended (cinstant)', () {
        final changes = _changes(
          answer: _answer(time: TimeLostReason.asapEnded),
        );

        expect(changes, [const TimeLost(TimeLostReason.asapEnded)]);
      });

      test('should give time lost closed when the restaurant closed', () {
        final changes = _changes(answer: _answer(time: TimeLostReason.closed));

        expect(changes, [const TimeLost(TimeLostReason.closed)]);
      });

      test('should give time lost slot gone (cslot)', () {
        final changes = _changes(
          answer: _answer(time: TimeLostReason.slotGone),
        );

        expect(changes, [const TimeLost(TimeLostReason.slotGone)]);
      });
    });

    group('payment', () {
      for (final reason in TransferLostReason.values) {
        test(
          'should give transfer lost when the transfer is off for $reason',
          () {
            final changes = _changes(answer: _answer(transferOff: reason));

            expect(changes, [TransferLost(reason)]);
          },
        );
      }
    });

    group('code', () {
      test(
        'should give code lost with its state when the code is gone (ccode)',
        () {
          final changes = _changes(
            answer: _answer(
              preview: _preview(code: const CodeUsed(code: 'HIKA20')),
            ),
          );

          expect(changes, [const CodeLost(state: CodeUsed(code: 'HIKA20'))]);
        },
      );

      test('should give code lost when the bill has no code any more', () {
        final changes = _changes(
          answer: _answer(preview: _preview(code: null)),
        );

        expect(changes, [const CodeLost(state: null)]);
      });

      test('should give code lost when the code is below its minimum', () {
        const below = CodeBelowMin(code: 'HIKA20', minOrder: 200, left: 50);
        final changes = _changes(
          answer: _answer(preview: _preview(code: below)),
        );

        expect(changes, [const CodeLost(state: below)]);
      });

      test('should give only the line out when a percentage code fell with it (P2)', () {
        final changes = _changes(
          answer: _answer(
            preview: _preview(
              lines: {
                ..._okLines(),
                _shrimp.key: const LineSoldOut(unitPrice: 150),
              },
              code: const CodeApplied(code: 'HIKA20', discount: 14),
            ),
          ),
        );

        expect(changes, [LineOut(key: _shrimp.key)]);
      });

      test(
        'should give discount changed when the same code takes off less alone',
        () {
          final changes = _changes(
            answer: _answer(
              preview: _preview(
                code: const CodeApplied(code: 'HIKA20', discount: 10),
              ),
            ),
          );

          expect(changes, [const DiscountChanged(discount: 10)]);
        },
      );

      test(
        'should give no code change when no code was sent and none applies',
        () {
          final changes = _changes(
            sent: _sent(
              promoCode: null,
              seen: const SeenBill(discount: 0, deliveryFee: 25, balance: 17),
            ),
            answer: _answer(preview: _preview(code: null)),
          );

          expect(changes, isEmpty);
        },
      );
    });

    group('balance', () {
      test('should give balance changed when 17 became 5 below the minimum (cbalance)', () {
        const low = BalanceState(available: 5, minUse: 15, applied: 0, left: 5);
        final changes = _changes(
          answer: _answer(preview: _preview(balance: low)),
        );

        expect(changes, [const BalanceChanged(state: low)]);
      });

      test('should give balance changed when the balance is gone', () {
        final changes = _changes(
          answer: _answer(preview: _preview(balance: null)),
        );

        expect(changes, [const BalanceChanged(state: null)]);
      });

      test(
        'should give balance changed when a usable balance is not applied',
        () {
          const unused = BalanceState(
            available: 17,
            minUse: 15,
            applied: 0,
            left: 17,
          );
          final changes = _changes(
            answer: _answer(preview: _preview(balance: unused)),
          );

          expect(changes, [const BalanceChanged(state: unused)]);
        },
      );

      test('should give no balance alert when less is used because a line is out (P2)', () {
        final changes = _changes(
          answer: _answer(
            preview: _preview(
              lines: {
                ..._okLines(),
                _shrimp.key: const LineSoldOut(unitPrice: 150),
              },
              balance: const BalanceState(
                available: 17,
                minUse: 15,
                applied: 15,
                left: 2,
              ),
            ),
          ),
        );

        expect(changes, [LineOut(key: _shrimp.key)]);
      });

      test(
        'should give no balance alert when less is used because the fee fell',
        () {
          final changes = _changes(
            answer: _answer(
              preview: _preview(
                deliveryFee: 20,
                balance: const BalanceState(
                  available: 17,
                  minUse: 15,
                  applied: 16,
                  left: 1,
                ),
              ),
            ),
          );

          expect(changes, [const FeeChanged(oldFee: 25, newFee: 20)]);
        },
      );

      test('should give balance changed when less is used with nothing else changed', () {
        const lower = BalanceState(
          available: 10,
          minUse: 10,
          applied: 10,
          left: 0,
        );
        final changes = _changes(
          answer: _answer(preview: _preview(balance: lower)),
        );

        expect(changes, [const BalanceChanged(state: lower)]);
      });

      test(
        'should give nothing when the balance was not used and is still unused',
        () {
          final changes = _changes(
            sent: _sent(
              useBalance: false,
              seen: const SeenBill(discount: 20, deliveryFee: 25, balance: 0),
            ),
            answer: _answer(
              preview: _preview(
                balance: const BalanceState(
                  available: 5,
                  minUse: 15,
                  applied: 0,
                  left: 5,
                ),
              ),
            ),
          );

          expect(changes, isEmpty);
        },
      );
    });

    group('page order', () {
      test('should put the time before the items', () {
        final changes = _changes(
          answer: _answer(
            preview: _preview(
              lines: {
                ..._okLines(),
                _shrimp.key: const LineSoldOut(unitPrice: 150),
              },
            ),
            time: TimeLostReason.slotGone,
          ),
        );

        expect(changes, [
          const TimeLost(TimeLostReason.slotGone),
          LineOut(key: _shrimp.key),
        ]);
      });

      test('should put the fee before the code', () {
        final changes = _changes(
          answer: _answer(
            preview: _preview(
              deliveryFee: 20,
              code: const CodeNotFound(code: 'HIKA20'),
            ),
          ),
        );

        expect(changes, [
          const FeeChanged(oldFee: 25, newFee: 20),
          const CodeLost(state: CodeNotFound(code: 'HIKA20')),
        ]);
      });

      test('should go address, time, payment, items, fee, code, balance', () {
        final changes = _changes(
          answer: _answer(
            preview: _preview(
              lines: {
                ..._okLines(),
                _pizza.key: const LinePriceChanged(
                  unitPrice: 180,
                  oldUnitPrice: 170,
                ),
              },
              deliveryFee: null,
              delivery: const DeliveryByPhone(areaId: 'area-d'),
              code: null,
              balance: null,
            ),
            time: TimeLostReason.slotGone,
            transferOff: TransferLostReason.byPhone,
          ),
        );

        expect(changes, [
          const FeeByPhoneNow(),
          const TimeLost(TimeLostReason.slotGone),
          const TransferLost(TransferLostReason.byPhone),
          PriceChanged(key: _pizza.key, oldPrice: 170, newPrice: 180),
          const CodeLost(state: null),
          const BalanceChanged(state: null),
        ]);
      });
    });
  });
}
