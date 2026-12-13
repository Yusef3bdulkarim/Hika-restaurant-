import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

void main() {
  const margherita = MenuItem(
    id: 'pizza-margherita',
    categoryId: 'pizza',
    name: 'بيتزا مارجريتا',
    price: 170,
    isBestSeller: false,
    isNew: false,
    soldOut: false,
  );
  const cola = MenuItem(
    id: 'drink-cola',
    categoryId: 'drinks',
    name: 'كوكاكولا',
    price: 25,
    isBestSeller: false,
    isNew: false,
    soldOut: false,
  );
  const colaOption = MealOption(item: cola, priceDiff: 0);
  const drinkMeal = Meal(
    id: 'meal-drink',
    name: 'وجبة المشروب',
    price: 25,
    soldOut: false,
    slots: [
      MealSlot(
        name: 'مشروب',
        fixed: true,
        options: [colaOption],
        defaultOption: colaOption,
      ),
    ],
  );
  const familyMeal = Meal(
    id: 'meal-family',
    name: 'وجبة العيلة',
    price: 400,
    soldOut: false,
    slots: [],
  );
  const menu = Menu(
    categories: [
      MenuCategory(id: 'pizza', name: 'بيتزا', items: [margherita]),
      MenuCategory(id: 'drinks', name: 'مشروبات', items: [cola]),
    ],
    meals: [drinkMeal, familyMeal],
  );

  group('Menu', () {
    group('itemById', () {
      test('should return the item when the id is in any category', () {
        // Act
        final result = menu.itemById('drink-cola');

        // Assert
        expect(result, cola);
      });

      test('should return null when the id is unknown', () {
        // Act
        final result = menu.itemById('missing');

        // Assert
        expect(result, isNull);
      });
    });

    group('mealById', () {
      test('should return the meal when the id is in the meals', () {
        // Act
        final result = menu.mealById('meal-family');

        // Assert
        expect(result, familyMeal);
      });

      test('should return null when the id is unknown', () {
        // Act
        final result = menu.mealById('missing');

        // Assert
        expect(result, isNull);
      });
    });

    group('isEmpty', () {
      test('should be true when there are no categories and no meals', () {
        // Arrange
        const empty = Menu(categories: [], meals: []);

        // Act
        final result = empty.isEmpty;

        // Assert
        expect(result, isTrue);
      });
    });
  });
}
