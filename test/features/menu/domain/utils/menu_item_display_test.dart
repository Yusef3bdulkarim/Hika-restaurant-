import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/utils/menu_item_display.dart';

MenuItem _item({
  String id = 'item',
  int? price = 130,
  List<ItemSize> sizes = const [],
  List<Addon> addons = const [],
  FlavorGroup? flavors,
  ItemDiscount? discount,
  bool isBestSeller = false,
  bool isNew = false,
  bool soldOut = false,
}) => MenuItem(
  id: id,
  categoryId: 'pizza',
  name: 'بيتزا',
  price: price,
  sizes: sizes,
  addons: addons,
  flavors: flavors,
  discount: discount,
  isBestSeller: isBestSeller,
  isNew: isNew,
  soldOut: soldOut,
);

void main() {
  final now = DateTime(2026, 12, 11, 12);
  final active = ItemDiscount(
    percent: 15,
    endsAt: now.add(const Duration(hours: 1)),
  );
  const small = ItemSize(key: SizeKey.small, price: 100, soldOut: false);
  const medium = ItemSize(key: SizeKey.medium, price: 140, soldOut: false);
  const large = ItemSize(key: SizeKey.large, price: 180, soldOut: false);
  const smallOut = ItemSize(key: SizeKey.small, price: 100, soldOut: true);
  const mediumOut = ItemSize(key: SizeKey.medium, price: 140, soldOut: true);

  group('discountedPrice', () {
    test(
      'should round down to a whole pound when the result has a fraction',
      () {
        // Act
        final result = discountedPrice(130, 15);

        // Assert
        expect(result, 110);
      },
    );
  });

  group('MenuItemDisplay', () {
    group('discountAt', () {
      test('should return the discount when now is before endsAt', () {
        // Arrange
        final item = _item(discount: active);

        // Act
        final result = item.discountAt(now);

        // Assert
        expect(result, active);
      });

      test('should return null when now is exactly endsAt', () {
        // Arrange
        final item = _item(discount: ItemDiscount(percent: 15, endsAt: now));

        // Act
        final result = item.discountAt(now);

        // Assert
        expect(result, isNull);
      });
    });

    group('priceAt', () {
      test('should return the fixed price when the item has no sizes', () {
        // Arrange
        final item = _item();

        // Act
        final result = item.priceAt(now);

        // Assert
        expect(result, (price: 130, oldPrice: null, startsFrom: false));
      });

      test('should start from the lowest available size when a cheaper size is sold out', () {
        // Arrange
        final item = _item(price: null, sizes: const [smallOut, medium, large]);

        // Act
        final result = item.priceAt(now);

        // Assert
        expect(result, (price: 140, oldPrice: null, startsFrom: true));
      });

      test('should not start from when the item has one size', () {
        // Arrange
        final item = _item(price: null, sizes: const [medium]);

        // Act
        final result = item.priceAt(now);

        // Assert
        expect(result, (price: 140, oldPrice: null, startsFrom: false));
      });

      test('should return the lowest size when every size is sold out', () {
        // Arrange
        final item = _item(price: null, sizes: const [mediumOut, smallOut]);

        // Act
        final result = item.priceAt(now);

        // Assert
        expect(result, (price: 100, oldPrice: null, startsFrom: true));
      });

      test('should set oldPrice to the price before discount when a discount is active', () {
        // Arrange
        final item = _item(discount: active);

        // Act
        final result = item.priceAt(now);

        // Assert
        expect(result, (price: 110, oldPrice: 130, startsFrom: false));
      });
    });

    group('badgeAt', () {
      test('should return the discount badge when a discount is active', () {
        // Arrange
        final item = _item(discount: active, isNew: true, isBestSeller: true);

        // Act
        final result = item.badgeAt(now);

        // Assert
        expect(result, const DiscountBadge(15));
      });

      test('should return the new badge when there is no active discount', () {
        // Arrange
        final item = _item(isNew: true, isBestSeller: true);

        // Act
        final result = item.badgeAt(now);

        // Assert
        expect(result, const NewBadge());
      });

      test('should return the best seller badge when the item is only a best seller', () {
        // Arrange
        final item = _item(isBestSeller: true);

        // Act
        final result = item.badgeAt(now);

        // Assert
        expect(result, const BestSellerBadge());
      });

      test('should return null when the item has no badge', () {
        // Arrange
        final item = _item();

        // Act
        final result = item.badgeAt(now);

        // Assert
        expect(result, isNull);
      });
    });

    group('isSoldOut', () {
      test('should be true when the soldOut flag is set', () {
        // Arrange
        final item = _item(soldOut: true);

        // Act
        final result = item.isSoldOut;

        // Assert
        expect(result, isTrue);
      });

      test('should be true when every size is sold out', () {
        // Arrange
        final item = _item(price: null, sizes: const [smallOut, mediumOut]);

        // Act
        final result = item.isSoldOut;

        // Assert
        expect(result, isTrue);
      });

      test('should be false when one size is still available', () {
        // Arrange
        final item = _item(price: null, sizes: const [smallOut, medium]);

        // Act
        final result = item.isSoldOut;

        // Assert
        expect(result, isFalse);
      });
    });

    group('opensDetails', () {
      test('should be true when the item has more than one size', () {
        // Arrange
        final item = _item(price: null, sizes: const [small, medium]);

        // Act
        final result = item.opensDetails;

        // Assert
        expect(result, isTrue);
      });

      test('should be true when the item has flavors', () {
        // Arrange
        final item = _item(
          flavors: const FlavorGroup(
            count: 2,
            options: [FlavorOption(id: 'nutella', name: 'نوتيلا')],
          ),
        );

        // Act
        final result = item.opensDetails;

        // Assert
        expect(result, isTrue);
      });

      test('should be false when the item has add-ons only', () {
        // Arrange
        final item = _item(
          addons: const [Addon(id: 'cheese', name: 'جبنة زيادة', price: 20)],
        );

        // Act
        final result = item.opensDetails;

        // Assert
        expect(result, isFalse);
      });

      test(
        'should be false when the item has a fixed price and nothing to pick',
        () {
          // Arrange
          final item = _item();

          // Act
          final result = item.opensDetails;

          // Assert
          expect(result, isFalse);
        },
      );
    });
  });

  group('soldOutLast', () {
    test(
      'should move sold out items last and keep order inside each group',
      () {
        // Arrange
        final a = _item(id: 'a');
        final b = _item(id: 'b', soldOut: true);
        final c = _item(id: 'c');
        final d = _item(id: 'd', soldOut: true);

        // Act
        final result = soldOutLast([a, b, c, d]);

        // Assert
        expect(result, [a, c, b, d]);
      },
    );
  });
}
