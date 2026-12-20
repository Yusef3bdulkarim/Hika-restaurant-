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
