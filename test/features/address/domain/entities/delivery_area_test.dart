import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';

FixedFee _fixedFee({int amount = 20, int minutes = 30}) =>
    FixedFee(amount: amount, minutes: minutes);

FeeByPhone _feeByPhone({int? minutes = 30}) => FeeByPhone(minutes: minutes);

DeliveryArea _area({
  String id = 'city-a',
  String name = 'وسط البلد',
  AreaGroup group = AreaGroup.city,
  AreaFee? fee,
  int minOrder = 100,
  bool isOpen = true,
  double centerLat = 27.1,
  double limitKm = 1,
}) => DeliveryArea(
  id: id,
  name: name,
  group: group,
  fee: fee ?? _fixedFee(),
  minOrder: minOrder,
  isOpen: isOpen,
  center: GeoLocation(lat: centerLat, lng: 29.2),
  limitKm: limitKm,
);

void main() {
  group('FixedFee', () {
    test('should be equal when every field is the same', () {
      expect(_fixedFee(), _fixedFee());
    });

    test('should differ when the amount differs', () {
      expect(_fixedFee(amount: 25), isNot(_fixedFee()));
    });

    test('should differ when the minutes differ', () {
      expect(_fixedFee(minutes: 45), isNot(_fixedFee()));
    });
  });

  group('FeeByPhone', () {
    test('should be equal when the minutes are the same', () {
      expect(_feeByPhone(), _feeByPhone());
    });

    test('should differ when the minutes are not known', () {
      expect(_feeByPhone(minutes: null), isNot(_feeByPhone()));
    });
  });

  group('DeliveryArea', () {
    test('should be equal when every field is the same', () {
      expect(_area(), _area());
    });

    test('should differ when the id differs', () {
      expect(_area(id: 'city-b'), isNot(_area()));
    });

    test('should differ when the name differs', () {
      expect(_area(name: 'المحطة'), isNot(_area()));
    });

    test('should differ when the group differs', () {
      expect(_area(group: AreaGroup.village), isNot(_area()));
    });

    test('should differ when the fee differs', () {
      expect(_area(fee: _feeByPhone()), isNot(_area()));
    });

    test('should differ when the minimum order differs', () {
      expect(_area(minOrder: 0), isNot(_area()));
    });

    test('should differ when it is closed', () {
      expect(_area(isOpen: false), isNot(_area()));
    });

    test('should differ when the center differs', () {
      expect(_area(centerLat: 27.2), isNot(_area()));
    });

    test('should differ when the limit differs', () {
      expect(_area(limitKm: 2), isNot(_area()));
    });
  });
}
