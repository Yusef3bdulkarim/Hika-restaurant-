import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/home/domain/entities/home_banner.dart';

HomeBanner _banner({
  String id = 'combo-night',
  String title = 'كومبو السهرة',
  BannerTarget target = const MealBannerTarget('combo-night'),
  String? imageUrl = 'https://hika.app/combo.jpg',
}) => HomeBanner(id: id, title: title, target: target, imageUrl: imageUrl);

void main() {
  group('HomeBanner', () {
    test('should be equal when every field is the same', () {
      expect(_banner(), _banner());
    });

    test('should differ when the id differs', () {
      expect(_banner(id: 'tuna'), isNot(_banner()));
    });

    test('should differ when the title differs', () {
      expect(_banner(title: 'بيتزا تونة'), isNot(_banner()));
    });

    test('should differ when the target differs', () {
      expect(_banner(target: const OffersBannerTarget()), isNot(_banner()));
    });

    test('should differ when there is no photo', () {
      expect(_banner(imageUrl: null), isNot(_banner()));
    });
  });

  group('BannerTarget', () {
    final targets = <(String, BannerTarget Function(String id))>[
      ('item', ItemBannerTarget.new),
      ('meal', MealBannerTarget.new),
      ('category', CategoryBannerTarget.new),
    ];
    for (final (name, create) in targets) {
      test('should be equal when the $name id is the same', () {
        // Not const: two const values would be the same object.
        expect(create('a'), create('a'));
      });

      test('should differ when the $name id differs', () {
        expect(create('a'), isNot(create('b')));
      });
    }

    test('should differ when only the kind of target differs', () {
      final kinds = {for (final (_, create) in targets) create('a')};

      expect(kinds, hasLength(3));
    });
  });
}
