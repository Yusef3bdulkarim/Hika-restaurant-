import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

void main() {
  ItemLine item({
    String itemId = 'pizza-margherita',
    SizeKey? size = SizeKey.medium,
    int qty = 1,
    int unitPrice = 170,
  }) => ItemLine(
    itemId: itemId,
    name: 'بيتزا مارجريتا',
    qty: qty,
    unitPrice: unitPrice,
    size: size,
  );

  MealLine meal({int qty = 1}) => MealLine(
    mealId: 'meal-family',
    name: 'وجبة العيلة',
    picks: const [MealPick(itemId: 'pizza-margherita', size: SizeKey.large)],
    qty: qty,
    unitPrice: 350,
  );

  group('Cart', () {
    group('empty', () {
      test('should have no lines, no promo code and 0 pieces', () {
        // Assert
        expect(Cart.empty.lines, isEmpty);
        expect(Cart.empty.promoCode, isNull);
        expect(Cart.empty.pieces, 0);
        expect(Cart.empty.isEmpty, isTrue);
      });
    });

    group('constructor', () {
      test('should not let the lines be changed from outside', () {
        // Arrange
        final cart = Cart(lines: [item()]);

        // Act + Assert
        expect(() => cart.lines.add(meal()), throwsUnsupportedError);
      });

      test('should trim the promo code', () {
        // Act
        final cart = Cart(promoCode: '  HIKA20 ');

        // Assert
        expect(cart.promoCode, 'HIKA20');
      });
    });

    group('pieces', () {
      test('should sum the quantities of every line', () {
        // Arrange
        final cart = Cart(lines: [item(qty: 3), meal(qty: 2)]);

        // Assert
        expect(cart.pieces, 5);
        expect(cart.isEmpty, isFalse);
      });
    });

    group('qtyOf', () {
      test('should return 0 when no line has the key', () {
        // Arrange
        final cart = Cart(lines: [meal()]);

        // Act
        final qty = cart.qtyOf(item().key);

        // Assert
        expect(qty, 0);
      });

      test('should return the quantity of the line with the key', () {
        // Arrange
        final cart = Cart(lines: [meal(qty: 2), item(qty: 5)]);

        // Act
        final qty = cart.qtyOf(item().key);

        // Assert
        expect(qty, 5);
      });
    });

    group('add', () {
      test('should append a line with a new key at the end', () {
        // Arrange
        final cart = Cart(lines: [meal()]);

        // Act
        final result = cart.add(item());

        // Assert
        expect(result.cart.lines, [meal(), item()]);
        expect(result.capped, isFalse);
      });

      test('should sum the quantities when the key is the same', () {
        // Arrange
        final cart = Cart(lines: [item(qty: 2)]);

        // Act
        final result = cart.add(item(qty: 3));

        // Assert
        expect(result.cart.lines, [item(qty: 5)]);
        expect(result.capped, isFalse);
      });

      test('should take the newer unit price when the key is the same', () {
        // Arrange
        final cart = Cart(lines: [item()]);

        // Act
        final result = cart.add(item(unitPrice: 150));

        // Assert
        expect(result.cart.lines.single.unitPrice, 150);
      });

      test('should keep the merged line in its position', () {
        // Arrange
        final cart = Cart(lines: [item(), meal()]);

        // Act
        final result = cart.add(item(qty: 2));

        // Assert
        expect(result.cart.lines, [item(qty: 3), meal()]);
      });

      test('should cap the quantity at 20 when the sum passes it', () {
        // Arrange
        final cart = Cart(lines: [item(qty: 18)]);

        // Act
        final result = cart.add(item(qty: 5));

        // Assert
        expect(result.cart.lines.single.qty, maxLineQty);
        expect(result.capped, isTrue);
      });

      test('should not mark capped when the sum is exactly 20', () {
        // Arrange
        final cart = Cart(lines: [item(qty: 15)]);

        // Act
        final result = cart.add(item(qty: 5));

        // Assert
        expect(result.cart.lines.single.qty, maxLineQty);
        expect(result.capped, isFalse);
      });

      test('should keep the cart unchanged and mark capped when at 20', () {
        // Arrange
        final cart = Cart(lines: [item(qty: maxLineQty)]);

        // Act
        final result = cart.add(item());

        // Assert
        expect(result.cart, cart);
        expect(result.capped, isTrue);
      });

      test('should keep the promo code', () {
        // Arrange
        final cart = Cart(promoCode: 'HIKA20');

        // Act
        final result = cart.add(item());

        // Assert
        expect(result.cart.promoCode, 'HIKA20');
      });
    });

    group('withQty', () {
      test('should set the quantity of the line with the key', () {
        // Arrange
        final cart = Cart(lines: [item(), meal()]);

        // Act
        final result = cart.withQty(item().key, 4);

        // Assert
        expect(result.lines, [item(qty: 4), meal()]);
      });

      test('should remove the line when the quantity is 0', () {
        // Arrange
        final cart = Cart(lines: [item(), meal()]);

        // Act
        final result = cart.withQty(item().key, 0);

        // Assert
        expect(result.lines, [meal()]);
      });

      test('should remove the line when the quantity is negative', () {
        // Arrange
        final cart = Cart(lines: [item()]);

        // Act
        final result = cart.withQty(item().key, -1);

        // Assert
        expect(result.isEmpty, isTrue);
      });

      test('should cut the quantity down to 20 when it is above', () {
        // Arrange
        final cart = Cart(lines: [item()]);

        // Act
        final result = cart.withQty(item().key, 25);

        // Assert
        expect(result.lines.single.qty, maxLineQty);
      });

      test('should return the same cart when the key is unknown', () {
        // Arrange
        final cart = Cart(lines: [item()]);

        // Act
        final result = cart.withQty(meal().key, 3);

        // Assert
        expect(result, same(cart));
      });

      test('should keep the promo code', () {
        // Arrange
        final cart = Cart(lines: [item()], promoCode: 'HIKA20');

        // Act
        final result = cart.withQty(item().key, 2);

        // Assert
        expect(result.promoCode, 'HIKA20');
      });
    });

    group('withPromoCode', () {
      test('should store the code trimmed', () {
        // Act
        final result = Cart.empty.withPromoCode(' HIKA20  ');

        // Assert
        expect(result.promoCode, 'HIKA20');
      });

      test('should store null when the code is blank', () {
        // Arrange
        final cart = Cart(promoCode: 'HIKA20');

        // Act
        final result = cart.withPromoCode('   ');

        // Assert
        expect(result.promoCode, isNull);
      });

      test('should store null when the code is null', () {
        // Arrange
        final cart = Cart(promoCode: 'HIKA20');

        // Act
        final result = cart.withPromoCode(null);

        // Assert
        expect(result.promoCode, isNull);
      });

      test('should replace the old code', () {
        // Arrange
        final cart = Cart(promoCode: 'HIKA20');

        // Act
        final result = cart.withPromoCode('FETEER10');

        // Assert
        expect(result.promoCode, 'FETEER10');
      });

      test('should keep the lines', () {
        // Arrange
        final cart = Cart(lines: [item(), meal()]);

        // Act
        final result = cart.withPromoCode('HIKA20');

        // Assert
        expect(result.lines, [item(), meal()]);
      });
    });
  });
}
