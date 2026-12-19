import '../../../../core/utils/json_readers.dart';
import '../../domain/entities/delivery_place.dart';

/// The stored form of [place]: its kind and ids only, never the address text
/// or its location.
Map<String, dynamic> deliveryPlaceToJson(DeliveryPlace place) =>
    switch (place) {
      NoPlace() => {'kind': 'none'},
      AreaPlace(:final areaId) => {'kind': 'area', 'areaId': areaId},
      AddressPlace(:final addressId, :final areaId) => {
        'kind': 'address',
        'addressId': addressId,
        'areaId': areaId,
      },
    };

/// A place read back from [json]. A missing or wrongly typed field throws
/// [TypeError], an unknown kind or an empty id throws [FormatException].
DeliveryPlace deliveryPlaceFromJson(Object? json) {
  final map = json as Map<String, dynamic>;
  return switch (map['kind'] as String) {
    'none' => const NoPlace(),
    'area' => AreaPlace(readNonEmptyString(map, 'areaId')),
    'address' => AddressPlace(
      addressId: readNonEmptyString(map, 'addressId'),
      areaId: readNonEmptyString(map, 'areaId'),
    ),
    final kind => throw FormatException('Unknown place kind', kind),
  };
}
