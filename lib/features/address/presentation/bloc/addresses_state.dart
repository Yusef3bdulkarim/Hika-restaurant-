part of 'addresses_bloc.dart';

/// A saved [address] with the live [area] it is in.
final class SavedAddress extends Equatable {
  const SavedAddress({required this.address, required this.area});

  final Address address;

  /// Never [NoArea]: an address always has an area.
  final PlaceArea area;

  @override
  List<Object?> get props => [address, area];
}

final class AddressesState extends Equatable {
  const AddressesState({
    this.uid,
    this.status = ViewStatus.initial,
    this.addresses = const [],
  });

  /// The account the addresses belong to. Null for a guest, and while the
  /// account is not known yet.
  final String? uid;

  /// Initial until the account is known, empty for a guest.
  final ViewStatus status;

  /// Oldest first.
  final List<SavedAddress> addresses;

  @override
  List<Object?> get props => [uid, status, addresses];
}
