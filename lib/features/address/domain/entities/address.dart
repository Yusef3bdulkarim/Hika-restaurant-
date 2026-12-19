import 'package:equatable/equatable.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';

/// The name of an address.
sealed class AddressLabel extends Equatable {
  const AddressLabel();
}

final class HomeLabel extends AddressLabel {
  const HomeLabel();

  @override
  List<Object?> get props => [];
}

final class WorkLabel extends AddressLabel {
  const WorkLabel();

  @override
  List<Object?> get props => [];
}

/// A [name] the customer typed.
final class OtherLabel extends AddressLabel {
  const OtherLabel(this.name);

  final String name;

  @override
  List<Object?> get props => [name];
}

/// A saved address of the customer.
final class Address extends Equatable {
  const Address({
    required this.id,
    required this.label,
    required this.areaId,
    required this.description,
    required this.location,
    required this.createdAt,
  });

  final String id;
  final AddressLabel label;
  final String areaId;
  final String description;

  /// Null when the customer did not share it.
  final GeoLocation? location;
  final DateTime createdAt;

  @override
  List<Object?> get props => [
    id,
    label,
    areaId,
    description,
    location,
    createdAt,
  ];
}

/// What saving a new or edited address sends.
final class AddressDraft extends Equatable {
  const AddressDraft({
    required this.id,
    required this.label,
    required this.areaId,
    required this.description,
    required this.location,
  });

  final String id;
  final AddressLabel label;
  final String areaId;
  final String description;

  /// Null when the customer did not share it.
  final GeoLocation? location;

  @override
  List<Object?> get props => [id, label, areaId, description, location];
}

/// The saved addresses of the customer.
final class AddressList extends Equatable {
  AddressList({required List<Address> addresses, required this.isFromServer})
    : addresses = List.unmodifiable(addresses);

  /// Oldest first.
  final List<Address> addresses;

  /// False for the copy on the phone, which can miss an address.
  final bool isFromServer;

  @override
  List<Object?> get props => [addresses, isFromServer];
}
