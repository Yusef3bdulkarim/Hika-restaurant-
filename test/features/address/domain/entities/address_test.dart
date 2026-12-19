import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';

const _location = GeoLocation(lat: 27.1, lng: 29.2);

OtherLabel _otherLabel({String name = 'بيت جدتي'}) => OtherLabel(name);

Address _address({
  String id = 'a1',
  AddressLabel label = const HomeLabel(),
  String areaId = 'city-a',
  String description = 'شارع المحطة جنب الصيدلية',
  GeoLocation? location = _location,
  DateTime? createdAt,
}) => Address(
  id: id,
  label: label,
  areaId: areaId,
  description: description,
  location: location,
  createdAt: createdAt ?? DateTime.utc(2026, 12, 20),
);

AddressDraft _draft({
  String id = 'a1',
  AddressLabel label = const HomeLabel(),
  String areaId = 'city-a',
  String description = 'شارع المحطة جنب الصيدلية',
  GeoLocation? location = _location,
}) => AddressDraft(
  id: id,
  label: label,
  areaId: areaId,
  description: description,
  location: location,
);

AddressList _list({String id = 'a1', bool isFromServer = true}) => AddressList(
  addresses: [_address(id: id)],
  isFromServer: isFromServer,
);

void main() {
  group('AddressLabel', () {
    test('should differ when one is home and the other is work', () {
      expect(const HomeLabel(), isNot(const WorkLabel()));
    });
  });

  group('OtherLabel', () {
    test('should be equal when the name is the same', () {
      expect(_otherLabel(), _otherLabel());
    });

    test('should differ when the name differs', () {
      expect(_otherLabel(name: 'المحل'), isNot(_otherLabel()));
    });
  });

  group('Address', () {
    test('should be equal when every field is the same', () {
      expect(_address(), _address());
    });

    test('should differ when the id differs', () {
      expect(_address(id: 'a2'), isNot(_address()));
    });

    test('should differ when the label differs', () {
      expect(_address(label: const WorkLabel()), isNot(_address()));
    });

    test('should differ when the area differs', () {
      expect(_address(areaId: 'city-b'), isNot(_address()));
    });

    test('should differ when the description differs', () {
      expect(_address(description: 'شارع المدرسة'), isNot(_address()));
    });

    test('should differ when there is no location', () {
      expect(_address(location: null), isNot(_address()));
    });

    test('should differ when the creation time differs', () {
      expect(
        _address(createdAt: DateTime.utc(2026, 12, 21)),
        isNot(_address()),
      );
    });
  });

  group('AddressDraft', () {
    test('should be equal when every field is the same', () {
      expect(_draft(), _draft());
    });

    test('should differ when the id differs', () {
      expect(_draft(id: 'a2'), isNot(_draft()));
    });

    test('should differ when the label differs', () {
      expect(_draft(label: const WorkLabel()), isNot(_draft()));
    });

    test('should differ when the area differs', () {
      expect(_draft(areaId: 'city-b'), isNot(_draft()));
    });

    test('should differ when the description differs', () {
      expect(_draft(description: 'شارع المدرسة'), isNot(_draft()));
    });

    test('should differ when there is no location', () {
      expect(_draft(location: null), isNot(_draft()));
    });
  });

  group('AddressList', () {
    test('should be equal when every field is the same', () {
      expect(_list(), _list());
    });

    test('should differ when an address differs', () {
      expect(_list(id: 'a2'), isNot(_list()));
    });

    test('should differ when it is not from the server', () {
      expect(_list(isFromServer: false), isNot(_list()));
    });

    test('should throw when its list is changed', () {
      expect(() => _list().addresses.add(_address()), throwsUnsupportedError);
    });

    test('should stay the same when the source list changes', () {
      final source = [_address()];
      final list = AddressList(addresses: source, isFromServer: true);

      source.clear();

      expect(list.addresses, [_address()]);
    });
  });
}
