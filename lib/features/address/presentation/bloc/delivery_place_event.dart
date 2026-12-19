part of 'delivery_place_bloc.dart';

sealed class DeliveryPlaceEvent extends Equatable {
  const DeliveryPlaceEvent();

  @override
  List<Object?> get props => [];
}

/// The signed-in account changed. Null for a guest or an account that still
/// needs a phone: they have no delivery place.
final class DeliveryPlaceUserChanged extends DeliveryPlaceEvent {
  const DeliveryPlaceUserChanged(this.uid);

  final String? uid;

  @override
  List<Object?> get props => [uid];
}

/// The customer chose [place], or just saved the address in it. Does nothing
/// when there is no account.
final class DeliveryPlaceChosen extends DeliveryPlaceEvent {
  const DeliveryPlaceChosen(this.place);

  final DeliveryPlace place;

  @override
  List<Object?> get props => [place];
}

final class _AreasReceived extends DeliveryPlaceEvent {
  const _AreasReceived(this.session, this.result);

  /// The [DeliveryPlaceBloc._session] that listened.
  final int session;
  final ApiResult<List<DeliveryArea>> result;

  @override
  List<Object?> get props => [session, result];
}

final class _AddressesReceived extends DeliveryPlaceEvent {
  const _AddressesReceived(this.session, this.result);

  /// The [DeliveryPlaceBloc._session] that listened.
  final int session;
  final ApiResult<AddressList> result;

  @override
  List<Object?> get props => [session, result];
}
