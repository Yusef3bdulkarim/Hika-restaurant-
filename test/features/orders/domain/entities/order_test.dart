import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/orders/domain/entities/order.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';

void main() {
  final createdAt = DateTime(2026, 12, 22, 20, 15);
  final pizza = ItemLine(
    itemId: 'pizza-margherita',
    name: 'بيتزا مارجريتا',
    qty: 2,
    unitPrice: 170,
    size: SizeKey.medium,
  );
  final cola = ItemLine(
    itemId: 'drink-cola',
    name: 'كولا',
    qty: 1,
    unitPrice: 25,
  );
  const delivered = DeliveredTo(
    areaName: 'الحي الاول',
    description: 'شارع النيل بجوار الصيدلية',
  );

  Order order({
    String id = 'order-1',
    int number = 9001,
    OrderStatus status = OrderStatus.received,
    OrderPlace place = delivered,
    bool byPhone = false,
    List<CartLine>? lines,
    String? promoCode = 'HIKA10',
    int total = 365,
    int? deliveryFee = 25,
    Points? points = const Points(points: 36, value: 3),
    OrderPayment payment = const CashPayment(),
    CancelledBy? cancelledBy,
    WaitsForOpening? waitsForOpening,
  }) => Order(
    id: id,
    number: number,
    status: status,
    createdAt: createdAt,
    place: place,
    time: byPhone
        ? null
        : ExpectedAt(at: createdAt.add(const Duration(minutes: 45))),
    lines: lines ?? [pizza, cola],
    promoCode: promoCode,
    total: total,
    deliveryFee: deliveryFee,
    points: points,
    payment: payment,
    cancelledBy: cancelledBy,
    waitsForOpening: waitsForOpening,
  );

  group('DeliveredTo', () {
    test('should be equal when area and description are the same', () {
      // Arrange
      const other = DeliveredTo(
        areaName: 'الحي الاول',
        description: 'شارع النيل بجوار الصيدلية',
      );

      // Assert
      expect(delivered, other);
    });

    test('should not be equal when the description differs', () {
      // Arrange
      const other = DeliveredTo(
        areaName: 'الحي الاول',
        description: 'شارع المدرسة',
      );

      // Assert
      expect(delivered, isNot(other));
    });

    test('should hide the description in toString', () {
      // Act
      final text = delivered.toString();

      // Assert
      expect(text, isNot(contains('شارع النيل')));
    });
  });

  group('PickedUp', () {
    test('should be equal when both are pickups', () {
      // Assert
      expect(const PickedUp(), const PickedUp());
    });

    test('should not be equal when the other is a delivery', () {
      // Assert
      expect(const PickedUp(), isNot(delivered));
    });
  });

  group('ExpectedAt', () {
    test('should be equal when the time is the same', () {
      // Assert
      expect(ExpectedAt(at: createdAt), ExpectedAt(at: createdAt));
    });

    test('should not be equal when the time differs', () {
      // Arrange
      final later = createdAt.add(const Duration(minutes: 1));

      // Assert
      expect(ExpectedAt(at: createdAt), isNot(ExpectedAt(at: later)));
    });
  });

  group('BookedFor', () {
    final to = createdAt.add(const Duration(hours: 1));

    test('should be equal when from and to are the same', () {
      // Assert
      expect(
        BookedFor(from: createdAt, to: to),
        BookedFor(from: createdAt, to: to),
      );
    });

    test('should not be equal when to differs', () {
      // Arrange
      final laterTo = to.add(const Duration(minutes: 30));

      // Assert
      expect(
        BookedFor(from: createdAt, to: to),
        isNot(BookedFor(from: createdAt, to: laterTo)),
      );
    });
  });

  group('WaitsForOpening', () {
    test('should be equal when the opening is the same', () {
      // Assert
      expect(
        WaitsForOpening(opensAt: createdAt),
        WaitsForOpening(opensAt: createdAt),
      );
    });

    test('should not be equal when the other has no opening time', () {
      // Assert
      expect(
        WaitsForOpening(opensAt: createdAt),
        isNot(const WaitsForOpening(opensAt: null)),
      );
    });
  });

  group('Order', () {
    test('should be equal when all props are the same', () {
      // Assert
      expect(order(), order());
    });

    test('should not be equal when the status differs', () {
      // Assert
      expect(order(), isNot(order(status: OrderStatus.preparing)));
    });

    test('should not be equal when a line differs', () {
      // Assert
      expect(order(), isNot(order(lines: [pizza])));
    });

    test('should not be equal when only one waits for the opening', () {
      // Arrange
      final waiting = order(
        waitsForOpening: const WaitsForOpening(opensAt: null),
      );

      // Assert
      expect(order(), isNot(waiting));
    });

    test('should be equal when the nullable props are all null', () {
      // Arrange
      Order byPhone() => order(
        byPhone: true,
        promoCode: null,
        deliveryFee: null,
        points: null,
      );

      // Assert
      expect(byPhone(), byPhone());
    });

    test('should throw UnsupportedError when lines are changed', () {
      // Arrange
      final stored = order();

      // Assert
      expect(() => stored.lines.add(cola), throwsUnsupportedError);
    });

    test('should keep its lines when the passed list is changed later', () {
      // Arrange
      final passed = <CartLine>[pizza];
      final stored = order(lines: passed);

      // Act
      passed.add(cola);

      // Assert
      expect(stored.lines, [pizza]);
    });

    test('should hide the address in toString', () {
      // Act
      final text = order().toString();

      // Assert
      expect(text, isNot(contains('شارع النيل')));
    });

    test('should hide the transfer account in toString', () {
      // Arrange
      final stored = order(
        payment: TransferPayment(
          method: PaymentMethod.vodafoneCash,
          account: const VodafoneCashAccount(
            number: '01012345678',
            name: 'احمد علي',
          ),
          holdUntil: createdAt,
          reviewMinutes: 10,
          isHoldExtended: false,
          uploadFile: null,
          isReceiptSent: false,
        ),
      );

      // Act
      final text = stored.toString();

      // Assert
      expect(text, isNot(contains('01012345678')));
      expect(text, isNot(contains('احمد')));
    });
  });
}
