import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/utils/quick_line.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

MenuItem _item({
  int? price = 45,
  List<ItemSize> sizes = const [],
  List<Addon> addons = const [],
  ItemDiscount? discount,
}) => MenuItem(
  id: 'crepe-potato',
  categoryId: 'crepe',
  name: 'كريب بطاطس',
  price: price,
  sizes: sizes,
  addons: addons,
  discount: discount,
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

void main() {
  final now = DateTime(2026, 12, 12, 12);

  group('quickLine', () {
    test('should make one plain piece of the item at its fixed price', () {
      // Arrange
      final item = _item();

      // Act
      final line = quickLine(item, now);

      // Assert
      expect(
        line,
        ItemLine(
          itemId: 'crepe-potato',
          name: 'كريب بطاطس',
          qty: 1,
          unitPrice: 45,
        ),
      );
    });

    test('should take the discounted price while the discount is active', () {
      // Arrange
      final item = _item(
        discount: ItemDiscount(
          percent: 15,
          endsAt: now.add(const Duration(hours: 1)),
        ),
      );

      // Act
      final line = quickLine(item, now);

      // Assert
      expect(line.unitPrice, 38);
    });

    test('should take the full price when the discount has ended', () {
      // Arrange
      final item = _item(discount: ItemDiscount(percent: 15, endsAt: now));

      // Act
      final line = quickLine(item, now);

      // Assert
      expect(line.unitPrice, 45);
    });

    test('should take the size and its price when there is only one', () {
      // Arrange
      final item = _item(
        price: null,
        sizes: const [ItemSize(key: SizeKey.large, price: 60, soldOut: false)],
      );

      // Act
      final line = quickLine(item, now);

      // Assert
      expect((line.size, line.unitPrice), (SizeKey.large, 60));
    });

    test('should leave the size empty when the price is fixed', () {
      // Arrange
      final item = _item();

      // Act
      final line = quickLine(item, now);

      // Assert
      expect(line.size, isNull);
    });

    test('should add no add-ons when the item has some', () {
      // Arrange
      final item = _item(
        addons: const [Addon(id: 'cheese', name: 'جبنة زيادة', price: 10)],
      );

      // Act
      final line = quickLine(item, now);

      // Assert
      expect(line.addonIds, isEmpty);
      expect(line.unitPrice, 45);
    });
  });
}
