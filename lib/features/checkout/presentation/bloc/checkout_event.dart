part of 'checkout_bloc.dart';

sealed class CheckoutEvent extends Equatable {
  const CheckoutEvent();

  @override
  List<Object?> get props => [];
}

/// The page opens, with what the other blocs say at that moment. [area] is
/// the live area of [place]. The config comes right after it, in a
/// [CheckoutConfigChanged].
final class CheckoutStarted extends CheckoutEvent {
  const CheckoutStarted({
    required this.uid,
    required this.place,
    required this.area,
    required this.method,
    required this.cartBill,
    required this.online,
  });

  final String uid;
  final DeliveryPlace place;
  final CheckoutArea area;
  final CheckoutMethod method;
  final CartBillView cartBill;
  final bool online;

  @override
  List<Object?> get props => [uid, place, area, method, cartBill, online];
}

/// The config is on its way: the first one, or a new one that the page asked
/// for. The times are hidden until the [CheckoutConfigChanged].
final class CheckoutConfigAsked extends CheckoutEvent {
  const CheckoutConfigAsked();
}

/// The [config] of the app, null when it could not be read. It can be the
/// same as before: the end of a new read, whatever it gave.
final class CheckoutConfigChanged extends CheckoutEvent {
  const CheckoutConfigChanged(this.config);

  final AppConfig? config;

  @override
  List<Object?> get props => [config];
}

/// The cart's bloc said something new about its bill.
final class CheckoutCartBillChanged extends CheckoutEvent {
  const CheckoutCartBillChanged(this.cartBill);

  final CartBillView cartBill;

  @override
  List<Object?> get props => [cartBill];
}

/// The place of the cart changed, or its live [area] did (opened, closed,
/// another fee or minutes, removed).
final class CheckoutPlaceChanged extends CheckoutEvent {
  const CheckoutPlaceChanged({required this.place, required this.area});

  final DeliveryPlace place;
  final CheckoutArea area;

  @override
  List<Object?> get props => [place, area];
}

final class CheckoutMethodChosen extends CheckoutEvent {
  const CheckoutMethodChosen(this.method);

  final CheckoutMethod method;

  @override
  List<Object?> get props => [method];
}

/// The customer confirmed a time in the sheet, or tapped as soon as possible.
final class CheckoutTimeChosen extends CheckoutEvent {
  const CheckoutTimeChosen(this.choice);

  final TimeChoice choice;

  @override
  List<Object?> get props => [choice];
}

final class CheckoutPaymentChosen extends CheckoutEvent {
  const CheckoutPaymentChosen(this.method);

  final PaymentMethod method;

  @override
  List<Object?> get props => [method];
}

/// The customer saved a phone for this order in its sheet, or put the
/// account number back (Q20). The sheet checked it: it is stored as it is.
final class CheckoutPhoneChosen extends CheckoutEvent {
  const CheckoutPhoneChosen(this.phone);

  final String phone;

  @override
  List<Object?> get props => [phone];

  @override
  String toString() => 'CheckoutPhoneChosen()';
}

/// The account phone is asked again: the customer came back from the phone
/// step of auth (Q21).
final class CheckoutPhoneAsked extends CheckoutEvent {
  const CheckoutPhoneAsked();
}

/// «وقت محدد» was tapped with no area: the address card is marked (Q10).
final class CheckoutSlotWithoutPlace extends CheckoutEvent {
  const CheckoutSlotWithoutPlace();
}

/// A tap on the button (Q27).
final class CheckoutConfirmTapped extends CheckoutEvent {
  const CheckoutConfirmTapped();
}

/// The time sheet opened, or the app came back: the times are worked out
/// again for this moment (B11).
final class CheckoutTimesAsked extends CheckoutEvent {
  const CheckoutTimesAsked();
}

/// «إعادة المحاولة» of the pickup bill.
final class CheckoutRetried extends CheckoutEvent {
  const CheckoutRetried();
}

/// `placeOrder` answered `changed` to [request]: nothing was made, and
/// [answer] is the bill as the server prices it now (Z12, Z16, Z17).
final class CheckoutAnswerReceived extends CheckoutEvent {
  const CheckoutAnswerReceived({required this.request, required this.answer});

  final OrderRequest request;
  final OrderChanged answer;

  @override
  List<Object?> get props => [request, answer];
}

/// The bills the page knows are older than the server: an earlier order was
/// cancelled, and its balance and code are back (08 X31).
final class CheckoutBillOutdated extends CheckoutEvent {
  const CheckoutBillOutdated();
}

final class CheckoutOnlineChanged extends CheckoutEvent {
  const CheckoutOnlineChanged(this.online);

  final bool online;

  @override
  List<Object?> get props => [online];
}

/// The account phone of [uid] is asked for. Private: the public handlers add
/// it, and asked again, an older answer never lands.
final class _CheckoutPhoneLoad extends CheckoutEvent {
  const _CheckoutPhoneLoad(this.uid);

  final String uid;

  @override
  List<Object?> get props => [uid];
}

/// The pickup bill of [request] is asked for. Private, like
/// [_CheckoutPhoneLoad], with its own handler: they never end each other.
final class _CheckoutBillLoad extends CheckoutEvent {
  const _CheckoutBillLoad(this.request);

  final _BillRequest request;

  @override
  List<Object?> get props => [request];
}
