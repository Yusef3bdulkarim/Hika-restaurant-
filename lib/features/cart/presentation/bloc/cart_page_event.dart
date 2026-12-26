part of 'cart_page_bloc.dart';

sealed class CartPageEvent extends Equatable {
  const CartPageEvent();

  @override
  List<Object?> get props => [];
}

/// The page is shown, for the first time or again, or it is shown and the
/// account changed. The server is asked only when the cart, the balance
/// switch or the area is not what it answered last in this run of the app.
final class CartPageOpened extends CartPageEvent {
  const CartPageOpened({
    required this.uid,
    required this.cart,
    required this.online,
  });

  final String? uid;
  final Cart cart;
  final bool online;

  @override
  List<Object?> get props => [uid, cart, online];
}

/// The cart of the same account changed, from any page. The server is asked
/// only about a new code.
final class CartPageCartChanged extends CartPageEvent {
  const CartPageCartChanged({required this.uid, required this.cart});

  final String? uid;
  final Cart cart;

  @override
  List<Object?> get props => [uid, cart];
}

/// Another account, or none: its bill must not show the last one's. The new
/// account's cart has no bill until it changes or [CartPageOpened].
final class CartPageAccountChanged extends CartPageEvent {
  const CartPageAccountChanged({required this.uid});

  final String? uid;

  @override
  List<Object?> get props => [uid];
}

/// The delivery area of the account is known for the first time, is another
/// one, or its live data came or changed. A null [areaId] is an answer too: no
/// area is chosen.
final class CartPageAreaChanged extends CartPageEvent {
  const CartPageAreaChanged({
    required this.uid,
    required this.areaId,
    required this.area,
    this.isPending = false,
  });

  final String uid;
  final String? areaId;

  /// The live area of [areaId]. Null when it is no longer there, or while it
  /// [isPending].
  final DeliveryArea? area;

  /// The live data of [areaId] is not here yet.
  final bool isPending;

  @override
  List<Object?> get props => [uid, areaId, area, isPending];
}

/// The config has another free delivery. A null [minOrder] is no offer.
final class CartPageFreeDeliveryChanged extends CartPageEvent {
  const CartPageFreeDeliveryChanged(this.minOrder);

  final int? minOrder;

  @override
  List<Object?> get props => [minOrder];
}

/// The balance switch is moved. It stays so for every cart of the account.
final class CartBalanceToggled extends CartPageEvent {
  const CartBalanceToggled(this.useBalance);

  final bool useBalance;

  @override
  List<Object?> get props => [useBalance];
}

/// Sent since the first visit of the page, also while it is hidden.
final class CartPageOnlineChanged extends CartPageEvent {
  const CartPageOnlineChanged({required this.online});

  final bool online;

  @override
  List<Object?> get props => [online];
}

/// Asks the server again after a check that failed, after [CartBillOutdated],
/// or about the refused code that is still on the cart (B6). Does nothing when
/// its answer is here.
final class CartPageRetried extends CartPageEvent {
  const CartPageRetried();
}

/// The customer was told about [CartPageState.feeChange].
final class CartFeeChangeSeen extends CartPageEvent {
  const CartFeeChangeSeen();
}

/// The last answer may not be the server's any more. It asks for nothing: the
/// next [CartPageOpened] or [CartPageRetried] does.
final class CartBillOutdated extends CartPageEvent {
  const CartBillOutdated();
}

/// The server gave [uid] the bill [answer] outside this bloc: `placeOrder`
/// answered `changed`. Its balance, rate and code take the place of the kept
/// ones, with no call (B10).
final class CartRulesReceived extends CartPageEvent {
  const CartRulesReceived({required this.uid, required this.answer});

  final String uid;
  final CartPreview answer;

  @override
  List<Object?> get props => [uid, answer];
}

/// The live menu gave [result].
final class _CartMenuReceived extends CartPageEvent {
  const _CartMenuReceived(this.result);

  final ApiResult<Menu> result;

  @override
  List<Object?> get props => [result];
}

/// The bloc is about the account [uid] now: its kept rules are read.
final class _CartAccountEntered extends CartPageEvent {
  const _CartAccountEntered(this.uid);

  final String uid;

  @override
  List<Object?> get props => [uid];
}
