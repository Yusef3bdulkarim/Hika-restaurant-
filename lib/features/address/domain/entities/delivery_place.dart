import 'package:equatable/equatable.dart';

/// Where the order goes.
sealed class DeliveryPlace extends Equatable {
  const DeliveryPlace();

  /// The area that prices the delivery, null when nothing is chosen.
  String? get areaId;
}

final class NoPlace extends DeliveryPlace {
  const NoPlace();

  @override
  String? get areaId => null;

  @override
  List<Object?> get props => [];
}

/// An area alone, with no saved address yet.
final class AreaPlace extends DeliveryPlace {
  const AreaPlace(this.areaId);

  @override
  final String areaId;

  @override
  List<Object?> get props => [areaId];
}

/// A saved address. Its area is kept here too, so the cart can be priced
/// before the addresses arrive.
final class AddressPlace extends DeliveryPlace {
  const AddressPlace({required this.addressId, required this.areaId});

  final String addressId;

  @override
  final String areaId;

  @override
  List<Object?> get props => [addressId, areaId];
}
