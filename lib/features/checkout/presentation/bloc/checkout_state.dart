part of 'checkout_bloc.dart';

/// Where an answer the page waits for stands.
enum CheckoutLoad {
  /// It is on its way.
  loading,

  /// It is here.
  ready,

  /// No connection: what is shown is the last known, or nothing. Never for
  /// the times: they need none.
  offline,

  /// The server could not answer, or the config has no times to work out.
  failed,
}

/// The phone of the account, read once for the page.
sealed class AccountPhone extends Equatable {
  const AccountPhone();

  @override
  List<Object?> get props => [];
}

/// Not read yet.
final class AccountPhonePending extends AccountPhone {
  const AccountPhonePending();
}

/// [toString] never shows the phone: a printed state in a debug build must
/// not leak it.
final class AccountPhoneKnown extends AccountPhone {
  const AccountPhoneKnown(this.phone);

  final String phone;

  @override
  List<Object?> get props => [phone];

  @override
  String toString() => 'AccountPhoneKnown()';
}

/// The account has no profile yet.
final class AccountPhoneNone extends AccountPhone {
  const AccountPhoneNone();
}

/// The phone could not be read.
final class AccountPhoneUnknown extends AccountPhone {
  const AccountPhoneUnknown();
}

/// What a tap on the button leads to.
enum CheckoutOutcome {
  addressMissing,
  choosePlace,
  chooseTime,

  /// The chosen time went at this very tap: its alert tells it.
  timeLost,
  addPhone,

  /// There are no times: the config is read again.
  retryTimes,
  retryCartBill,
  offline,
  failed,
  confirmed,
}

/// The live area of the place, as the page passes it on. Pending: it is not
/// here yet. Null and not pending: no place is chosen, or the area is gone.
typedef CheckoutArea = ({DeliveryArea? area, bool isPending});

/// What the cart's bloc says about its bill: the page passes it on.
typedef CartBillView = ({
  Cart cart,
  bool useBalance,
  CartBill? bill,
  CheckoutLoad load,
});

/// Nothing chosen yet: delivery with no place.
const CheckoutDraft _emptyDraft = CheckoutDraft(
  method: CheckoutMethod.delivery,
  place: NoPlace(),
  time: NoTime(lost: null),
  phone: null,
  payment: PaymentMethod.cash,
);

/// Marks a [CheckoutState.copyWith] argument that was not passed.
const Object _unset = Object();

final class CheckoutState extends Equatable {
  const CheckoutState({
    this.cart = Cart.empty,
    this.draft = _emptyDraft,
    this.options,
    this.times = CheckoutLoad.loading,
    this.bill,
    this.pricing = CheckoutLoad.loading,
    this.accountPhone = const AccountPhonePending(),
    this.isAddressMissing = false,
    this.outcome,
    this.changes = const [],
    this.sentPayment,
  });

  /// The cart the bill is about.
  final Cart cart;

  /// What the customer chose, settled on [options] when they are there.
  final CheckoutDraft draft;

  /// What can be chosen for the method and area of [draft], as it was worked
  /// out last. Null while there are no times: [times] says why.
  final CheckoutOptions? options;
  final CheckoutLoad times;

  /// The bill of the method of [draft], null while there is none to show.
  final CartBill? bill;
  final CheckoutLoad pricing;
  final AccountPhone accountPhone;

  /// The address card is marked: the customer must add one.
  final bool isAddressMissing;

  /// The answer to the last tap on the button. [seq] grows with each one, so
  /// the same outcome twice is still a change.
  final ({CheckoutOutcome kind, int seq})? outcome;

  /// What moved since the customer saw the bill, from the last `changed`
  /// answer of `placeOrder`, in page order (Z12). Empty when there is none:
  /// they go with the next tap, or when the method, the address or the cart
  /// changes (Z16).
  final List<OrderChange> changes;

  /// The method the order of [changes] was sent with: the transfer a
  /// [TransferLost] took away, as the draft is cash already. It goes with
  /// [changes].
  final PaymentMethod? sentPayment;

  /// The first thing that stops the button, null when nothing does or while
  /// the times are not here.
  ConfirmBlock? get block => switch (options) {
    final options? => confirmBlockOf(
      draft: draft,
      options: options,
      preview: switch (bill) {
        FullBill(:final preview) => preview,
        LocalBill() || null => null,
      },
    ),
    null => null,
  };

  /// Why the transfer cards are off, null when they can be chosen or while
  /// the times are not here.
  TransferLostReason? get transferBlock => switch (options) {
    final options? => transferBlockOf(options),
    null => null,
  };

  /// The bill or the times are on their way (Q24).
  bool get isBusy =>
      times == CheckoutLoad.loading || pricing == CheckoutLoad.loading;

  /// The lines of [cart] that [bill] bills, in cart order, at the billed
  /// price (Q23): a sold out, part out or removed line is not sent, so it is
  /// not listed. Every line while there is no bill.
  List<CartLine> get billedLines => switch (bill) {
    FullBill(:final preview) => [
      for (final line in cart.lines)
        switch (preview.lines[line.key]) {
          LineOk(:final unitPrice) ||
          LinePriceChanged(:final unitPrice) => line.withUnitPrice(unitPrice),
          LineSoldOut() || LineMealPartOut() || LineRemoved() || null => null,
        },
    ].nonNulls.toList(),
    LocalBill(:final unavailable) => [
      for (final line in cart.lines)
        if (!unavailable.containsKey(line.key)) line,
    ],
    null => cart.lines,
  };

  /// A copy with the passed fields changed. Pass `options: null` or
  /// `bill: null` to drop them. An [outcome] is never dropped: the next tap
  /// replaces it. [sentPayment] goes with [changes]: passing [changes] sets
  /// it too, to null when it is not passed.
  CheckoutState copyWith({
    Cart? cart,
    CheckoutDraft? draft,
    Object? options = _unset,
    CheckoutLoad? times,
    Object? bill = _unset,
    CheckoutLoad? pricing,
    AccountPhone? accountPhone,
    bool? isAddressMissing,
    ({CheckoutOutcome kind, int seq})? outcome,
    List<OrderChange>? changes,
    PaymentMethod? sentPayment,
  }) => CheckoutState(
    cart: cart ?? this.cart,
    draft: draft ?? this.draft,
    options: identical(options, _unset)
        ? this.options
        : options as CheckoutOptions?,
    times: times ?? this.times,
    bill: identical(bill, _unset) ? this.bill : bill as CartBill?,
    pricing: pricing ?? this.pricing,
    accountPhone: accountPhone ?? this.accountPhone,
    isAddressMissing: isAddressMissing ?? this.isAddressMissing,
    outcome: outcome ?? this.outcome,
    changes: changes ?? this.changes,
    sentPayment: changes == null ? this.sentPayment : sentPayment,
  );

  @override
  List<Object?> get props => [
    cart,
    draft,
    options,
    times,
    bill,
    pricing,
    accountPhone,
    isAddressMissing,
    outcome,
    changes,
    sentPayment,
  ];
}
