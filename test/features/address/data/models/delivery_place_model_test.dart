import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/address/data/models/delivery_place_model.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';

void main() {
  final places = <(String, DeliveryPlace, Map<String, dynamic>)>[
    ('there is no place', const NoPlace(), {'kind': 'none'}),
    (
      'the place is an area',
      const AreaPlace('downtown'),
      {'kind': 'area', 'areaId': 'downtown'},
    ),
    (
      'the place is an address',
      const AddressPlace(addressId: 'a1', areaId: 'downtown'),
      {'kind': 'address', 'addressId': 'a1', 'areaId': 'downtown'},
    ),
  ];

  group('deliveryPlaceToJson', () {
    for (final (reason, place, json) in places) {
      test('should give the kind and the ids only when $reason', () {
        expect(deliveryPlaceToJson(place), json);
      });
    }
  });

  group('deliveryPlaceFromJson', () {
    for (final (reason, place, json) in places) {
      test('should read the place back when $reason', () {
        expect(deliveryPlaceFromJson(json), place);
      });
    }

    final badValue = <(String, Map<String, dynamic>)>[
      ('the kind is unknown', {'kind': 'branch', 'areaId': 'downtown'}),
      ('the area id is empty', {'kind': 'area', 'areaId': ''}),
      (
        'the address id is empty',
        {'kind': 'address', 'addressId': '', 'areaId': 'downtown'},
      ),
    ];
    for (final (reason, json) in badValue) {
      test('should throw FormatException when $reason', () {
        expect(() => deliveryPlaceFromJson(json), throwsFormatException);
      });
    }

    final wrongType = <(String, Object?)>[
      ('the value is not a map', 'area'),
      ('the kind is missing', {'areaId': 'downtown'}),
      ('an area has no area id', {'kind': 'area'}),
      ('an address has no address id', {'kind': 'address', 'areaId': 'a'}),
      ('an address has no area id', {'kind': 'address', 'addressId': 'a1'}),
      ('the area id is not a string', {'kind': 'area', 'areaId': 7}),
    ];
    for (final (reason, json) in wrongType) {
      test('should throw TypeError when $reason', () {
        expect(() => deliveryPlaceFromJson(json), throwsA(isA<TypeError>()));
      });
    }
  });
}
