import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/menu/domain/entities/menu_tile.dart';

void main() {
  group('MealsTile', () {
    MealsTile tile({String? imageUrl = 'a.jpg', bool soldOut = false}) =>
        MealsTile(imageUrl: imageUrl, soldOut: soldOut);

    test('should be equal when every field is the same', () {
      expect(tile(), tile());
    });

    test('should differ when the photo differs', () {
      expect(tile(imageUrl: null), isNot(tile()));
    });

    test('should differ when only one is sold out', () {
      expect(tile(soldOut: true), isNot(tile()));
    });
  });

  group('CategoryTile', () {
    CategoryTile tile({
      String categoryId = 'pizza',
      String name = 'بيتزا',
      String? imageUrl = 'a.jpg',
      bool soldOut = false,
    }) => CategoryTile(
      categoryId: categoryId,
      name: name,
      imageUrl: imageUrl,
      soldOut: soldOut,
    );

    test('should be equal when every field is the same', () {
      expect(tile(), tile());
    });

    final others = {
      'category id': tile(categoryId: 'crepe'),
      'name': tile(name: 'كريب'),
      'photo': tile(imageUrl: null),
      'sold out mark': tile(soldOut: true),
    };
    for (final MapEntry(key: name, value: other) in others.entries) {
      test('should differ when the $name differs', () {
        expect(other, isNot(tile()));
      });
    }
  });
}
