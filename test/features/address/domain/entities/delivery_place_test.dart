import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';

AreaPlace _areaPlace({String areaId = 'city-a'}) => AreaPlace(areaId);

AddressPlace _addressPlace({
  String addressId = 'a1',
  String areaId = 'city-a',
}) => AddressPlace(addressId: addressId, areaId: areaId);

void main() {
  group('NoPlace', () {
    test('should have no area when nothing is chosen', () {
      expect(const NoPlace().areaId, isNull);
    });
  });

  group('AreaPlace', () {
    test('should be equal when the area is the same', () {
      expect(_areaPlace(), _areaPlace());
    });

    test('should differ when the area differs', () {
      expect(_areaPlace(areaId: 'city-b'), isNot(_areaPlace()));
    });

    test('should give its area when read as a place', () {
      final DeliveryPlace place = _areaPlace();

      expect(place.areaId, 'city-a');
    });
  });

  group('AddressPlace', () {
    test('should be equal when every field is the same', () {
      expect(_addressPlace(), _addressPlace());
    });

    test('should differ when the address differs', () {
      expect(_addressPlace(addressId: 'a2'), isNot(_addressPlace()));
    });

    test('should differ when the area differs', () {
      expect(_addressPlace(areaId: 'city-b'), isNot(_addressPlace()));
    });

    test('should give the area of the address when read as a place', () {
      final DeliveryPlace place = _addressPlace();

      expect(place.areaId, 'city-a');
    });
  });
}
