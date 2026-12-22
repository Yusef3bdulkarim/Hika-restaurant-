import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/checkout/domain/entities/sent_order.dart';

ItemLine _pizza({int qty = 1, int unitPrice = 170}) => ItemLine(
  itemId: 'pizza-sausage',
  name: 'بيتزا السجق',
  qty: qty,
  unitPrice: unitPrice,
);

ItemLine _shrimp({int qty = 2}) => ItemLine(
  itemId: 'shrimp-roll',
  name: 'صاروخ الجمبري',
  qty: qty,
  unitPrice: 150,
);

void main() {
  final sentCart = Cart(lines: [_pizza(), _shrimp()], promoCode: 'HIKA20');
  final sent = SentOrder(id: 'order-1', cart: sentCart);

  group('SentOrder', () {
    group('equality', () {
      test('should be equal when id and cart are the same', () {
        // Arrange
        final other = SentOrder(
          id: 'order-1',
          cart: Cart(lines: [_pizza(), _shrimp()], promoCode: 'HIKA20'),
        );

        // Act & Assert
        expect(sent, other);
      });

      test('should not be equal when the id differs', () {
        // Arrange
        final other = SentOrder(id: 'order-2', cart: sentCart);

        // Act & Assert
        expect(sent, isNot(other));
      });

      test('should not be equal when the cart differs', () {
        // Arrange
        const other = SentOrder(id: 'order-1', cart: Cart.empty);

        // Act & Assert
        expect(sent, isNot(other));
      });
    });

    group('isStillIn', () {
      test('should return true when only a price changed', () {
        // Arrange
        final cart = Cart(
          lines: [_pizza(unitPrice: 180), _shrimp()],
          promoCode: 'HIKA20',
        );

        // Act
        final result = sent.isStillIn(cart);

        // Assert
        expect(result, isTrue);
      });

      test('should return true when only the promo code changed', () {
        // Arrange
        final cart = Cart(lines: [_pizza(), _shrimp()], promoCode: 'OTHER');

        // Act
        final result = sent.isStillIn(cart);

        // Assert
        expect(result, isTrue);
      });

      test('should return true when the lines are in another order', () {
        // Arrange
        final cart = Cart(lines: [_shrimp(), _pizza()]);

        // Act
        final result = sent.isStillIn(cart);

        // Assert
        expect(result, isTrue);
      });

      test('should return false when a quantity changed', () {
        // Arrange
        final cart = Cart(lines: [_pizza(qty: 2), _shrimp()]);

        // Act
        final result = sent.isStillIn(cart);

        // Assert
        expect(result, isFalse);
      });

      test('should return false when the cart has a line more', () {
        // Arrange
        final extra = ItemLine(
          itemId: 'cola',
          name: 'كولا',
          qty: 1,
          unitPrice: 20,
        );
        final cart = Cart(lines: [_pizza(), _shrimp(), extra]);

        // Act
        final result = sent.isStillIn(cart);

        // Assert
        expect(result, isFalse);
      });

      test('should return false when the cart has a line less', () {
        // Arrange
        final cart = Cart(lines: [_pizza()]);

        // Act
        final result = sent.isStillIn(cart);

        // Assert
        expect(result, isFalse);
      });

      test('should return false when the cart is empty', () {
        // Act
        final result = sent.isStillIn(Cart.empty);

        // Assert
        expect(result, isFalse);
      });
    });
  });

  group('SentOrderCheck', () {
    test('should treat two NothingSent as equal', () {
      // Act & Assert
      expect(const NothingSent(), const NothingSent());
    });

    test(
      'should treat SentOrderArrived with the same id and cart as equal',
      () {
        // Arrange
        final a = SentOrderArrived(id: 'order-1', cart: sentCart);
        final b = SentOrderArrived(
          id: 'order-1',
          cart: Cart(lines: [_pizza(), _shrimp()], promoCode: 'HIKA20'),
        );

        // Act & Assert
        expect(a, b);
      },
    );

    test('should not treat SentOrderArrived with another id as equal', () {
      // Arrange
      final a = SentOrderArrived(id: 'order-1', cart: sentCart);
      final b = SentOrderArrived(id: 'order-2', cart: sentCart);

      // Act & Assert
      expect(a, isNot(b));
    });

    test('should treat SentOrderNotThere with the same id as equal', () {
      // Act & Assert
      expect(
        const SentOrderNotThere(id: 'order-1'),
        const SentOrderNotThere(id: 'order-1'),
      );
    });

    test('should not treat SentOrderNotThere with another id as equal', () {
      // Act & Assert
      expect(
        const SentOrderNotThere(id: 'order-1'),
        isNot(const SentOrderNotThere(id: 'order-2')),
      );
    });
  });
}
