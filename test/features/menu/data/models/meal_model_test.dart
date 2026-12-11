import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/menu/data/models/meal_model.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

void main() {
  Map<String, dynamic> rocketSlotJson() => {
    'name': 'صاروخ',
    'fixed': false,
    'defaultItemId': 'rocket_chicken',
    'options': [
      {'itemId': 'rocket_chicken', 'priceDiff': 0},
      {'itemId': 'rocket_shrimp', 'priceDiff': 30},
    ],
  };

  Map<String, dynamic> pizzaSlotJson() => {
    'name': 'بيتزا',
    'fixed': true,
    'defaultItemId': 'pizza_margherita',
    'options': [
      {'itemId': 'pizza_margherita', 'sizeKey': 'medium', 'priceDiff': 0},
    ],
  };

  Map<String, dynamic> mealJson() => {
    'name': 'وجبة الفرد',
    'price': 160,
    'order': 1,
    'soldOut': false,
    'slots': [rocketSlotJson()],
  };

  Map<String, dynamic> mealWithSlot(Map<String, dynamic> slot) => {
    ...mealJson(),
    'slots': [slot],
  };

  final throwsBadDoc = throwsA(anyOf(isA<FormatException>(), isA<TypeError>()));

  group('mealFromJson', () {
    test('should parse every field when the doc is full', () {
      // Arrange
      final json = {
        ...mealJson(),
        'imageUrl': 'https://example.com/meal.png',
        'oldPrice': 180,
        'soldOut': true,
        'slots': [pizzaSlotJson(), rocketSlotJson()],
      };

      // Act
      final result = mealFromJson('single_meal', json);

      // Assert
      expect(result.id, 'single_meal');
      expect(result.name, 'وجبة الفرد');
      expect(result.imageUrl, 'https://example.com/meal.png');
      expect(result.price, 160);
      expect(result.oldPrice, 180);
      expect(result.order, 1);
      expect(result.soldOut, isTrue);
      expect(result.slots, hasLength(2));

      final pizzaSlot = result.slots[0];
      expect(pizzaSlot.name, 'بيتزا');
      expect(pizzaSlot.fixed, isTrue);
      expect(pizzaSlot.defaultItemId, 'pizza_margherita');
      expect(pizzaSlot.options, [
        (itemId: 'pizza_margherita', sizeKey: SizeKey.medium, priceDiff: 0),
      ]);

      final rocketSlot = result.slots[1];
      expect(rocketSlot.name, 'صاروخ');
      expect(rocketSlot.fixed, isFalse);
      expect(rocketSlot.defaultItemId, 'rocket_chicken');
      expect(rocketSlot.options, [
        (itemId: 'rocket_chicken', sizeKey: null, priceDiff: 0),
        (itemId: 'rocket_shrimp', sizeKey: null, priceDiff: 30),
      ]);
    });

    test('should give null imageUrl and oldPrice when they are absent', () {
      // Act
      final result = mealFromJson('single_meal', mealJson());

      // Assert
      expect(result.imageUrl, isNull);
      expect(result.oldPrice, isNull);
    });

    test('should throw when oldPrice equals price', () {
      // Arrange
      final json = {...mealJson(), 'oldPrice': 160};

      // Act / Assert
      expect(() => mealFromJson('single_meal', json), throwsBadDoc);
    });

    test('should throw when oldPrice is below price', () {
      // Arrange
      final json = {...mealJson(), 'oldPrice': 150};

      // Act / Assert
      expect(() => mealFromJson('single_meal', json), throwsBadDoc);
    });

    test('should throw when slots is an empty list', () {
      // Arrange
      final json = {...mealJson(), 'slots': <Object>[]};

      // Act / Assert
      expect(() => mealFromJson('single_meal', json), throwsBadDoc);
    });

    test('should throw when slots is missing', () {
      // Arrange
      final json = mealJson()..remove('slots');

      // Act / Assert
      expect(() => mealFromJson('single_meal', json), throwsBadDoc);
    });

    test('should throw when a slot has no options', () {
      // Arrange
      final json = mealWithSlot({...rocketSlotJson(), 'options': <Object>[]});

      // Act / Assert
      expect(() => mealFromJson('single_meal', json), throwsBadDoc);
    });

    test('should throw when defaultItemId is not in the options', () {
      // Arrange
      final json = mealWithSlot({
        ...rocketSlotJson(),
        'defaultItemId': 'rocket_tuna',
      });

      // Act / Assert
      expect(() => mealFromJson('single_meal', json), throwsBadDoc);
    });

    test('should throw when the default option priceDiff is not 0', () {
      // Arrange
      final json = mealWithSlot({
        ...rocketSlotJson(),
        'defaultItemId': 'rocket_shrimp',
      });

      // Act / Assert
      expect(() => mealFromJson('single_meal', json), throwsBadDoc);
    });

    test('should throw when a fixed slot has 2 options', () {
      // Arrange
      final json = mealWithSlot({...rocketSlotJson(), 'fixed': true});

      // Act / Assert
      expect(() => mealFromJson('single_meal', json), throwsBadDoc);
    });

    test('should throw when a priceDiff is negative', () {
      // Arrange
      final json = mealWithSlot({
        ...rocketSlotJson(),
        'options': [
          {'itemId': 'rocket_chicken', 'priceDiff': 0},
          {'itemId': 'rocket_tuna', 'priceDiff': -10},
        ],
      });

      // Act / Assert
      expect(() => mealFromJson('single_meal', json), throwsBadDoc);
    });

    test('should throw when an itemId repeats in a slot', () {
      // Arrange
      final json = mealWithSlot({
        ...rocketSlotJson(),
        'options': [
          {'itemId': 'rocket_chicken', 'priceDiff': 0},
          {'itemId': 'rocket_chicken', 'priceDiff': 20},
        ],
      });

      // Act / Assert
      expect(() => mealFromJson('single_meal', json), throwsBadDoc);
    });

    test('should throw when a sizeKey is unknown', () {
      // Arrange
      final json = mealWithSlot({
        ...pizzaSlotJson(),
        'options': [
          {'itemId': 'pizza_margherita', 'sizeKey': 'huge', 'priceDiff': 0},
        ],
      });

      // Act / Assert
      expect(() => mealFromJson('single_meal', json), throwsBadDoc);
    });

    test('should throw when soldOut is missing', () {
      // Arrange
      final json = mealJson()..remove('soldOut');

      // Act / Assert
      expect(() => mealFromJson('single_meal', json), throwsBadDoc);
    });

    test('should throw when the name is blank', () {
      // Arrange
      final json = {...mealJson(), 'name': '  '};

      // Act / Assert
      expect(() => mealFromJson('single_meal', json), throwsBadDoc);
    });
  });
}
