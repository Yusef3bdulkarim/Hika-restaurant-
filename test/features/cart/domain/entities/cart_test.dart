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

    group('replace', () {
      test('should take the new qty and price in place when the key is the '
          'same', () {
        // Arrange
        final cart = Cart(lines: [item(qty: 2), meal()]);

        // Act
        final result = cart.replace(item().key, item(qty: 3, unitPrice: 190));

        // Assert
        expect(result.cart.lines, [item(qty: 3, unitPrice: 190), meal()]);
        expect(result.merged, isFalse);
        expect(result.capped, isFalse);
      });

      test('should put the line in the old place when its key is new', () {
        // Arrange
        final cart = Cart(lines: [item(qty: 2), meal()]);
        final large = item(size: SizeKey.large, qty: 3, unitPrice: 220);

        // Act
        final result = cart.replace(item().key, large);

        // Assert
        expect(result.cart.lines, [large, meal()]);
        expect(result.merged, isFalse);
        expect(result.capped, isFalse);
      });

      test('should merge into the other line and remove the old one when the '
          'key is of a later line', () {
        // Arrange
        final cart = Cart(
          lines: [
            item(qty: 4),
            meal(),
            item(size: SizeKey.large, qty: 2, unitPrice: 220),
          ],
        );

        // Act
        final result = cart.replace(
          item().key,
          item(size: SizeKey.large, qty: 3, unitPrice: 200),
        );

        // Assert
        expect(result.cart.lines, [
          meal(),
          item(size: SizeKey.large, qty: 5, unitPrice: 200),
        ]);
        expect(result.merged, isTrue);
        expect(result.capped, isFalse);
      });

      test('should merge into the other line and remove the old one when the '
          'key is of an earlier line', () {
        // Arrange
        final cart = Cart(
          lines: [
            item(size: SizeKey.large, qty: 2),
            meal(),
            item(qty: 4),
          ],
        );

        // Act
        final result = cart.replace(
          item().key,
          item(size: SizeKey.large, qty: 3),
        );

        // Assert
        expect(result.cart.lines, [item(size: SizeKey.large, qty: 5), meal()]);
        expect(result.merged, isTrue);
      });

      test('should cap the quantity at 20 when the merged sum passes it', () {
        // Arrange
        final cart = Cart(
          lines: [
            item(),
            item(size: SizeKey.large, qty: 18),
          ],
        );

        // Act
        final result = cart.replace(
          item().key,
          item(size: SizeKey.large, qty: 5),
        );

        // Assert
        expect(result.cart.lines, [item(size: SizeKey.large, qty: maxLineQty)]);
        expect(result.merged, isTrue);
        expect(result.capped, isTrue);
      });

      test('should add the line at the end when the old key is gone', () {
        // Arrange
        final cart = Cart(lines: [meal()]);

        // Act
        final result = cart.replace(
          item().key,
          item(size: SizeKey.large, qty: 2),
        );

        // Assert
        expect(result.cart.lines, [meal(), item(size: SizeKey.large, qty: 2)]);
        expect(result.merged, isFalse);
        expect(result.capped, isFalse);
      });

      test(
        'should add the line when its key is the old key and it is gone',
        () {
          // Arrange
          final cart = Cart(lines: [meal()]);

          // Act
          final result = cart.replace(item().key, item(qty: 2));

          // Assert
          expect(result.cart.lines, [meal(), item(qty: 2)]);
          expect(result.merged, isFalse);
        },
      );

      test('should merge into the match when the old key is gone', () {
        // Arrange
        final cart = Cart(
          lines: [
            item(size: SizeKey.large, qty: 2),
            meal(),
          ],
        );

        // Act
        final result = cart.replace(
          item().key,
          item(size: SizeKey.large, qty: 3),
        );

        // Assert
        expect(result.cart.lines, [item(size: SizeKey.large, qty: 5), meal()]);
        expect(result.merged, isTrue);
        expect(result.capped, isFalse);
      });

      test('should keep the promo code when the line is put in place', () {
        // Arrange
        final cart = Cart(lines: [item()], promoCode: 'HIKA20');

        // Act
        final result = cart.replace(item().key, item(size: SizeKey.large));

        // Assert
        expect(result.cart.promoCode, 'HIKA20');
      });

      test('should keep the promo code when the line is merged', () {
        // Arrange
        final cart = Cart(
          lines: [
            item(),
            item(size: SizeKey.large),
          ],
          promoCode: 'HIKA20',
        );

        // Act
        final result = cart.replace(item().key, item(size: SizeKey.large));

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

    group('withPrices', () {
      test('should set the prices of the known keys and keep qty and order '
          'when called', () {
        // Arrange
        final large = item(size: SizeKey.large, qty: 3, unitPrice: 220);
        final cart = Cart(lines: [item(qty: 2), meal(qty: 4), large]);

        // Act
        final result = cart.withPrices({large.key: 240, item().key: 190});

        // Assert
        expect(result.lines, [
          item(qty: 2, unitPrice: 190),
          meal(qty: 4),
          item(size: SizeKey.large, qty: 3, unitPrice: 240),
        ]);
      });

      test('should skip a key when no line has it', () {
        // Arrange
        final cart = Cart(lines: [item()]);

        // Act
        final result = cart.withPrices({meal().key: 300});

        // Assert
        expect(result, cart);
      });

      test('should throw ArgumentError when a price is negative', () {
        // Arrange
        final cart = Cart(lines: [item()]);

        // Assert
        expect(() => cart.withPrices({item().key: -1}), throwsArgumentError);
      });

      test('should keep the promo code', () {
        // Arrange
        final cart = Cart(lines: [item()], promoCode: 'HIKA20');

        // Act
        final result = cart.withPrices({item().key: 190});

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
