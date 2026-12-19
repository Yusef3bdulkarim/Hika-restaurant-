import '../../../../core/utils/json_readers.dart';
import '../../domain/entities/address.dart';
import '../../domain/entities/geo_location.dart';
import 'geo_location_model.dart';

/// An `addresses` doc of the customer. Throws [FormatException] or [TypeError]
/// on any bad or missing field.
Address addressFromJson(String id, Map<String, dynamic> json) {
  return Address(
    id: id,
    label: _label(json),
    areaId: readNonEmptyString(json, 'areaId'),
    description: readNonEmptyString(json, 'description'),
    location: _location(json),
    // The data source turns the Firestore Timestamp into a DateTime.
    createdAt: json['createdAt'] as DateTime,
  );
}

/// The `saveAddress` request of [draft]. [restoreCreatedAt] is sent only when
/// a deleted address is brought back.
Map<String, dynamic> addressDraftToJson(
  AddressDraft draft, {
  DateTime? restoreCreatedAt,
}) {
  final (label, name) = switch (draft.label) {
    HomeLabel() => ('home', null),
    WorkLabel() => ('work', null),
    OtherLabel(:final name) => ('other', name),
  };
  final location = draft.location;
  return {
    'id': draft.id,
    'label': label,
    'name': name,
    'areaId': draft.areaId,
    'description': draft.description,
    'location': location == null ? null : geoLocationToJson(location),
    'restoreCreatedAt': ?restoreCreatedAt?.millisecondsSinceEpoch,
  };
}

AddressLabel _label(Map<String, dynamic> json) {
  return switch (json['label'] as String) {
    'home' => _unnamed(json, const HomeLabel()),
    'work' => _unnamed(json, const WorkLabel()),
    'other' => OtherLabel(readNonEmptyString(json, 'name')),
    final label => throw FormatException('Unknown address label', label),
  };
}

/// [label] when the doc has an explicit null name, as the server writes it.
AddressLabel _unnamed(Map<String, dynamic> json, AddressLabel label) {
  if (!json.containsKey('name') || json['name'] != null) {
    throw const FormatException('Name must be null on home and work');
  }
  return label;
}

/// Only an explicit null means not shared: a missing key is a bad doc.
GeoLocation? _location(Map<String, dynamic> json) {
  if (json.containsKey('location') && json['location'] == null) return null;
  return geoLocationFromJson(
    Map<String, dynamic>.from(json['location'] as Map),
  );
}
