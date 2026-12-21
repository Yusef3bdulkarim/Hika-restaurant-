import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/place_order_result.dart';
import 'package:hika_app/features/checkout/domain/utils/draft_rules.dart';
import 'package:hika_app/features/orders/domain/entities/order.dart';

CartPreview _preview({int total = 400}) => CartPreview(
  lines: const {'k': LineOk(unitPrice: 170)},
  subtotal: 0,
  code: null,
  freeDelivery: null,
  balance: null,
  points: null,
  deliveryFee: 25,
  delivery: null,
  savings: 0,
  total: total,
);

void main() {
  group('OrderPlaced', () {
    test('should be equal when number and status match', () {
      expect(
        const OrderPlaced(number: 1042, status: OrderStatus.received),
        const OrderPlaced(number: 1042, status: OrderStatus.received),
      );
    });

    test('should differ when the status differs', () {
      expect(
        const OrderPlaced(number: 1042, status: OrderStatus.received),
        isNot(
          const OrderPlaced(number: 1042, status: OrderStatus.awaitingReceipt),
        ),
      );
    });
  });

  group('OrderChanged', () {
    test('should be equal when all values match', () {
      expect(
        OrderChanged(
          preview: _preview(),
          time: TimeLostReason.asapEnded,
          transferOff: TransferLostReason.time,
        ),
        OrderChanged(
          preview: _preview(),
          time: TimeLostReason.asapEnded,
          transferOff: TransferLostReason.time,
        ),
      );
    });

    test('should differ when the preview differs', () {
      expect(
        OrderChanged(preview: _preview(), time: null, transferOff: null),
        isNot(
          OrderChanged(
            preview: _preview(total: 380),
            time: null,
            transferOff: null,
          ),
        ),
      );
    });

    test('should differ when the lost transfer differs', () {
      expect(
        OrderChanged(preview: _preview(), time: null, transferOff: null),
        isNot(
          OrderChanged(
            preview: _preview(),
            time: null,
            transferOff: TransferLostReason.byPhone,
          ),
        ),
      );
    });
  });

  group('OrderRefused', () {
    test('should be equal when the refusal matches', () {
      expect(
        const OrderRefused(TransferWaiting(orderId: 'o1')),
        const OrderRefused(TransferWaiting(orderId: 'o1')),
      );
    });

    test('should differ when the refusal differs', () {
      expect(
        const OrderRefused(ProfileMissing()),
        isNot(const OrderRefused(UnderMaintenance())),
      );
    });
  });

  group('OrderUnsure', () {
    test('should be equal to another one', () {
      expect(const OrderUnsure(), const OrderUnsure());
    });

    test('should differ from a placed order', () {
      expect(
        const OrderUnsure(),
        isNot(const OrderPlaced(number: 1, status: OrderStatus.received)),
      );
    });
  });

  group('OrderRefusal', () {
    test('should treat each plain refusal as equal to its own kind only', () {
      const all = [
        ProfileMissing(),
        UnderMaintenance(),
        UpdateNeeded(),
        AddressGone(),
      ];

      for (final a in all) {
        for (final b in all) {
          expect(a == b, identical(a, b), reason: '$a vs $b');
        }
      }
    });

    test('should differ when the waiting order id differs', () {
      expect(
        const TransferWaiting(orderId: 'o1'),
        isNot(const TransferWaiting(orderId: 'o2')),
      );
    });
  });
}
