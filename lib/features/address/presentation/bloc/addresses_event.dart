part of 'addresses_bloc.dart';

sealed class AddressesEvent extends Equatable {
  const AddressesEvent();

  @override
  List<Object?> get props => [];
}

/// The signed-in account changed. Null for a guest or an account that still
/// needs a phone: they have no saved addresses.
final class AddressesUserChanged extends AddressesEvent {
  const AddressesUserChanged(this.uid);

  final String? uid;

  @override
  List<Object?> get props => [uid];
}

/// Reads the addresses again after a failure. Does nothing when there is no
/// account.
final class AddressesRetried extends AddressesEvent {
  const AddressesRetried();
}

/// Deletes a saved address, also again after a failure. Does nothing for an
/// address the list never had, or one that is being deleted already.
final class AddressDeleteRequested extends AddressesEvent {
  const AddressDeleteRequested({required this.id, required this.wasCurrent});

  final String id;

  /// Whether the order goes to this address at the tap.
  final bool wasCurrent;

  @override
  List<Object?> get props => [id, wasCurrent];
}

/// Brings a deleted address back as it was. Does nothing when its account is no
/// longer signed in.
final class AddressRestoreRequested extends AddressesEvent {
  const AddressRestoreRequested(this.deleted);

  final DeletedAddress deleted;

  @override
  List<Object?> get props => [deleted];
}

final class _AddressesReceived extends AddressesEvent {
  const _AddressesReceived(this.session, this.result);

  /// The [AddressesBloc._session] that listened.
  final int session;
  final ApiResult<AddressList> result;

  @override
  List<Object?> get props => [session, result];
}

final class _AreasReceived extends AddressesEvent {
  const _AreasReceived(this.session, this.result);

  /// The [AddressesBloc._session] that listened.
  final int session;
  final ApiResult<List<DeliveryArea>> result;

  @override
  List<Object?> get props => [session, result];
}
