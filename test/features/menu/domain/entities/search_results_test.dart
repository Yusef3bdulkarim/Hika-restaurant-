import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/entities/search_results.dart';

const _item = MenuItem(
  id: 'cola',
  categoryId: 'drinks',
  name: 'كولا',
  price: 20,
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

const _itemHit = ItemHit(item: _item, nameRanges: [(start: 0, end: 4)]);

void main() {
  group('SearchResults', () {
    group('isEmpty', () {
      test('should be true when every list is empty', () {
        // Arrange
        const results = SearchResults.empty;

        // Act
        final isEmpty = results.isEmpty;

        // Assert
        expect(isEmpty, isTrue);
      });

      test('should be false when only categories has a hit', () {
        // Arrange
        const results = SearchResults(
          categories: [
            CategoryHit(
              category: MenuCategory(
                id: 'drinks',
                name: 'مشروبات',
                items: [_item],
              ),
              nameRanges: [(start: 0, end: 5)],
            ),
          ],
          items: [],
          meals: [],
          soldOut: [],
        );

        // Act
        final isEmpty = results.isEmpty;

        // Assert
        expect(isEmpty, isFalse);
      });

      test('should be false when only items has a hit', () {
        // Arrange
        const results = SearchResults(
          categories: [],
          items: [_itemHit],
          meals: [],
          soldOut: [],
        );

        // Act
        final isEmpty = results.isEmpty;

        // Assert
        expect(isEmpty, isFalse);
      });

      test('should be false when only meals has a hit', () {
        // Arrange
        const results = SearchResults(
          categories: [],
          items: [],
          meals: [
            MealHit(
              meal: Meal(
                id: 'combo',
                name: 'وجبة',
                price: 100,
                soldOut: false,
                slots: <MealSlot>[],
              ),
              nameRanges: [(start: 0, end: 4)],
              componentRanges: [],
            ),
          ],
          soldOut: [],
        );

        // Act
        final isEmpty = results.isEmpty;

        // Assert
        expect(isEmpty, isFalse);
      });

      test('should be false when only soldOut has a hit', () {
        // Arrange
        const results = SearchResults(
          categories: [],
          items: [],
          meals: [],
          soldOut: [_itemHit],
        );

        // Act
        final isEmpty = results.isEmpty;

        // Assert
        expect(isEmpty, isFalse);
      });
    });
  });
}
