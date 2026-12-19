import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/address/data/models/address_model.dart';
import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';

void main() {
  final createdAt = DateTime.utc(2026, 12, 20, 9, 30);

  Map<String, dynamic> homeJson() => {
    'label': 'home',
    'name': null,
    'areaId': 'downtown',
    'description': 'شارع الجيش جنب المسجد الكبير',
    'location': {'lat': 30.5, 'lng': 31.2},
    'createdAt': createdAt,
    'updatedAt': createdAt,
  };

  Map<String, dynamic> otherJson() => {
    ...homeJson(),
    'label': 'other',
    'name': 'بيت جدتي',
  };

  Address parse(Map<String, dynamic> json) => addressFromJson('a1', json);

  group('addressFromJson', () {
    test('should read every field when the doc is good', () {
      final result = parse(homeJson());

      expect(
        result,
        Address(
          id: 'a1',
          label: const HomeLabel(),
          areaId: 'downtown',
          description: 'شارع الجيش جنب المسجد الكبير',
          location: const GeoLocation(lat: 30.5, lng: 31.2),
          createdAt: createdAt,
        ),
      );
    });

    test('should read the work label when the label is work', () {
      final result = parse(homeJson()..['label'] = 'work');

      expect(result.label, const WorkLabel());
    });

    test('should read the typed name when the label is other', () {
      final result = parse(otherJson());

      expect(result.label, const OtherLabel('بيت جدتي'));
    });

    test('should read the location when its degrees are whole numbers', () {
      final result = parse(homeJson()..['location'] = {'lat': 27, 'lng': 29});

      expect(result.location, const GeoLocation(lat: 27, lng: 29));
    });

    test('should read no location when it is null', () {
      final result = parse(homeJson()..['location'] = null);

      expect(result.location, isNull);
    });

    final badValues = <(String, Map<String, dynamic>)>[
      ('the label is unknown', {...homeJson(), 'label': 'office'}),
      ('home has a name', {...homeJson(), 'name': 'بيت جدتي'}),
      ('work has a name', {...homeJson(), 'label': 'work', 'name': 'بيت جدتي'}),
      ('the name key of home is missing', homeJson()..remove('name')),
      ('the name of other is blank', {...otherJson(), 'name': '  '}),
      ('the area id is blank', {...homeJson(), 'areaId': ' '}),
      ('the description is blank', {...homeJson(), 'description': ' '}),
      (
        'the location is out of range',
        {
          ...homeJson(),
          'location': {'lat': 91, 'lng': 31.2},
        },
      ),
    ];
    for (final (reason, json) in badValues) {
      test('should throw FormatException when $reason', () {
        expect(() => parse(json), throwsFormatException);
      });
    }

    final wrongTypes = <(String, Map<String, dynamic>)>[
      ('the name of other is null', {...otherJson(), 'name': null}),
      ('the name of other is no text', {...otherJson(), 'name': 5}),
      ('the location is no map', {...homeJson(), 'location': '30.5 31.2'}),
      (
        'a degree is missing',
        {
          ...homeJson(),
          'location': {'lat': 30.5},
        },
      ),
      ('createdAt is null', {...homeJson(), 'createdAt': null}),
      ('createdAt is no date', {...homeJson(), 'createdAt': '2026-12-20'}),
      for (final key in [
        'label',
        'areaId',
        'description',
        'location',
        'createdAt',
      ])
        ('$key is missing', homeJson()..remove(key)),
      for (final key in ['label', 'areaId', 'description'])
        ('$key is no text', {...homeJson(), key: 5}),
    ];
    for (final (reason, json) in wrongTypes) {
      test('should throw TypeError when $reason', () {
        expect(() => parse(json), throwsA(isA<TypeError>()));
      });
    }
  });

  group('addressDraftToJson', () {
    AddressDraft draft(AddressLabel label, {GeoLocation? location}) =>
        AddressDraft(
          id: 'a1',
          label: label,
          areaId: 'downtown',
          description: 'شارع الجيش جنب المسجد الكبير',
          location: location,
        );

    for (final (label, labelJson, nameJson)
        in const <(AddressLabel, String, String?)>[
          (HomeLabel(), 'home', null),
          (WorkLabel(), 'work', null),
          (OtherLabel('بيت جدتي'), 'other', 'بيت جدتي'),
        ]) {
      test('should write exactly the request when the label is $labelJson', () {
        expect(addressDraftToJson(draft(label)), {
          'id': 'a1',
          'label': labelJson,
          'name': nameJson,
          'areaId': 'downtown',
          'description': 'شارع الجيش جنب المسجد الكبير',
          'location': null,
        });
      });
    }

    test('should write the location when the draft has one', () {
      final result = addressDraftToJson(
        draft(
          const HomeLabel(),
          location: const GeoLocation(lat: 30.5, lng: 31.2),
        ),
      );

      expect(result['location'], {'lat': 30.5, 'lng': 31.2});
    });

    test('should write restoreCreatedAt in ms when it is given', () {
      final result = addressDraftToJson(
        draft(const HomeLabel()),
        restoreCreatedAt: DateTime.fromMillisecondsSinceEpoch(1766223000123),
      );

      expect(result['restoreCreatedAt'], 1766223000123);
    });
  });
}
