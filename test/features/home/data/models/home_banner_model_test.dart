import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/home/data/models/home_banner_model.dart';
import 'package:hika_app/features/home/domain/entities/home_banner.dart';

void main() {
  Map<String, dynamic> bannerJson({Object? target}) => {
    'title': 'بيتزا تونة',
    'target': target ?? {'type': 'item', 'id': 'pizza-tuna'},
    'order': 2,
    'active': true,
  };

  group('homeBannerFromJson', () {
    test('should parse every field when the doc is full', () {
      final json = {...bannerJson(), 'imageUrl': 'https://hika.app/tuna.jpg'};

      final result = homeBannerFromJson('tuna', json);

      expect(result, (
        banner: const HomeBanner(
          id: 'tuna',
          title: 'بيتزا تونة',
          target: ItemBannerTarget('pizza-tuna'),
          imageUrl: 'https://hika.app/tuna.jpg',
        ),
        order: 2,
      ));
    });

    test('should leave the photo null when it is absent', () {
      final result = homeBannerFromJson('tuna', bannerJson());

      expect(result.banner.imageUrl, isNull);
    });

    final targets = <(Map<String, dynamic>, BannerTarget)>[
      ({'type': 'item', 'id': 'a'}, const ItemBannerTarget('a')),
      ({'type': 'meal', 'id': 'a'}, const MealBannerTarget('a')),
      ({'type': 'category', 'id': 'a'}, const CategoryBannerTarget('a')),
      ({'type': 'offers'}, const OffersBannerTarget()),
    ];
    for (final (target, expected) in targets) {
      test('should parse the target when its type is ${target['type']}', () {
        final result = homeBannerFromJson('b', bannerJson(target: target));

        expect(result.banner.target, expected);
      });
    }

    final badValue = <(String, Map<String, dynamic>)>[
      ('the title is blank', bannerJson()..['title'] = ' '),
      ('the order is a fraction', bannerJson()..['order'] = 1.5),
      (
        'the target type is unknown',
        bannerJson(target: {'type': 'page', 'id': 'a'}),
      ),
      for (final type in ['item', 'meal', 'category'])
        ('the $type id is blank', bannerJson(target: {'type': type, 'id': ''})),
    ];
    for (final (reason, json) in badValue) {
      test('should throw FormatException when $reason', () {
        expect(() => homeBannerFromJson('b', json), throwsFormatException);
      });
    }

    final wrongType = <(String, Map<String, dynamic>)>[
      ('the title is missing', bannerJson()..remove('title')),
      ('the order is missing', bannerJson()..remove('order')),
      ('the target is missing', bannerJson()..remove('target')),
      ('the target is not a map', bannerJson(target: 'pizza-tuna')),
      ('the target type is missing', bannerJson(target: {'id': 'a'})),
      for (final type in ['item', 'meal', 'category'])
        ('the $type id is missing', bannerJson(target: {'type': type})),
      ('the photo is not a string', bannerJson()..['imageUrl'] = 5),
    ];
    for (final (reason, json) in wrongType) {
      test('should throw TypeError when $reason', () {
        expect(() => homeBannerFromJson('b', json), throwsA(isA<TypeError>()));
      });
    }
  });
}
