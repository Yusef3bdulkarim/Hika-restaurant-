import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/domain/utils/area_sections.dart';

DeliveryArea _area(
  String name, {
  String? id,
  AreaGroup group = AreaGroup.city,
  bool isOpen = true,
}) => DeliveryArea(
  id: id ?? name,
  name: name,
  group: group,
  fee: const FixedFee(amount: 20, minutes: 30),
  isOpen: isOpen,
  center: const GeoLocation(lat: 27.1, lng: 29.2),
  limitKm: 1,
);

DeliveryArea _village(String name) => _area(name, group: AreaGroup.village);

void main() {
  group('areaSections', () {
    test('should put the city before the villages when a village comes '
        'first', () {
      final city = _area('وسط البلد');
      final village = _village('بني سالم');

      final result = areaSections([village, city]);

      expect(result, [
        AreaSection(group: AreaGroup.city, areas: [city]),
        AreaSection(group: AreaGroup.village, areas: [village]),
      ]);
    });

    test('should sort each part by name when the areas are not in order', () {
      final result = areaSections([
        _village('منشية النور'),
        _area('وسط البلد'),
        _village('بني سالم'),
        _area('الجامعة'),
      ]);

      expect(_names(result), [
        ['الجامعة', 'وسط البلد'],
        ['بني سالم', 'منشية النور'],
      ]);
    });

    test('should sort every alef form as a bare alef when names start with '
        'one', () {
      final result = areaSections([
        _area('اية'),
        _area('إمام'),
        _area('آدم'),
        _area('ابراج'),
        _area('أحمد'),
      ]);

      expect(_names(result), [
        ['ابراج', 'أحمد', 'آدم', 'إمام', 'اية'],
      ]);
    });

    test('should sort by id when the names are the same', () {
      final second = _area('الجامعة', id: 'b');
      final first = _area('الجامعة', id: 'a');

      final result = areaSections([second, first]);

      expect(result.single.areas, [first, second]);
    });

    test('should not change the input list when it sorts', () {
      final last = _area('وسط البلد');
      final first = _area('الجامعة');
      final areas = [last, first];

      areaSections(areas);

      expect(areas, [last, first]);
    });

    test('should leave a part out when it has no areas', () {
      final result = areaSections([_village('بني سالم')]);

      expect(result.map((section) => section.group), [AreaGroup.village]);
    });

    test('should give no sections when there are no areas', () {
      expect(areaSections([]), isEmpty);
    });

    test('should leave a part out when none of its areas match the query', () {
      final result = areaSections([
        _area('وسط البلد'),
        _village('بني سالم'),
      ], query: 'سالم');

      expect(_names(result), [
        ['بني سالم'],
      ]);
    });

    test('should search both parts when each has a match', () {
      final result = areaSections([
        _area('حي النور'),
        _area('وسط البلد'),
        _village('منشية النور'),
        _village('بني سالم'),
      ], query: 'النور');

      expect(_names(result), [
        ['حي النور'],
        ['منشية النور'],
      ]);
    });

    test('should find an area when the query is part of a word', () {
      final result = areaSections([
        _area('الجامعة'),
        _area('وسط البلد'),
      ], query: 'جام');

      expect(_names(result), [
        ['الجامعة'],
      ]);
    });

    test('should find an area when the query words are in another order', () {
      final result = areaSections([
        _area('وسط البلد'),
        _area('شرق البلد'),
      ], query: 'البلد وسط');

      expect(_names(result), [
        ['وسط البلد'],
      ]);
    });

    test('should find taa marbuta when the query has haa', () {
      final result = areaSections([
        _area('الجامعة'),
        _area('وسط البلد'),
      ], query: 'الجامعه');

      expect(_names(result), [
        ['الجامعة'],
      ]);
    });

    test('should give every area when the query is blank', () {
      final areas = [_area('وسط البلد'), _village('بني سالم')];

      expect(areaSections(areas, query: '   '), areaSections(areas));
    });

    test('should give no sections when nothing matches the query', () {
      final result = areaSections([
        _area('وسط البلد'),
        _village('بني سالم'),
      ], query: 'الزهور');

      expect(result, isEmpty);
    });
  });

  group('showsAreaSearch', () {
    test('should be false when there are 7 areas', () {
      expect(showsAreaSearch(_areas(7)), isFalse);
    });

    test('should be true when there are 8 areas', () {
      expect(showsAreaSearch(_areas(8)), isTrue);
    });

    test('should count the closed areas when some are closed', () {
      expect(
        showsAreaSearch([..._areas(7), _area('مغلقة', isOpen: false)]),
        isTrue,
      );
    });
  });
}

List<List<String>> _names(List<AreaSection> sections) => [
  for (final section in sections) [for (final area in section.areas) area.name],
];

List<DeliveryArea> _areas(int count) => [
  for (var i = 0; i < count; i++) _area('منطقة $i'),
];
