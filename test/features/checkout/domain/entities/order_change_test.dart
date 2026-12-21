import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/order_change.dart';
import 'package:hika_app/features/checkout/domain/utils/draft_rules.dart';

void main() {
  group('AreaClosedNow', () {
    test('should be equal to another one', () {
      expect(const AreaClosedNow(), const AreaClosedNow());
    });

    test('should differ from an area gone', () {
      expect(const AreaClosedNow(), isNot(const AreaGone()));
    });
  });

  group('AreaGone', () {
    test('should be equal to another one', () {
      expect(const AreaGone(), const AreaGone());
    });
  });

  group('FeeByPhoneNow', () {
    test('should be equal to another one', () {
      expect(const FeeByPhoneNow(), const FeeByPhoneNow());
    });
  });

  group('TimeLost', () {
    test('should be equal when the reason matches', () {
      expect(
        const TimeLost(TimeLostReason.slotGone),
        const TimeLost(TimeLostReason.slotGone),
      );
    });

    test('should differ when the reason differs', () {
      expect(
        const TimeLost(TimeLostReason.asapEnded),
        isNot(const TimeLost(TimeLostReason.closed)),
      );
    });
  });

  group('TransferLost', () {
    test('should be equal when the reason matches', () {
      expect(
        const TransferLost(TransferLostReason.byPhone),
        const TransferLost(TransferLostReason.byPhone),
      );
    });

    test('should differ when the reason differs', () {
      expect(
        const TransferLost(TransferLostReason.time),
        isNot(const TransferLost(TransferLostReason.methodOff)),
      );
    });
  });

  group('PriceChanged', () {
    test('should be equal when all values match', () {
      expect(
        const PriceChanged(key: 'k', oldPrice: 170, newPrice: 180),
        const PriceChanged(key: 'k', oldPrice: 170, newPrice: 180),
      );
    });

    test('should differ when the new price differs', () {
      expect(
        const PriceChanged(key: 'k', oldPrice: 170, newPrice: 180),
        isNot(const PriceChanged(key: 'k', oldPrice: 170, newPrice: 160)),
      );
    });
  });

  group('LineOut', () {
    test('should be equal when the key matches', () {
      expect(const LineOut(key: 'k'), const LineOut(key: 'k'));
    });

    test('should differ when the key differs', () {
      expect(const LineOut(key: 'k'), isNot(const LineOut(key: 'other')));
    });
  });

  group('MealPartOut', () {
    test('should be equal when all values match', () {
      expect(
        const MealPartOut(key: 'k', itemId: 'cola'),
        const MealPartOut(key: 'k', itemId: 'cola'),
      );
    });

    test('should differ when the out item differs', () {
      expect(
        const MealPartOut(key: 'k', itemId: 'cola'),
        isNot(const MealPartOut(key: 'k', itemId: 'pizza')),
      );
    });
  });

  group('LineGone', () {
    test('should be equal when the key matches', () {
      expect(const LineGone(key: 'k'), const LineGone(key: 'k'));
    });

    test('should differ from a line out with the same key', () {
      expect(const LineGone(key: 'k'), isNot(const LineOut(key: 'k')));
    });
  });

  group('FeeChanged', () {
    test('should be equal when all values match', () {
      expect(
        const FeeChanged(oldFee: 25, newFee: 20),
        const FeeChanged(oldFee: 25, newFee: 20),
      );
    });

    test('should differ when the old fee differs', () {
      expect(
        const FeeChanged(oldFee: 25, newFee: 20),
        isNot(const FeeChanged(oldFee: null, newFee: 20)),
      );
    });
  });

  group('CodeLost', () {
    test('should be equal when the state matches', () {
      expect(
        const CodeLost(state: CodeUsed(code: 'HIKA20')),
        const CodeLost(state: CodeUsed(code: 'HIKA20')),
      );
    });

    test('should differ when the state differs', () {
      expect(
        const CodeLost(state: CodeUsed(code: 'HIKA20')),
        isNot(const CodeLost(state: null)),
      );
    });
  });

  group('DiscountChanged', () {
    test('should be equal when the discount matches', () {
      expect(
        const DiscountChanged(discount: 30),
        const DiscountChanged(discount: 30),
      );
    });

    test('should differ when the discount differs', () {
      expect(
        const DiscountChanged(discount: 30),
        isNot(const DiscountChanged(discount: 50)),
      );
    });
  });

  group('BalanceChanged', () {
    const low = BalanceState(available: 5, minUse: 15, applied: 0, left: 5);

    test('should be equal when the state matches', () {
      expect(
        const BalanceChanged(state: low),
        const BalanceChanged(state: low),
      );
    });

    test('should differ when the state differs', () {
      expect(
        const BalanceChanged(state: low),
        isNot(const BalanceChanged(state: null)),
      );
    });
  });
}
